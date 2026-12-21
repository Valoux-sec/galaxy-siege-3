extends RefCounted
## Kit de calques des tourelles 60/61/62 (Railgun, Scatter Cannon, Tesla Coil).
##
## Sans class_name : chargé par `preload("res://scripts/game/turret_kit.gd")`
## depuis `HangarAssets` (écrans statiques : hangar, boutique, craft, atelier,
## victoire) et `GameView` (rendu animé en jeu). Le manifeste
## `assets/sprites/turrets/manifest.json` décrit chaque calque (rôle, z,
## pivot, niveau minimal `min_level`, croissance `scale_from`).
##
## Progression d'une tourelle :
## - palier de coque 1/8/15 (`tier_for_level`) ;
## - un calque n'apparaît qu'à partir de `min_level` : noyaux secondaires du
##   railgun à 11 (arrière, palier 2) et 19 (regard gauche, palier 3 ;
##   l'optique avant arrive avec la coque du palier 3 à 15, donc 2 noyaux
##   restent visibles de 11 à 18), canons supplémentaires du scatter à 11
##   (central) et 19 (quatrième), jamais quatre canons avant le niveau 19 ;
## - les énergies grandissent de `scale_from` (niveau 1) à 1,0 (niveau 20),
##   échelle 1,0 = art source exact.
##
## Rendu en jeu : toutes les couches tournent autour du pivot du module par
## l'angle de visée ; le canon et ses effets reculent, le socle et les noyaux
## du socle restent fixes ; noyaux, orbe, éclairs et lueurs pulsent selon
## `time_frames` et la cellule du module (déterministe, sans aléa).
## Si le manifeste ou une texture manque, `static_layers()` renvoie un tableau
## vide et `HangarAssets` garde l'ancien composite PNG du palier.

const MANIFEST_PATH := "res://assets/sprites/turrets/manifest.json"
const ROOT := "res://assets/sprites/turrets/"
const MAX_LEVEL := 20
const EFFECT_FAMILIES := {60: "rail", 61: "scatter", 62: "tesla"}

static var _manifest_loaded := false
static var _index: Dictionary = {}
static var _effects: Dictionary = {}
static var _textures: Dictionary = {}
static var _failed: Dictionary = {}


static func tier_for_level(level: int) -> int:
	if level <= 7:
		return 1
	if level <= 14:
		return 2
	return 3


static func _ensure_manifest() -> void:
	if _manifest_loaded:
		return
	_manifest_loaded = true
	var text := ""
	if FileAccess.file_exists(MANIFEST_PATH):
		var file := FileAccess.open(MANIFEST_PATH, FileAccess.READ)
		if file != null:
			text = file.get_as_text()
	if text.is_empty():
		var absolute: String = App.absolute_path(MANIFEST_PATH)
		if FileAccess.file_exists(absolute):
			var raw := FileAccess.open(absolute, FileAccess.READ)
			if raw != null:
				text = raw.get_as_text()
	if text.is_empty():
		return
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var turrets: Variant = (parsed as Dictionary).get("turrets", {})
	if typeof(turrets) != TYPE_DICTIONARY:
		return
	for value in (turrets as Dictionary).values():
		if typeof(value) != TYPE_DICTIONARY:
			continue
		var entry := value as Dictionary
		var type_id := int(entry.get("weapon_type", -1))
		var tier := int(entry.get("tier", 0))
		if type_id < 0 or tier < 1:
			continue
		if not _index.has(type_id):
			_index[type_id] = {}
		(_index[type_id] as Dictionary)[tier] = entry
	var effects: Variant = (parsed as Dictionary).get("effects", {})
	if typeof(effects) == TYPE_DICTIONARY:
		for key in (effects as Dictionary).keys():
			var entry_value: Variant = (effects as Dictionary)[key]
			if typeof(entry_value) != TYPE_DICTIONARY:
				continue
			var effect_entry_value := entry_value as Dictionary
			if not str(effect_entry_value.get("file", "")).is_empty():
				_effects[str(key)] = effect_entry_value


