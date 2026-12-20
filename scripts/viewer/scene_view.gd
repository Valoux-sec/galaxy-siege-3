extends Control
class_name SceneView
## Rendu fidèle d'une scène de données dans un Control de 820 x 480.
##
## Règles reprises du viewer HTML et vérifiées dans MSprite.as / MFillSprite.as :
## - texture centrée sur l'origine du nœud, décalée de -mid ;
## - taille logique de la frame (les PNG FFDec sont recadrés ; les boutons
##   HD gardent leur taille d'origine) ;
## - MFillSprite : UV répétés x_repeat/y_repeat sur la surface, coupés au
##   cadre (la dernière tuile partielle n'est pas agrandie ni débordée) ;
## - scaleX/scaleY seulement (`scale` est redondant) ;
## - libReference : on dessine les enfants de l'objet référencé ;
## - `fader` ignoré (voile de transition) ;
## - ancrage des MTextField (le texte n'est pas rendu à l'étape 1).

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
## Calculs de teinte lancés en arrière-plan (fonds l1/l2) : la première
## transition hors du hangar n'attend plus 800 ms de boucle pixel par pixel.
static var _space_tint_jobs: Dictionary = {}
## Résolution des textures de scène partagée entre les instances : un nouvel
## écran réutilise directement les textures déjà résolues (boutons HD, sprites,
## images 1x) au lieu de refaire EXISTS/recherche pour chaque nœud dessiné.
static var _texture_cache: Dictionary = {}
static var _missing_textures: Dictionary = {}

var scene_name := ""
var hidden_names: PackedStringArray = []
var hidden_paths: PackedStringArray = []
## Certains éléments du décor n'ont pas de nom (boutons, icônes de compteur) :
## on les masque par leur identifiant d'animation. Un écran qui redessine son
## propre HUD peut ainsi retirer les bitmaps statiques qu'il remplace.
var hidden_animations: PackedInt32Array = []
## Animations dont on masque le dessin propre sans masquer les enfants :
## l'icône VENDRE du décor (`trash`, animation 128) disparaît tandis que son
## cadre rouge (enfant `MSlice9`, animation 129) reste visible.
var hidden_self_animations: PackedInt32Array = []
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
## Décor de fond seul : ne dessine que la couleur de fond et les calques
## plein écran (`fill_factor > 0`), en traversant les conteneurs et les
## références. Sert au fond plein écran des bandes latérales de la zone sûre
## Android, derrière une scène repliée dans la zone sûre.
var background_only := false
## Largeur logique étendue (mobile 20:9) : le fond et les calques plein écran
## couvrent `stage_size`, les autres nœuds peuvent être décalés par écran.
var stage_size := Vector2(App.STAGE_SIZE)
var content_shift_x := 0.0
var node_shifts: Dictionary = {}
## Animations étirées sur toute la largeur logique au-delà de 820 px (winroom
## 20:9) : à 820 px rien ne change, au-delà le sprite est centré et étiré.
var stage_fill_animations: PackedInt32Array = []
## Largeur utile (sans marge transparente) des animations étirées, en pixels
## logiques source ; absente = largeur de la frame entière.
var stage_fill_visible_widths: Dictionary = {}
var _scene: Dictionary = {}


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


func set_background_only(value: bool) -> void:
	if background_only == value:
		return
	background_only = value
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


func set_hidden_self_animations(ids: PackedInt32Array) -> void:
	if hidden_self_animations == ids:
		return
	hidden_self_animations = ids
	queue_redraw()


func set_hidden_paths(paths: PackedStringArray) -> void:
	## Certaines scènes réutilisent un même nom (`container` dans trophyRoom).
	## Le chemin hiérarchique permet de masquer uniquement la rangée de
	## trophées sans effacer le fond de la DescriptionPane qui porte le même nom.
	hidden_paths = paths
	queue_redraw()


func set_stage_layout(logical_size: Vector2, shift_x: float = 0.0) -> void:
	## Étend le fond à la largeur logique du stage et décale le contenu de
	## `shift_x` (gouttière ou bord droit) sans étirer les sprites.
	var next_size := Vector2(maxf(App.STAGE_SIZE.x, logical_size.x),
		maxf(App.STAGE_SIZE.y, logical_size.y))
	if stage_size.is_equal_approx(next_size) and is_equal_approx(content_shift_x, shift_x):
		return
	stage_size = next_size
	content_shift_x = shift_x
	queue_redraw()


func set_node_shifts(shifts: Dictionary) -> void:
	## Décalages horizontaux ciblés : nom de nœud, chemin complet ou
	## `anim:<id>` pour les nœuds anonymes (boutons de scène).
	if node_shifts == shifts:
		return
	node_shifts = shifts.duplicate()
	queue_redraw()


