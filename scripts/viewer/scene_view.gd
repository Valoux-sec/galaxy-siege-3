extends Control
class_name SceneView
## Rendu fidèle d'une scène de données dans un Control de 820 x 480.
##
## Règles reprises du viewer HTML et vérifiées dans MSprite.as / MFillSprite.as :
## - texture centrée sur l'origine du nœud, décalée de -mid ;
## - taille logique de la frame (les PNG FFDec sont recadrés ; les boutons
##   HD gardent leur taille d'origine) ;
## - MFillSprite : UV répétés x_repeat/y_repeat sur la surface ;
## - scaleX/scaleY seulement (`scale` est redondant) ;
## - libReference : on dessine les enfants de l'objet référencé ;
## - `fader` ignoré (voile de transition) ;
## - ancrage des MTextField (le texte n'est pas rendu à l'étape 1).

const TEXT_COLOR := Color("#c86bd8")
## Le portrait du DescriptionFrame est extrait à gauche du panneau (x = -135
## depuis descFrame) alors que la fenêtre du cadre se trouve à x = -54.
## `noice` est le bruit de transition qui recouvre le portrait à l'apparition :
## une scène statique doit montrer l'état final, portrait net dans son cadre.
const DESC_PORTRAIT_OFFSET := Vector2(81, 9)
const DESC_PORTRAIT_SCALE := 0.85
## Teinte des couches `l1`/`l2` (`Background.createBGtextures`, textures 25/27).
## Les textures HD portent déjà le bleu d'origine : le fond de référence est
## (0, 0, 152) et les étoiles sont blanches. La ColorMatrix d'origine, appliquée
## à ce bleu, le rendrait violet ; on assombrit donc seulement les pixels du
## fond bleu (facteur 0,6 pour `l1`, 0,3 pour `l2`), sans toucher aux cœurs
## blancs des étoiles ni à l'alpha.
const SPACE_STAR_B := 25
const SPACE_STAR_F := 27
const SPACE_BLUE_SCALE := 0.6
const SPACE_NEBULA_SCALE := 0.3
const SPACE_LAYER_SCALES := {
	SPACE_STAR_B: SPACE_BLUE_SCALE,
	SPACE_STAR_F: SPACE_NEBULA_SCALE,
}
## Seuil R+G : en dessous, le pixel appartient au fond bleu, pas à une étoile.
const SPACE_BLUE_KEY := 12

## Textures 25/27 déjà teintées, partagées par toutes les scènes.
static var _space_tint_cache: Dictionary = {}

