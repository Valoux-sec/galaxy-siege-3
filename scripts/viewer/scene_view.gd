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

## Bordures de décor remasterisées (haute résolution, seamless).
## Les PNG d'origine font 256 x 256 et sont étirés 3,2x à l'écran :
## flou au milieu, et la teinte d'origine n'est jamais appliquée (bleu
## brut). Clé : dossier du sprite FFDec. Valeur : PNG de remplacement.
const BORDER_OVERRIDES := {
	"DefineSprite_626_Space_StarB_pic": "res://assets/sprites/space_star_b.png",
	"DefineSprite_628_Space_StarF_pic": "res://assets/sprites/space_star_f.png",
	"DefineSprite_547_Pic_grid": "res://assets/sprites/map_grid.png",
	"DefineSprite_560_Pic_mapLine": "res://assets/sprites/map_line.png",
}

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


## État d'un nœud de scène, commun au dessin et à la mesure. Vide si le nœud
## ne se dessine pas (invisible, masqué, échelle nulle, alpha nul) : les deux
## chemins écartent donc exactement les mêmes nœuds et la mesure ne peut pas
## dériver du dessin.
func _node_state(attrs: Dictionary, parent: Transform2D, parent_alpha: float,
		parent_path: String) -> Dictionary:
	if attrs.get("visible", true) == false:
		return {}
	var node_name := str(attrs.get("name", ""))
	var node_path := node_name if parent_path.is_empty() else parent_path + "/" + node_name
	if not hidden_names.is_empty() and hidden_names.has(node_name):
		return {}
	if not hidden_paths.is_empty() and hidden_paths.has(node_path):
		return {}
	if not hidden_animations.is_empty() and attrs.has("animation") \
			and hidden_animations.has(int(attrs["animation"])):
		return {}
	# Voile de fondu plein écran et bruit de transition : jamais dessinés.
	var lower := node_name.to_lower()
	if lower == "fader" or node_name == "noice":
		return {}
	var scale_x := _number(attrs.get("scaleX", 1.0), 1.0)
	var scale_y := _number(attrs.get("scaleY", 1.0), 1.0)
	if absf(scale_x) < 0.00001 or absf(scale_y) < 0.00001:
		return {}
	var local_position := Vector2(_number(attrs.get("x", 0.0)), _number(attrs.get("y", 0.0)))
	var local_scale := Vector2(scale_x, scale_y)
	if node_name == "image" and parent_path.ends_with("descFrame"):
		local_position += DESC_PORTRAIT_OFFSET
		local_scale *= DESC_PORTRAIT_SCALE
	var transform := parent * Transform2D(
		_number(attrs.get("r", 0.0)), local_scale, 0.0, local_position)
	var alpha := clampf(parent_alpha * _number(attrs.get("alpha", 1.0), 1.0), 0.0, 1.0)
	if alpha <= 0.001:
		return {}
	return {"transform": transform, "alpha": alpha, "name": node_name, "path": node_path}


func _draw_node(node: Dictionary, parent_transform: Transform2D, parent_alpha: float,
		seen_objects: Dictionary, parent_path: String = "") -> void:
	var attrs := _dict(node.get("attrs", {}))
	var state := _node_state(attrs, parent_transform, parent_alpha, parent_path)
	if state.is_empty():
		return
	var transform: Transform2D = state["transform"]
	var alpha: float = state["alpha"]
	var node_name: String = state["name"]
	var node_path: String = state["path"]

	draw_set_transform_matrix(transform)

	var drawn := false
	if attrs.has("animation"):
		drawn = _draw_animation(attrs, alpha, node_name)
	if not drawn and attrs.has("libReference"):
		drawn = _draw_reference(str(attrs["libReference"]), transform, alpha, seen_objects)
	# Les MTextField ne sont pas dessinés à l'étape 1 (police bitmap + contenu
	# dynamique). Leur échelle 32/16 est une métrique de glyphes, pas un
	# agrandissement d'objet.

	for child_value in _array(node.get("children", [])):
		_draw_node(_dict(child_value), transform, alpha, seen_objects, node_path)