func set_stage_fill_animations(ids: PackedInt32Array,
		visible_widths: Dictionary = {}) -> void:
	if stage_fill_animations == ids and stage_fill_visible_widths == visible_widths:
		return
	stage_fill_animations = ids
	stage_fill_visible_widths = visible_widths.duplicate()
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
	_draw_node(scene_to_draw, Transform2D.IDENTITY, 1.0, {}, "", -1, [], false, true)


## Parcours unique du dessin et de la mesure. `measure_id` négatif dessine ;
## sinon les règles de visibilité et de transformation sont les mêmes, mais
## rien n'est dessiné et aucune texture n'est chargée.
func _draw_node(node: Dictionary, parent_transform: Transform2D, parent_alpha: float,
		seen_objects: Dictionary, parent_path: String = "", measure_id: int = -1,
		tops: Array = [], parent_shifted: bool = false,
		is_scene_root: bool = false, depth: int = 0) -> void:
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
	var fill_factor := _full_stage_fill_factor(attrs, local_position, scale_x)
	if fill_factor <= 0.0 and stage_size.x > App.STAGE_SIZE.x + 0.5 \
			and attrs.has("animation") \
			and stage_fill_animations.has(int(attrs["animation"])):
		fill_factor = _stage_fill_factor(attrs, scale_x)
	var shifted_here := false
	if fill_factor > 0.0:
		# Calque plein écran (fond, grille, voile) : centré et étendu à la
		# largeur logique, sans étirement des tuiles. Une marge transparente
		# à droite ou à gauche est compensée pour que l'art utile remplisse
		# exactement la largeur.
		local_position.x = stage_size.x * 0.5
		if not (attrs.has("x_repeat") or attrs.has("y_repeat")):
			var texture_data := DataStore.get_texture(int(attrs["animation"]))
			var frame := _frame_rect(texture_data, Vector2.INF,
				attrs.has("x_repeat") or attrs.has("y_repeat"))
			var visible_width := _stage_fill_visible_width(
				int(attrs["animation"]), frame.size.x)
			local_scale.x *= fill_factor
			if frame.size.x > visible_width:
				local_position.x += (frame.size.x - visible_width) * 0.5 * local_scale.x
		shifted_here = true
	else:
		## Le décalage global de scène ne s'applique qu'à la racine : les enfants
		## héritent de la transformation, sinon ils seraient décalés deux fois.
		var shift := _node_shift(attrs, node_name, node_path, parent_shifted, depth)
		if is_scene_root:
			shift += content_shift_x
		local_position.x += shift
		shifted_here = absf(shift) > 0.001
	var transform: Transform2D = parent_transform * Transform2D(
		_number(attrs.get("r", 0.0)), local_scale, 0.0, local_position)
	var alpha: float = clampf(parent_alpha * _number(attrs.get("alpha", 1.0), 1.0), 0.0, 1.0)
	if alpha <= 0.001:
		return

	var child_parent_shifted := parent_shifted or shifted_here
	var child_depth := depth + 1
	var hide_self := hidden_self_animations.has(int(attrs.get("animation", -1)))
	if measure_id >= 0:
		if not hide_self and int(attrs.get("animation", -1)) == measure_id:
			var frame := _frame_rect(DataStore.get_texture(int(attrs["animation"])))
			if frame.size.x > 0.0 and frame.size.y > 0.0:
				tops.append(_rect_top(frame, transform))
		if not hide_self and attrs.has("libReference"):
			_draw_reference(str(attrs["libReference"]), transform, alpha, seen_objects,
				measure_id, tops, child_parent_shifted, child_depth)
	else:
		# En mode « fond seul », un nœud qui n'est pas plein écran ne se dessine
		# pas, mais ses enfants et références sont parcourus : les calques de
		# fond peuvent vivre dans un conteneur ou un objet référencé.
		var draw_self := (not background_only or fill_factor > 0.0) and not hide_self
		if draw_self:
			draw_set_transform_matrix(transform)
			var drawn := false
			if attrs.has("animation"):
				drawn = _draw_animation(attrs, alpha, node_name, fill_factor)
			if not drawn and attrs.has("libReference"):
				_draw_reference(str(attrs["libReference"]), transform, alpha, seen_objects,
					measure_id, tops, child_parent_shifted, child_depth)
		elif not hide_self and attrs.has("libReference"):
			_draw_reference(str(attrs["libReference"]), transform, alpha, seen_objects,
				measure_id, tops, child_parent_shifted, child_depth)
	# Les MTextField ne sont pas dessinés à l'étape 1 (police bitmap + contenu
	# dynamique). Leur échelle 32/16 est une métrique de glyphes, pas un
	# agrandissement d'objet.

	for child_value in _array(node.get("children", [])):
		_draw_node(_dict(child_value), transform, alpha, seen_objects, node_path,
			measure_id, tops, child_parent_shifted, false, child_depth)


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
	_draw_node(scene, Transform2D.IDENTITY, 1.0, {}, "", animation_id, tops, false, true)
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