static func usable() -> bool:
	_ensure_manifest()
	return not _index.is_empty()


static func has_kit(type_id: int) -> bool:
	_ensure_manifest()
	return _index.has(type_id)


static func entry_for(type_id: int, level: int) -> Dictionary:
	_ensure_manifest()
	if not _index.has(type_id):
		return {}
	var by_tier: Dictionary = _index[type_id]
	var tier := tier_for_level(clampi(level, 1, MAX_LEVEL))
	if not by_tier.has(tier):
		return {}
	return by_tier[tier] as Dictionary


static func texture_for(file: String) -> Texture2D:
	if file.is_empty():
		return null
	if _textures.has(file):
		return _textures[file] as Texture2D
	if _failed.has(file):
		return null
	var path := ROOT + file
	var image: Image = null
	var absolute: String = App.absolute_path(path)
	if FileAccess.file_exists(absolute):
		image = Image.load_from_file(absolute)
	if image == null or image.is_empty():
		var imported := App.load_texture(path)
		if imported != null:
			image = imported.get_image()
	if image == null or image.is_empty():
		_failed[file] = true
		return null
	image = image.duplicate()
	if image.is_compressed():
		image.decompress()
	if not image.has_mipmaps():
		image.generate_mipmaps()
	var result := ImageTexture.create_from_image(image)
	_textures[file] = result
	return result


static func level_scale(layer: Dictionary, level: int) -> float:
	## Échelle de croissance d'une énergie : `scale_from` au niveau 1, 1,0 au
	## niveau 20. Les calques sans `scale_from` (coque, canons) restent à 1,0.
	var scale_from := float(layer.get("scale_from", 1.0))
	if scale_from >= 1.0:
		return 1.0
	var progress := float(clampi(level, 1, MAX_LEVEL) - 1) / float(MAX_LEVEL - 1)
	return scale_from + (1.0 - scale_from) * clampf(progress, 0.0, 1.0)


static func _geometry(entry: Dictionary) -> Dictionary:
	var geometry: Dictionary = entry.get("geometry", {})
	var canvas: Array = entry.get("canvas", [512, 1])
	var scale_value := float(geometry.get("scale", 0.0))
	if scale_value <= 0.0 or canvas.size() < 2:
		return {}
	var pivot := Vector2(float(geometry.get("game_pivot_x", 0.0)),
		float(geometry.get("game_center_y", 0.0)))
	var center := Vector2(float(canvas[0]) * 0.5, float(canvas[1]) * 0.5)
	return {
		"scale": scale_value,
		"pivot": pivot,
		"center": center,
		"base_offset": (center - pivot) * scale_value,
	}


static func _layer_pivot(layer: Dictionary) -> Vector2:
	var value: Variant = layer.get("pivot", [0.0, 0.0])
	if typeof(value) != TYPE_ARRAY or (value as Array).size() < 2:
		return Vector2.ZERO
	var pivot := value as Array
	return Vector2(float(pivot[0]), float(pivot[1]))


static func _layer_offset(geo: Dictionary, layer: Dictionary, scale_k: float) -> Vector2:
	## Décalage du centre du canevas pour que le calque soit mis à l'échelle
	## `scale_k` autour de son pivot Q : offset = base + (Q - centre) × s × (1 - k).
	## À k = 1, on retrouve exactement `layerOffset` de l'ancien composite.
	var scale_value := float(geo["scale"])
	var center := geo["center"] as Vector2
	var base_offset := geo["base_offset"] as Vector2
	var pivot := _layer_pivot(layer)
	return base_offset + (pivot - center) * scale_value * (1.0 - scale_k)