var scene_name := ""
var hidden_names: PackedStringArray = []
var hidden_paths: PackedStringArray = []
## Certains éléments du décor n'ont pas de nom (boutons, icônes de compteur) :
## on les masque par leur identifiant d'animation. Un écran qui redessine son
## propre HUD peut ainsi retirer les bitmaps statiques qu'il remplace.
var hidden_animations: PackedInt32Array = []
## Décalage des remplissages `MFillSprite`, en tours de texture. La carte
## s'en sert pour le parallaxe de sa grille ; à zéro, le tracé historique est
## conservé pour que les captures restent identiques.
var fill_shifts: Dictionary = {}
## Certaines scènes conservent dans leurs données le décalage de défilement de
## la dernière session (`craft` : x=-275, y=101). Un écran qui doit afficher la
## scène entière peut forcer la position de sa racine.
var root_position_override_enabled := false
var root_position_override := Vector2.ZERO
## Un écran qui fournit son propre fond plein écran (menu principal) désactive
## la couleur de fond de la scène ; l'image de fond éventuelle se masque avec
## `hidden_animations`, sans toucher au logo ni aux boutons dessinés par le
## même SceneView.
var draw_background_color := true
var _scene: Dictionary = {}
var _texture_cache: Dictionary = {}
var _missing_textures: Dictionary = {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	custom_minimum_size = Vector2(App.STAGE_SIZE)
	size = Vector2(App.STAGE_SIZE)


func set_scene(name: String) -> void:
	scene_name = name
	fill_shifts.clear()
	_scene = DataStore.get_scene(name)
	if _scene.is_empty():
		push_warning("[SceneView] scène inconnue : %s" % name)
	queue_redraw()


func set_hidden_names(names: PackedStringArray) -> void:
	hidden_names = names
	queue_redraw()


func set_root_position_override(position: Vector2) -> void:
	## `craft` est `isScrollable` : sa racine porte le décalage de la dernière
	## session, qui sortirait la moitié de l'atelier de l'écran.
	root_position_override_enabled = true
	root_position_override = position
	queue_redraw()


func set_hidden_animations(ids: PackedInt32Array) -> void:
	if hidden_animations == ids:
		return
	hidden_animations = ids
	queue_redraw()


func set_hidden_paths(paths: PackedStringArray) -> void:
	## Certaines scènes réutilisent un même nom (`container` dans trophyRoom).
	## Le chemin hiérarchique permet de masquer uniquement la rangée de
	## trophées sans effacer le fond de la DescriptionPane qui porte le même nom.
	hidden_paths = paths
	queue_redraw()


func set_fill_shift(name: String, shift: Vector2) -> void:
	## Déplace le motif d'un MFillSprite sans déplacer son rectangle. `shift`
	## est exprimé en tours de texture, comme les `x_shift`/`y_shift` AS3.
	if name.is_empty():
		return
	var wrapped := Vector2(fposmod(shift.x, 1.0), fposmod(shift.y, 1.0))
	if wrapped.is_zero_approx():
		if not fill_shifts.has(name):
			return
		fill_shifts.erase(name)
	else:
		if fill_shifts.has(name):
			var previous: Vector2 = fill_shifts[name]
			if previous.is_equal_approx(wrapped):
				return
		fill_shifts[name] = wrapped
	queue_redraw()


func _draw() -> void:
	draw_set_transform_matrix(Transform2D.IDENTITY)
	var stage_size := Vector2(App.STAGE_SIZE)

	if _scene.is_empty():
		draw_rect(Rect2(Vector2.ZERO, stage_size), Color8(48, 8, 8))
		return

	var scene_attrs := _dict(_scene.get("attrs", {}))
	if draw_background_color:
		draw_rect(Rect2(Vector2.ZERO, stage_size), _background_color(scene_attrs))
	var scene_to_draw := _scene
	if root_position_override_enabled:
		# Copie locale : l'override ne déplace que la racine de la scène,
		# jamais les racines des objets dessinés par libReference.
		scene_to_draw = _scene.duplicate(true)
		var root_attrs := _dict(scene_to_draw.get("attrs", {}))
		root_attrs["x"] = root_position_override.x
		root_attrs["y"] = root_position_override.y
		scene_to_draw["attrs"] = root_attrs
	_draw_node(scene_to_draw, Transform2D.IDENTITY, 1.0, {}, "")


## Parcours unique du dessin et de la mesure. `measure_id` négatif dessine ;
## sinon les règles de visibilité et de transformation sont les mêmes, mais
## rien n'est dessiné et aucune texture n'est chargée.
func _draw_node(node: Dictionary, parent_transform: Transform2D, parent_alpha: float,
		seen_objects: Dictionary, parent_path: String = "", measure_id: int = -1,
		tops: Array = []) -> void:
	var attrs := _dict(node.get("attrs", {}))
	if attrs.get("visible", true) == false:
		return
	var node_name := str(attrs.get("name", ""))
	var node_path := node_name if parent_path.is_empty() else parent_path + "/" + node_name
	if not hidden_names.is_empty() and hidden_names.has(node_name):
		return
	if not hidden_paths.is_empty() and hidden_paths.has(node_path):
		return
	if not hidden_animations.is_empty() and attrs.has("animation") \
			and hidden_animations.has(int(attrs["animation"])):
		return
	# Voile de fondu plein écran et bruit de transition : jamais dessinés.
	var lower := node_name.to_lower()
	if lower == "fader" or node_name == "noice":
		return
	var scale_x := _number(attrs.get("scaleX", 1.0), 1.0)
	var scale_y := _number(attrs.get("scaleY", 1.0), 1.0)
	if absf(scale_x) < 0.00001 or absf(scale_y) < 0.00001:
		return
	var local_position := Vector2(_number(attrs.get("x", 0.0)), _number(attrs.get("y", 0.0)))
	var local_scale := Vector2(scale_x, scale_y)
	if node_name == "image" and parent_path.ends_with("descFrame"):
		local_position += DESC_PORTRAIT_OFFSET
		local_scale *= DESC_PORTRAIT_SCALE
	var transform: Transform2D = parent_transform * Transform2D(
		_number(attrs.get("r", 0.0)), local_scale, 0.0, local_position)
	var alpha: float = clampf(parent_alpha * _number(attrs.get("alpha", 1.0), 1.0), 0.0, 1.0)
	if alpha <= 0.001:
		return

	if measure_id >= 0:
		if int(attrs.get("animation", -1)) == measure_id:
			var frame := _frame_rect(DataStore.get_texture(int(attrs["animation"])))
			if frame.size.x > 0.0 and frame.size.y > 0.0:
				tops.append(_rect_top(frame, transform))
		if attrs.has("libReference"):
			_draw_reference(str(attrs["libReference"]), transform, alpha, seen_objects,
				measure_id, tops)
	else:
		draw_set_transform_matrix(transform)
		var drawn := false
		if attrs.has("animation"):
			drawn = _draw_animation(attrs, alpha, node_name)
		if not drawn and attrs.has("libReference"):
			_draw_reference(str(attrs["libReference"]), transform, alpha, seen_objects,
				measure_id, tops)
	# Les MTextField ne sont pas dessinés à l'étape 1 (police bitmap + contenu
	# dynamique). Leur échelle 32/16 est une métrique de glyphes, pas un
	# agrandissement d'objet.

	for child_value in _array(node.get("children", [])):
		_draw_node(_dict(child_value), transform, alpha, seen_objects, node_path,
			measure_id, tops)


func animation_tops(animation_id: int) -> PackedFloat32Array:
	## Bords hauts dessinés, en pixels du stage, des nœuds qui portent
	## `animation_id`. Le parcours est celui de `_draw_node` : mêmes règles de
	## visibilité et de transformation, et `_frame_rect` donne le rectangle de
	## frame comme `_draw_animation`. Aucune texture n'est chargée : la mesure
	## marche en headless. Un test peut ainsi vérifier un élément du décor (les
	## deux boutons verts de Records) sans recopier ses coordonnées : déplacer
	## le nœud dans `Data/scenes.json` change la mesure.
	if animation_id < 0 or _scene.is_empty():
		return PackedFloat32Array()
	var scene := _scene
	if root_position_override_enabled:
		# Même copie que `_draw` : l'override ne déplace que la racine.
		scene = _scene.duplicate(true)
		var attrs := _dict(scene.get("attrs", {}))
		attrs["x"] = root_position_override.x
		attrs["y"] = root_position_override.y
		scene["attrs"] = attrs
	var tops: Array = []
	_draw_node(scene, Transform2D.IDENTITY, 1.0, {}, "", animation_id, tops)
	return PackedFloat32Array(tops)


func _frame_rect(texture_data: Dictionary, drawn_size: Vector2 = Vector2.INF,
		tiled: bool = false) -> Rect2:
	## Rectangle local de la frame, partagé par `_draw_animation` et la mesure.
	## `drawn_size` est la taille rendue (celle de `display_size`) ; sans elle
	## (`Vector2.INF`), la taille logique des données suffit, donc la mesure ne
	## charge pas de texture. Une frame FFDec dessinée à sa taille de pixels est
	## le seul écart possible avec la mesure. `tiled` reprend `rect` pour un
	## MFillSprite (`x_repeat`).
	if texture_data.is_empty():
		return Rect2()
	var sprite := _dict(texture_data.get("sprite", {}))
	if sprite.is_empty() or int(sprite.get("frames", 0)) <= 0:
		return Rect2()
	var rect := _dict(texture_data.get("rect", {}))
	var logical := _sprite_size(sprite)
	var natural := drawn_size
	if not natural.is_finite():
		natural = logical
		if natural.x <= 0.0 or natural.y <= 0.0:
			natural = Vector2(_number(rect.get("w", 0.0)), _number(rect.get("h", 0.0)))
	if natural.x <= 0.0 or natural.y <= 0.0:
		return Rect2()
	if tiled:
		natural = Vector2(_number(rect.get("w", natural.x), natural.x),
			_number(rect.get("h", natural.y), natural.y))
	if natural.x <= 0.0 or natural.y <= 0.0:
		return Rect2()
	var mid := _dict(texture_data.get("mid", {}))
	var offset := Vector2(-_number(mid.get("x", 0.0)), -_number(mid.get("y", 0.0)))
	return Rect2(offset - natural / 2.0, natural)


func _rect_top(bounds: Rect2, transform: Transform2D) -> float:
	var top := INF
	for corner in [
		bounds.position,
		Vector2(bounds.end.x, bounds.position.y),
		bounds.end,
		Vector2(bounds.position.x, bounds.end.y),
	]:
		top = minf(top, (transform * corner).y)
	return top


func _draw_animation(attrs: Dictionary, alpha: float, node_name: String = "") -> bool:
	var texture_id := int(attrs.get("animation", -1))
	var texture_data := DataStore.get_texture(texture_id)
	if texture_data.is_empty():
		return false
	var texture := _texture_for(_dict(texture_data.get("sprite", {})),
		int(attrs.get("frame", 0)))
	if texture == null:
		return false

	var tiled := attrs.has("x_repeat") or attrs.has("y_repeat")
	var frame := _frame_rect(texture_data, HangarAssets.display_size(texture), tiled)
	if frame.size.x <= 0.0 or frame.size.y <= 0.0:
		return false
	var tint := Color(1, 1, 1, alpha)
	var draw_texture := _space_layer_texture(texture_id, texture)
	if not tiled:
		draw_texture_rect(draw_texture, frame, false, tint)
		return true

	var repeat_x := maxf(1.0, _number(attrs.get("x_repeat", 1.0), 1.0))
	var repeat_y := maxf(1.0, _number(attrs.get("y_repeat", 1.0), 1.0))
	var tile_width := frame.size.x / repeat_x
	var tile_height := frame.size.y / repeat_y
	var columns := mini(int(ceilf(repeat_x)), 64)
	var rows := mini(int(ceilf(repeat_y)), 64)
	var shift := Vector2.ZERO
	if not node_name.is_empty() and fill_shifts.has(node_name):
		shift = fill_shifts[node_name]
	if not shift.is_zero_approx():
		_draw_shifted_fill(draw_texture, frame, columns, rows, tile_width, tile_height,
			shift, tint)
		return true
	for column in range(columns):
		for row in range(rows):
			var position := frame.position + Vector2(column * tile_width, row * tile_height)
			draw_texture_rect(draw_texture, Rect2(position, Vector2(tile_width, tile_height)),
				false, tint)
	return true


func _draw_shifted_fill(texture: Texture2D, frame: Rect2, columns: int, rows: int,
		tile_width: float, tile_height: float, shift: Vector2, tint: Color) -> void:
	## Remplit le même champ de tuiles que le tracé statique, mais décalé et
	## clippé aux bords du champ. Une tuile supplémentaire de chaque côté
	## garantit qu'aucun trou n'apparaît pendant le défilement.
	var field := Rect2(frame.position, Vector2(columns * tile_width, rows * tile_height))
	var tile_shift := Vector2(shift.x * tile_width, shift.y * tile_height)
	var texture_size := texture.get_size()
	for column in range(-1, columns + 1):
		for row in range(-1, rows + 1):
			var destination := Rect2(
				frame.position + Vector2(column * tile_width, row * tile_height) + tile_shift,
				Vector2(tile_width, tile_height))
			var clipped := destination.intersection(field)
			if clipped.size.x <= 0.001 or clipped.size.y <= 0.001:
				continue
			var region_position := Vector2(
				(clipped.position.x - destination.position.x) / tile_width * texture_size.x,
				(clipped.position.y - destination.position.y) / tile_height * texture_size.y)
			var region_size := Vector2(
				clipped.size.x / tile_width * texture_size.x,
				clipped.size.y / tile_height * texture_size.y)
			draw_texture_rect_region(texture, clipped,
				Rect2(region_position, region_size), tint)


func _draw_reference(ref: String, transform: Transform2D, alpha: float,
		seen_objects: Dictionary, measure_id: int = -1, tops: Array = []) -> bool:
	if seen_objects.has(ref):
		return false
	var object := DataStore.get_object(ref)
	if object.is_empty():
		return false
	seen_objects[ref] = true
	for child_value in _array(object.get("children", [])):
		_draw_node(_dict(child_value), transform, alpha, seen_objects, "",
			measure_id, tops)
	seen_objects.erase(ref)
	return true


static func _space_layer_texture(texture_id: int, texture: Texture2D) -> Texture2D:
	## `l1` : fond bleu assombri, étoiles claires. `l2` : nébuleuse assombrie.
	if SPACE_LAYER_SCALES.has(texture_id):
		return _space_tinted_texture(texture, SPACE_LAYER_SCALES[texture_id])
	return texture


static func _space_tinted_texture(texture: Texture2D, blue_scale: float) -> Texture2D:
	## Assombrit le fond bleu (R+G faible) sans toucher aux cœurs blancs des
	## étoiles ni à l'alpha. Le cache partage le résultat entre toutes les scènes.
	var key := "%d|%.3f" % [texture.get_instance_id(), blue_scale]
	if _space_tint_cache.has(key):
		return _space_tint_cache[key] as Texture2D
	var image := texture.get_image()
	if image == null or image.is_empty():
		push_warning("[SceneView] teinte impossible : image absente")
		return texture
	var tinted: Image = image.duplicate() as Image
	if tinted.is_compressed():
		tinted.decompress()
	tinted.clear_mipmaps()
	tinted.convert(Image.FORMAT_RGBA8)
	var data: PackedByteArray = tinted.get_data()
	var index := 0
	while index + 3 < data.size():
		var r := data[index]
		var g := data[index + 1]
		if r + g < SPACE_BLUE_KEY:
			data[index + 2] = int(round(float(data[index + 2]) * blue_scale))
		index += 4
	var result_image := Image.create_from_data(tinted.get_width(), tinted.get_height(),
		false, Image.FORMAT_RGBA8, data)
	result_image.generate_mipmaps()
	var result := ImageTexture.create_from_image(result_image)
	_space_tint_cache[key] = result
	return result


func _texture_for(sprite: Dictionary, frame: int) -> Texture2D:
	var frame_count := int(sprite.get("frames", 0))
	if frame_count <= 0:
		return null
	var index := clampi(frame, 0, frame_count - 1) + 1
	var directory := str(sprite.get("dir", ""))
	var path := "%s/%s/%d.png" % [App.SPRITE_DIR, directory, index]
	var hd_path := HangarAssets.hd_button_path(directory, index - 1)

	if _texture_cache.has(path):
		return _texture_cache[path] as Texture2D

	var texture: Texture2D = null
	var logical := _sprite_size(sprite)
	if ResourceLoader.exists(hd_path):
		texture = HangarAssets.hd_button_texture(directory, index - 1, logical)
	if texture == null:
		# Scènes SWF : les sprites ré-exportés en HD se dessinent à leur
		# taille logique (le tracé utilise déjà `display_size`). Seul
		# `HangarAssets` choisit la texture : aucune exception par scène.
		texture = HangarAssets.hd_sprite_texture(directory, index - 1, logical)
	if texture == null:
		texture = App.load_texture(path)
	if texture == null:
		if not _missing_textures.has(path):
			push_warning("[SceneView] texture manquante : %s" % path)
			_missing_textures[path] = true
	_texture_cache[path] = texture
	return texture


func _background_color(attrs: Dictionary) -> Color:
	if attrs.has("bgR") and attrs.has("bgG") and attrs.has("bgB"):
		return Color8(
			_clamp_byte(_number(attrs["bgR"])),
			_clamp_byte(_number(attrs["bgG"])),
			_clamp_byte(_number(attrs["bgB"])))
	return Color.BLACK


func _clamp_byte(value: float) -> int:
	return clampi(int(round(clampf(value, 0.0, 1.0) * 255.0)), 0, 255)


func _number(value: Variant, fallback: float = 0.0) -> float:
	if typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT:
		return float(value)
	return fallback


func _dict(value: Variant) -> Dictionary:
	return value if typeof(value) == TYPE_DICTIONARY else {}


func _array(value: Variant) -> Array:
	return value if typeof(value) == TYPE_ARRAY else []


func _sprite_size(sprite: Dictionary) -> Vector2:
	var value: Variant = sprite.get("size", [])
	var size: Array = value if typeof(value) == TYPE_ARRAY else []
	return Vector2(
		float(size[0]) if size.size() > 0 else 0.0,
		float(size[1]) if size.size() > 1 else 0.0)