func _node_shift(attrs: Dictionary, node_name: String, node_path: String,
		parent_shifted: bool, depth: int = 0) -> float:
	if node_shifts.has(node_path):
		return float(node_shifts[node_path])
	if parent_shifted:
		return 0.0
	if node_shifts.has(node_name):
		return float(node_shifts[node_name])
	if depth == 1 and attrs.has("animation"):
		## Décalage réservé aux nœuds racine de la scène : les enfants qui
		## partagent le même identifiant d'animation (sprites d'emplacement de
		## l'atelier) suivent déjà leur parent et ne doivent pas être décalés.
		var root_key := "root-anim:%d" % int(attrs["animation"])
		if node_shifts.has(root_key):
			return float(node_shifts[root_key])
	if attrs.has("animation"):
		var key := "anim:%d" % int(attrs["animation"])
		if node_shifts.has(key):
			return float(node_shifts[key])
	return 0.0


func _full_stage_fill_factor(attrs: Dictionary, local_position: Vector2,
		scale_x: float) -> float:
	if not attrs.has("animation"):
		return 0.0
	var texture_data := DataStore.get_texture(int(attrs["animation"]))
	if texture_data.is_empty():
		return 0.0
	var tiled := attrs.has("x_repeat") or attrs.has("y_repeat")
	var frame := _frame_rect(texture_data, Vector2.INF, tiled)
	var original_width := frame.size.x * absf(scale_x)
	if original_width < App.STAGE_SIZE.x * 0.85:
		return 0.0
	if absf(local_position.x - App.STAGE_SIZE.x * 0.5) > 80.0:
		return 0.0
	if stage_size.x <= App.STAGE_SIZE.x + 0.5:
		# À la taille de référence, les calques plein écran ne sont étendus
		# que pour le fond seul (bandes latérales de la zone sûre).
		return 1.0 if background_only else 0.0
	return stage_size.x / maxf(original_width, 1.0)


func _stage_fill_factor(attrs: Dictionary, scale_x: float) -> float:
	## Facteur d'étirement d'une animation listée dans `stage_fill_animations` :
	## largeur logique / largeur d'origine, appliqué seulement au-delà de 820 px.
	if stage_size.x <= App.STAGE_SIZE.x + 0.5:
		return 0.0
	var texture_data := DataStore.get_texture(int(attrs["animation"]))
	if texture_data.is_empty():
		return 0.0
	var tiled := attrs.has("x_repeat") or attrs.has("y_repeat")
	var frame := _frame_rect(texture_data, Vector2.INF, tiled)
	var visible_width := _stage_fill_visible_width(
		int(attrs["animation"]), frame.size.x)
	var original_width := visible_width * absf(scale_x)
	if original_width <= 0.0:
		return 0.0
	return stage_size.x / original_width


func _stage_fill_visible_width(animation_id: int, frame_width: float) -> float:
	var visible := float(stage_fill_visible_widths.get(animation_id, frame_width))
	return visible if visible > 0.0 else frame_width


func _draw_animation(attrs: Dictionary, alpha: float, node_name: String = "",
		fill_factor: float = 0.0) -> bool:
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
	if fill_factor > 0.0 and absf(fill_factor - 1.0) > 0.001:
		var extra_width := frame.size.x * (fill_factor - 1.0)
		frame.position.x -= extra_width * 0.5
		frame.size.x *= fill_factor
		repeat_x *= fill_factor
	var shift := Vector2.ZERO
	if not node_name.is_empty() and fill_shifts.has(node_name):
		shift = fill_shifts[node_name]
	_draw_tiled_fill(draw_texture, frame, repeat_x, repeat_y, shift, tint)
	return true