static func _visible_layers(entry: Dictionary, level: int) -> Array:
	## Calques visibles au niveau donné, triés par `z` croissant (ordre stable
	## pour un même `z`) : le foyer Scatter (z 0) passe avant les canons et le
	## socle, l'orbe Tesla (z 30) avant les éclairs (z 40). Pipeline unique
	## partagé par `static_layers` (écrans) et `draw` (jeu).
	var ranked: Array = []
	var index := 0
	for value in entry.get("layers", []):
		var layer := value as Dictionary
		index += 1
		if int(layer.get("min_level", 1)) > level:
			continue
		ranked.append([int(layer.get("z", 0)), index, layer])
	ranked.sort_custom(func(a: Array, b: Array) -> bool:
		if int(a[0]) == int(b[0]):
			return int(a[1]) < int(b[1])
		return int(a[0]) < int(b[0]))
	var layers: Array = []
	for value in ranked:
		layers.append((value as Array)[2])
	return layers


static func static_layers(type_id: int, level: int) -> Array:
	## Couches du kit pour les écrans statiques, déjà au format de
	## `HangarAssets` (`texture`, `offset`, `rotation`, `scale`, `weapon`) avec
	## les métadonnées `kit*`. Tableau vide si le kit ou une texture manque :
	## l'appelant retombe alors sur le composite PNG du palier.
	if not usable():
		return []
	var entry := entry_for(type_id, level)
	if entry.is_empty():
		return []
	var geo := _geometry(entry)
	if geo.is_empty():
		return []
	var result: Array = []
	var scale_value := float(geo["scale"])
	for value in _visible_layers(entry, level):
		var layer := value as Dictionary
		var texture := texture_for(str(layer.get("file", "")))
		if texture == null:
			return []
		var k := level_scale(layer, level)
		result.append({
			"texture": texture,
			"offset": _layer_offset(geo, layer, k),
			"rotation": 0.0,
			"scale": Vector2(scale_value * k, scale_value * k),
			"weapon": true,
			"kit": true,
			"kit_role": str(layer.get("role", "")),
			"kit_barrel": int(layer.get("barrel", 0)),
			"kit_z": int(layer.get("z", 0)),
			"kit_min_level": int(layer.get("min_level", 1)),
		})
	return result


static func _recoils(layer: Dictionary) -> bool:
	## Le canon et ses effets attachés reculent ; le socle et les noyaux du
	## socle (railgun, foyer scatter, noyau tesla) restent fixes.
	var role := str(layer.get("role", ""))
	if role == "cannon" or role.begins_with("cannon_barrel"):
		return true
	if role == "beam" or role == "energy_orb" or role == "lightning":
		return true
	if role == "muzzle_glow" or role.begins_with("muzzle_glow_barrel"):
		return true
	return role.begins_with("vent_glow_barrel")