func animation_tops(animation_id: int) -> PackedFloat32Array:
	## Bords hauts dessinés, en pixels du stage, des nœuds qui portent
	## `animation_id`. Même règle que `_draw_animation` : la frame se dessine à
	## sa taille logique, centrée sur l'origine du nœud et décalée de `-mid`.
	## Aucune texture n'est chargée : la mesure marche en headless. Un test peut
	## ainsi vérifier un élément du décor (les deux boutons verts de Records)
	## sans recopier ses coordonnées : déplacer le nœud dans `Data/scenes.json`
	## change la mesure.
	var tops := PackedFloat32Array()
	if _scene.is_empty():
		return tops
	var scene := _scene
	if root_position_override_enabled:
		# Même copie que `_draw` : l'override ne déplace que la racine.
		scene = _scene.duplicate(true)
		var attrs := _dict(scene.get("attrs", {}))
		attrs["x"] = root_position_override.x
		attrs["y"] = root_position_override.y
		scene["attrs"] = attrs
	_collect_animation_tops(scene, Transform2D.IDENTITY, 1.0, animation_id,
		tops, {}, "")
	return tops


func _collect_animation_tops(node: Dictionary, parent_transform: Transform2D,
		parent_alpha: float, animation_id: int, tops: PackedFloat32Array,
		seen_objects: Dictionary, parent_path: String) -> void:
	var attrs := _dict(node.get("attrs", {}))
	var state := _node_state(attrs, parent_transform, parent_alpha, parent_path)
	if state.is_empty():
		return
	var transform: Transform2D = state["transform"]
	var alpha: float = state["alpha"]
	var node_path: String = state["path"]
	if int(attrs.get("animation", -1)) == animation_id:
		var bounds := _animation_bounds(attrs)
		if bounds.size.x > 0.0 and bounds.size.y > 0.0:
			tops.append(_rect_top(bounds, transform))
	if attrs.has("libReference"):
		var reference := str(attrs["libReference"])
		if not reference.is_empty() and not seen_objects.has(reference):
			seen_objects[reference] = true
			for child_value in _array(DataStore.get_object(reference).get("children", [])):
				_collect_animation_tops(_dict(child_value), transform, alpha,
					animation_id, tops, seen_objects, "")
			seen_objects.erase(reference)
	for child_value in _array(node.get("children", [])):
		_collect_animation_tops(_dict(child_value), transform, alpha,
			animation_id, tops, seen_objects, node_path)


func _animation_bounds(attrs: Dictionary) -> Rect2:
	## Rectangle local de la frame, sans charger la texture : taille logique de
	## `sprite.size` (celle que `display_size` rend pour une texture HD), ou
	## `rect` en mode remplissage. La mesure suppose que la frame existe ; une
	## frame FFDec dessinée à sa taille de pixels serait le seul écart possible.
	var texture_data := DataStore.get_texture(int(attrs.get("animation", -1)))
	if texture_data.is_empty():
		return Rect2()
	var sprite := _dict(texture_data.get("sprite", {}))
	if sprite.is_empty() or int(sprite.get("frames", 0)) <= 0:
		return Rect2()
	var rect := _dict(texture_data.get("rect", {}))
	var mid := _dict(texture_data.get("mid", {}))
	var size_value: Variant = sprite.get("size", [])
	var size: Array = size_value if typeof(size_value) == TYPE_ARRAY else []
	var natural := Vector2(
		float(size[0]) if size.size() > 0 else 0.0,
		float(size[1]) if size.size() > 1 else 0.0)
	if natural.x <= 0.0 or natural.y <= 0.0:
		natural = Vector2(_number(rect.get("w", 0.0)), _number(rect.get("h", 0.0)))
	if attrs.has("x_repeat") or attrs.has("y_repeat"):
		natural = Vector2(_number(rect.get("w", natural.x), natural.x),
			_number(rect.get("h", natural.y), natural.y))
	if natural.x <= 0.0 or natural.y <= 0.0:
		return Rect2()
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
	var sprite := _dict(texture_data.get("sprite", {}))
	if sprite.is_empty() or int(sprite.get("frames", 0)) <= 0:
		return false

	var texture := _texture_for(sprite, int(attrs.get("frame", 0)))
	if texture == null:
		return false

	var rect := _dict(texture_data.get("rect", {}))
	var mid := _dict(texture_data.get("mid", {}))
	var width := _number(rect.get("w", texture.get_width()), float(texture.get_width()))
	var height := _number(rect.get("h", texture.get_height()), float(texture.get_height()))
	var offset := Vector2(-_number(mid.get("x", 0.0)), -_number(mid.get("y", 0.0)))

	if attrs.has("x_repeat") or attrs.has("y_repeat"):
		var repeat_x := maxf(1.0, _number(attrs.get("x_repeat", 1.0), 1.0))
		var repeat_y := maxf(1.0, _number(attrs.get("y_repeat", 1.0), 1.0))
		var tile_width := width / repeat_x
		var tile_height := height / repeat_y
		var columns := mini(int(ceilf(repeat_x)), 64)
		var rows := mini(int(ceilf(repeat_y)), 64)
		var shift := Vector2.ZERO
		if not node_name.is_empty() and fill_shifts.has(node_name):
			shift = fill_shifts[node_name]
		if not shift.is_zero_approx():
			_draw_shifted_fill(texture, offset, width, height, columns, rows,
				tile_width, tile_height, shift, alpha)
		else:
			for column in range(columns):
				for row in range(rows):
					var position := offset + Vector2(
						-width / 2.0 + column * tile_width,
						-height / 2.0 + row * tile_height)
					draw_texture_rect(texture, Rect2(position, Vector2(tile_width, tile_height)),
						false, Color(1, 1, 1, alpha))
	else:
		var natural := HangarAssets.display_size(texture)
		var position := offset - natural / 2.0
		draw_texture_rect(texture, Rect2(position, natural), false, Color(1, 1, 1, alpha))
	return true