static func _clipped_tile_region(destination: Rect2, field: Rect2,
		tile_size: Vector2, texture_size: Vector2) -> Dictionary:
	## Rectangle visible et région source d'une tuile coupée aux bords du champ.
	## Une tuile partielle (x_repeat fractionnaire) garde sa taille de motif :
	## seule la partie à l'intérieur du cadre est dessinée, sans débordement.
	var clipped := destination.intersection(field)
	if clipped.size.x <= 0.001 or clipped.size.y <= 0.001 \
			or tile_size.x <= 0.0 or tile_size.y <= 0.0:
		return {"dest": Rect2(), "src": Rect2()}
	var region_position := Vector2(
		(clipped.position.x - destination.position.x) / tile_size.x * texture_size.x,
		(clipped.position.y - destination.position.y) / tile_size.y * texture_size.y)
	var region_size := Vector2(
		clipped.size.x / tile_size.x * texture_size.x,
		clipped.size.y / tile_size.y * texture_size.y)
	return {"dest": clipped, "src": Rect2(region_position, region_size)}


static func _tile_regions(frame: Rect2, repeat_x: float, repeat_y: float,
		shift: Vector2, texture_size: Vector2) -> Array:
	## Liste des tuiles visibles, déjà coupées au cadre `frame`. Les tuiles
	## hors cadre sont ignorées et la dernière tuile partielle est réduite à sa
	## partie visible, sans modifier sa taille de motif. Un `shift` (parallaxe)
	## non nul ajoute une tuile de marge de chaque côté.
	var safe_x := maxf(1.0, repeat_x)
	var safe_y := maxf(1.0, repeat_y)
	var tile_width := frame.size.x / safe_x
	var tile_height := frame.size.y / safe_y
	var tile_size := Vector2(tile_width, tile_height)
	var columns := mini(int(ceilf(safe_x)), 64)
	var rows := mini(int(ceilf(safe_y)), 64)
	var tile_shift := Vector2(shift.x * tile_width, shift.y * tile_height)
	var margin := 1 if not shift.is_zero_approx() else 0
	var regions: Array = []
	for column in range(-margin, columns + margin):
		for row in range(-margin, rows + margin):
			var destination := Rect2(
				frame.position + Vector2(column * tile_width, row * tile_height) + tile_shift,
				tile_size)
			var region := _clipped_tile_region(destination, frame, tile_size, texture_size)
			var clipped: Rect2 = region["dest"]
			if clipped.size.x > 0.0 and clipped.size.y > 0.0:
				regions.append(region)
	return regions


func _draw_tiled_fill(texture: Texture2D, frame: Rect2, repeat_x: float,
		repeat_y: float, shift: Vector2, tint: Color) -> void:
	for region_value in _tile_regions(frame, repeat_x, repeat_y, shift, texture.get_size()):
		var region := region_value as Dictionary
		draw_texture_rect_region(texture, region["dest"], region["src"], tint)


func _draw_reference(ref: String, transform: Transform2D, alpha: float,
		seen_objects: Dictionary, measure_id: int = -1, tops: Array = [],
		parent_shifted: bool = false, depth: int = 0) -> bool:
	if seen_objects.has(ref):
		return false
	var object := DataStore.get_object(ref)
	if object.is_empty():
		return false
	seen_objects[ref] = true
	for child_value in _array(object.get("children", [])):
		_draw_node(_dict(child_value), transform, alpha, seen_objects, "",
			measure_id, tops, parent_shifted, false, depth)
	seen_objects.erase(ref)
	return true


static func _space_layer_texture(texture_id: int, texture: Texture2D) -> Texture2D:
	## `l1` : fond bleu assombri, étoiles claires. `l2` : nébuleuse assombrie.
	if SPACE_LAYER_SCALES.has(texture_id):
		return _space_tinted_texture(texture, SPACE_LAYER_SCALES[texture_id])
	return texture


static func prewarm_space_tints() -> void:
	## Lance sur deux threads le calcul des deux couches de fond (textures 25 et
	## 27). Le hangar masque `bg` : le joueur voit le hangar pendant que les
	## images se préparent, et la première carte/boutique n'a plus la boucle
	## pixel par pixel sur le thread principal.
	for id_value in [SPACE_STAR_B, SPACE_STAR_F]:
		var id := int(id_value)
		var data := DataStore.get_texture(id)
		var sprite := _dict(data.get("sprite", {}))
		if sprite.is_empty():
			continue
		var texture := HangarAssets.hd_sprite_texture(str(sprite.get("dir", "")),
			0, _sprite_size(sprite))
		if texture == null:
			continue
		var blue_scale := float(SPACE_LAYER_SCALES[id])
		var key := _space_tint_key(texture, blue_scale)
		if _space_tint_cache.has(key) or _space_tint_jobs.has(key):
			continue
		var image := texture.get_image()
		if image == null or image.is_empty():
			continue
		var job := {"image": image, "scale": blue_scale, "result": null}
		var thread := Thread.new()
		if thread.start(_tint_worker.bind(job)) != OK:
			continue
		_space_tint_jobs[key] = {"thread": thread, "job": job}