static func _animate(family: String, layer: Dictionary, frames: int, phase: float,
		kick: float) -> Dictionary:
	## Pulsation et scintillement déterministes d'un calque d'effet. `kick`
	## (0-1) amplifie lueurs et éclairs au tir. Renvoie {scale, alpha, slide}.
	var role := str(layer.get("role", ""))
	var barrel := float(int(layer.get("barrel", 0)))
	var t := float(frames)
	var offset_phase := barrel * 1.7
	# Les noyaux du socle pulsent seuls : le recul du canon ne les touche ni en
	# position ni en échelle (le `kick` est réservé aux effets du canon).
	if role == "energy_core" and family == "scatter":
		var wave := sin(t * 0.13 + phase)
		return {
			"scale": 1.0 + 0.055 * wave,
			"alpha": clampf(0.86 + 0.14 * (0.5 + 0.5 * sin(t * 0.23 + phase * 1.3)),
				0.0, 1.0),
			"slide": 0.0,
		}
	if role == "energy_core" or role.begins_with("energy_core_"):
		var wave := sin(t * 0.11 + phase + barrel)
		return {
			"scale": 1.0 + 0.04 * wave,
			"alpha": clampf(0.92 + 0.08 * (0.5 + 0.5 * sin(t * 0.17 + phase * 0.7 + barrel)),
				0.0, 1.0),
			"slide": 0.0,
		}
	if role == "energy_orb":
		return {
			"scale": 1.0 + 0.055 * sin(t * 0.11 + phase) + 0.06 * kick,
			"alpha": clampf(0.92 + 0.08 * (0.5 + 0.5 * sin(t * 0.16 + phase + 1.1))
				+ 0.1 * kick, 0.0, 1.0),
			"slide": sin(t * 0.075 + phase) * 0.6,
		}
	if role == "lightning":
		var flicker := 0.5 + 0.5 * sin(t * 0.37 + phase * 1.9
			+ 2.0 * sin(t * 0.11 + phase))
		return {
			"scale": 1.0 + 0.04 * sin(t * 0.19 + phase + 2.4) + 0.07 * kick,
			"alpha": clampf(0.66 + 0.34 * flicker + 0.3 * kick, 0.0, 1.0),
			"slide": 0.0,
		}
	if role == "beam":
		return {
			"scale": 1.0 + 0.02 * sin(t * 0.16 + phase) + 0.03 * kick,
			"alpha": clampf(0.68 + 0.32 * (0.5 + 0.5 * sin(t * 0.16 + phase))
				+ 0.3 * kick, 0.0, 1.0),
			"slide": 0.0,
		}
	if role == "muzzle_glow" or role.begins_with("muzzle_glow_barrel") \
			or role.begins_with("vent_glow_barrel"):
		var wave := 0.5 + 0.5 * sin(t * 0.21 + phase + offset_phase)
		return {
			"scale": 1.0 + 0.05 * sin(t * 0.19 + phase + offset_phase) + 0.12 * kick,
			"alpha": clampf(0.62 + 0.38 * wave + 0.4 * kick, 0.0, 1.0),
			"slide": 0.0,
		}
	return {"scale": 1.0, "alpha": 1.0, "slide": 0.0}


static func draw(canvas: Variant, module: Variant, at: Vector2, angle: float,
		frames: int, tint: Color = Color(1, 1, 1, 1)) -> bool:
	## Dessine une tourelle 60/61/62 par calques animés. `at` est la position
	## écran du module, `angle` l'orientation de la tourelle dans le monde
	## (`gun.angle` pour un tireur, rotation du vaisseau sinon). Renvoie faux
	## si le module n'a pas de kit (l'appelant garde alors son dessin normal).
	if canvas == null or module == null:
		return false
	var type_id := int(module.type_id)
	if not has_kit(type_id):
		return false
	var level := int(module.level)
	var entry := entry_for(type_id, level)
	if entry.is_empty():
		return false
	var geo := _geometry(entry)
	if geo.is_empty():
		return false
	var family := str(entry.get("family", ""))
	var gun: Variant = module.gun if module.is_shooter else null
	var recoil := 0.0
	var kick := 0.0
	if gun != null:
		recoil = float(gun.recoil)
		kick = clampf(-recoil / 7.0, 0.0, 1.0)
	var cell: Variant = module.cell
	var phase := 0.0
	if cell != null:
		phase = float(int(cell.x)) * 0.73 + float(int(cell.y)) * 1.19
	var scale_value := float(geo["scale"])
	var drawn := false
	for value in _visible_layers(entry, level):
		var layer := value as Dictionary
		var texture := texture_for(str(layer.get("file", "")))
		if texture == null:
			continue
		var animation := _animate(family, layer, frames, phase, kick)
		var k := level_scale(layer, level) * float(animation["scale"])
		var offset := _layer_offset(geo, layer, k)
		if _recoils(layer):
			offset.x += recoil
		offset.y += float(animation["slide"])
		var size := texture.get_size()
		var alpha := clampf(tint.a * float(animation["alpha"]), 0.0, 1.0)
		canvas.draw_set_transform(at + offset.rotated(angle), angle,
			Vector2(scale_value * k, scale_value * k))
		canvas.draw_texture_rect(texture, Rect2(-size * 0.5, size), false,
			Color(tint.r, tint.g, tint.b, alpha))
		drawn = true
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return drawn