func _draw_shifted_fill(texture: Texture2D, offset: Vector2, width: float,
		height: float, columns: int, rows: int, tile_width: float, tile_height: float,
		shift: Vector2, alpha: float) -> void:
	## Remplit le même champ de tuiles que le tracé statique, mais décalé et
	## clippé aux bords du champ. Une tuile supplémentaire de chaque côté
	## garantit qu'aucun trou n'apparaît pendant le défilement.
	var origin := offset + Vector2(-width / 2.0, -height / 2.0)
	var field := Rect2(origin, Vector2(columns * tile_width, rows * tile_height))
	var tile_shift := Vector2(shift.x * tile_width, shift.y * tile_height)
	var texture_size := texture.get_size()
	var tint := Color(1, 1, 1, alpha)
	for column in range(-1, columns + 1):
		for row in range(-1, rows + 1):
			var destination := Rect2(
				origin + Vector2(column * tile_width, row * tile_height) + tile_shift,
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
		seen_objects: Dictionary) -> bool:
	if seen_objects.has(ref):
		return false
	var object := DataStore.get_object(ref)
	if object.is_empty():
		return false
	seen_objects[ref] = true
	for child_value in _array(object.get("children", [])):
		_draw_node(_dict(child_value), transform, alpha, seen_objects)
	seen_objects.erase(ref)
	return true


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

		var border_path: String = str(BORDER_OVERRIDES.get(directory, ""))
		if not border_path.is_empty() and ResourceLoader.exists(border_path):
			# Bordure remasterisée : elle garde la taille LOGIQUE du sprite
			# d'origine, comme les boutons HD, donc la scène la dessine au
			# même endroit mais nette.
			var border_size: Array = sprite.get("size", [])
			var border_logical := Vector2(
				float(border_size[0]) if border_size.size() > 0 else 0.0,
				float(border_size[1]) if border_size.size() > 1 else 0.0)
			if border_logical.x <= 0.0 or border_logical.y <= 0.0:
				border_logical = Vector2(256, 256)
			_texture_cache[path] = _border_override_texture(border_path, border_logical)
			return _texture_cache[path] as Texture2D

	var texture: Texture2D = null
	if ResourceLoader.exists(hd_path):
		var size_value: Variant = sprite.get("size", [])
		var size: Array = size_value if typeof(size_value) == TYPE_ARRAY else []
		var logical := Vector2(
			float(size[0]) if size.size() > 0 else 0.0,
			float(size[1]) if size.size() > 1 else 0.0)
		texture = HangarAssets.hd_button_texture(directory, index - 1, logical)
	if texture == null:
		texture = App.load_texture(path)
	if texture == null:
		if not _missing_textures.has(path):
			push_warning("[SceneView] texture manquante : %s" % path)
			_missing_textures[path] = true
	_texture_cache[path] = texture
	return texture


static func _border_override_texture(res_path: String, logical: Vector2) -> Texture2D:
	## Charge un PNG de bordure HD et conserve sa taille logique en
	## métadonnée : le dessin de la scène l'adapte comme un bouton HD.
	var source := App.load_texture(res_path)
	if source == null:
		return null
	var image := source.get_image()
	if image == null or image.is_empty():
		return source
	image = image.duplicate()
	if image.is_compressed():
		image.decompress()
	if not image.has_mipmaps():
		image.generate_mipmaps()
	var result := ImageTexture.create_from_image(image)
	result.set_meta("logical_size", logical)
	return result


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