static func _tint_worker(job: Dictionary) -> void:
	var image: Image = job.get("image", null) as Image
	job["image"] = null
	if image != null:
		job["result"] = _tinted_image(image, float(job.get("scale", 1.0)))


static func wait_space_tints() -> void:
	## À la fermeture : attend les threads de teinte encore en cours pour ne pas
	## laisser un Thread détruit sans `wait_to_finish`.
	for key in _space_tint_jobs.keys():
		var entry: Dictionary = _space_tint_jobs[key]
		_space_tint_jobs.erase(key)
		var thread: Thread = entry.get("thread", null) as Thread
		if thread != null and thread.is_started():
			thread.wait_to_finish()


static func _tinted_image(image: Image, blue_scale: float) -> Image:
	## Assombrit le fond bleu (R+G faible) sans toucher aux cœurs blancs des
	## étoiles ni à l'alpha. Conversion RGBA8 puis passe sur les octets typés.
	var tinted: Image = image.duplicate() as Image
	if tinted.is_compressed():
		tinted.decompress()
	tinted.clear_mipmaps()
	tinted.convert(Image.FORMAT_RGBA8)
	var data: PackedByteArray = tinted.get_data()
	var size := data.size()
	var index := 0
	while index + 3 < size:
		if int(data[index]) + int(data[index + 1]) < SPACE_BLUE_KEY:
			data[index + 2] = int(round(float(data[index + 2]) * blue_scale))
		index += 4
	var result := Image.create_from_data(tinted.get_width(), tinted.get_height(),
		false, Image.FORMAT_RGBA8, data)
	result.generate_mipmaps()
	return result


static func _space_tint_key(texture: Texture2D, blue_scale: float) -> String:
	return "%d|%.3f" % [texture.get_instance_id(), blue_scale]


static func _space_tinted_texture(texture: Texture2D, blue_scale: float) -> Texture2D:
	## Assombrit le fond bleu (R+G faible) sans toucher aux cœurs blancs des
	## étoiles ni à l'alpha. Le cache partage le résultat entre toutes les scènes.
	var key := _space_tint_key(texture, blue_scale)
	if _space_tint_cache.has(key):
		return _space_tint_cache[key] as Texture2D
	if _space_tint_jobs.has(key):
		var entry: Dictionary = _space_tint_jobs[key]
		_space_tint_jobs.erase(key)
		var thread: Thread = entry.get("thread", null) as Thread
		if thread != null and thread.is_started():
			thread.wait_to_finish()
		var job: Dictionary = entry.get("job", {})
		var prepared: Image = job.get("result", null) as Image
		if prepared != null:
			var ready_texture := ImageTexture.create_from_image(prepared)
			_space_tint_cache[key] = ready_texture
			return ready_texture
	var image := texture.get_image()
	if image == null or image.is_empty():
		push_warning("[SceneView] teinte impossible : image absente")
		return texture
	var result := ImageTexture.create_from_image(_tinted_image(image, blue_scale))
	_space_tint_cache[key] = result
	return result


func _texture_for(sprite: Dictionary, frame: int) -> Texture2D:
	var frame_count := int(sprite.get("frames", 0))
	if frame_count <= 0:
		return null
	var index := clampi(frame, 0, frame_count - 1) + 1
	var directory := str(sprite.get("dir", ""))
	var path := "%s/%s/%d.png" % [App.SPRITE_DIR, directory, index]
	var logical := _sprite_size(sprite)
	var cache_key := "%s|%.2fx%.2f" % [path, logical.x, logical.y]
	if _texture_cache.has(cache_key):
		return _texture_cache[cache_key] as Texture2D

	var texture: Texture2D = null
	# `hd_button_texture` et `hd_sprite_texture` vérifient eux-mêmes la
	# convention de nom et l'existence du fichier : inutile de refaire
	# `ResourceLoader.exists` pour chaque bouton dessiné.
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
	_texture_cache[cache_key] = texture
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


static func _dict(value: Variant) -> Dictionary:
	return value if typeof(value) == TYPE_DICTIONARY else {}


func _array(value: Variant) -> Array:
	return value if typeof(value) == TYPE_ARRAY else []


static func _sprite_size(sprite: Dictionary) -> Vector2:
	var value: Variant = sprite.get("size", [])
	var size: Array = value if typeof(value) == TYPE_ARRAY else []
	return Vector2(
		float(size[0]) if size.size() > 0 else 0.0,
		float(size[1]) if size.size() > 1 else 0.0)