static func is_kit_type(type_id: int) -> bool:
	## Vrai pour les trois tourelles à effets partagés (60 Railgun, 61 Scatter,
	## 62 Tesla) : leurs tirs utilisent le flash, le projectile, l'anneau de
	## chargement et l'explosion du kit.
	return EFFECT_FAMILIES.has(type_id)


static func effect_entry(key: String) -> Dictionary:
	_ensure_manifest()
	if not _effects.has(key):
		return {}
	return _effects[key] as Dictionary


static func effect_key(type_id: int, kind: String) -> String:
	## Clé d'effet du manifeste : `<famille>_<kind>` (`rail_muzzle_flash`,
	## `scatter_projectile`, `tesla_charge`…) ; l'explosion est commune aux
	## trois familles (`explosion`). Vide pour un type hors kit (ou une
	## combinaison inconnue).
	if kind == "explosion":
		return "explosion"
	if not EFFECT_FAMILIES.has(type_id):
		return ""
	return "%s_%s" % [str(EFFECT_FAMILIES[type_id]), kind]


static func effect_texture(key: String) -> Texture2D:
	var entry := effect_entry(key)
	if entry.is_empty():
		return null
	return texture_for(str(entry.get("file", "")))


static func effect_anchor(key: String) -> String:
	## Ancre du manifeste : `muzzle` (flash, chargement : posé au point de
	## bouche) ou `center` (projectile, explosion : centré sur la cible).
	return str(effect_entry(key).get("anchor", "center"))


static func effect_pivot(key: String) -> Vector2:
	## Pivot dans le canevas PNG de l'effet (le point qui tombe sur l'ancre).
	var entry := effect_entry(key)
	if entry.is_empty():
		return Vector2.ZERO
	var value: Variant = entry.get("pivot", [])
	if typeof(value) == TYPE_ARRAY and (value as Array).size() >= 2:
		return Vector2(float((value as Array)[0]), float((value as Array)[1]))
	var canvas: Variant = entry.get("canvas", [])
	if typeof(canvas) == TYPE_ARRAY and (canvas as Array).size() >= 2:
		return Vector2(float((canvas as Array)[0]), float((canvas as Array)[1])) * 0.5
	return Vector2.ZERO


static func effect_scale(key: String) -> float:
	## Échelle du canevas pour que la zone dense mesure `game_width` pixels en
	## jeu : `game_width / dense_rect[2]` (largeur dense du manifeste).
	var entry := effect_entry(key)
	if entry.is_empty():
		return 0.0
	var dense: Variant = entry.get("dense_rect", [])
	var dense_width := 0.0
	if typeof(dense) == TYPE_ARRAY and (dense as Array).size() >= 3:
		dense_width = float((dense as Array)[2])
	var game_width := float(entry.get("game_width", 0.0))
	if dense_width > 0.0 and game_width > 0.0:
		return game_width / dense_width
	return float(entry.get("scale", 0.0))


static func draw_effect(canvas: Variant, key: String, at: Vector2,
		rotation: float = 0.0, scale_mul: float = 1.0, alpha: float = 1.0,
		tint: Color = Color(1, 1, 1, 1)) -> bool:
	## Dessine un effet partagé du manifeste. `at` porte l'ancre (`muzzle` ou
	## `center`), le pivot du manifeste reste fixe dans le canevas, la largeur
	## dense vaut `game_width` × `scale_mul` (échelle = game_width / largeur
	## dense). `tint` teinte l'image, `alpha` multiplie son opacité. Renvoie
	## faux si la clé ou la texture manque (l'appelant garde son repli).
	if canvas == null or key.is_empty():
		return false
	var texture := effect_texture(key)
	if texture == null:
		return false
	var scale_value := effect_scale(key) * scale_mul
	if scale_value <= 0.0:
		return false
	var size := texture.get_size()
	canvas.draw_set_transform(at, rotation, Vector2(scale_value, scale_value))
	canvas.draw_texture_rect(texture, Rect2(-effect_pivot(key), size), false,
		Color(tint.r, tint.g, tint.b, clampf(alpha * tint.a, 0.0, 1.0)))
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return true
