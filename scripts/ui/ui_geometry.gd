## Lecture de la géométrie d'écran depuis `Data/ui/*.json`.
##
## Pourquoi ce fichier existe
## ------------------------
## La géométrie (`Rect2` de zones cliquables, `Vector2` de positions de dessin)
## était jusqu'ici enterrée dans le code de chaque overlay, sous forme de
## constantes. Trois conséquences :
##
##   - les mêmes nombres étaient recopiés entre `*_overlay.gd`, `*_tests.gd` et
##     `*_renderer.gd`, et dérivaient silencieusement ;
##   - rien ne pouvait vérifier qu'une zone reste dans le scène 820 × 480, et
##     deux zones ne se recouvrent pas (le bug `SHIP_LEVEL_RECT` /
##     `SHIP_UPGRADE_RECT`, 44 px de recouvrement, est resté invisible) ;
##   - corriger un décalage imposait de lire 1 000 lignes de dessin.
##
## Désormais chaque écran expose `UIGeometry.rect("settings", "MUSIC_RECT")` et
## les nombres vivent dans `Data/ui/settings.json`, relus par un test
## (`--verify-ui-geometry`) qui contrôle les bornes et les recouvrements
## déclarés avant même de dessiner quoi que ce soit.
##
## Pas de `class_name` volontaire : les classes globales sont enregistrées par
## le cache de l'éditeur, absent d'un export. Les fichiers qui ont besoin de
## cette classe la déclarent en `const UIGeometry := preload(...)`.

const DIR := "res://Data/ui"

static var _screens: Dictionary = {}


## Charge (et met en cache) un écran. Retourne `{}` si le fichier manque.
static func screen(name: String) -> Dictionary:
	if name.is_empty():
		return {}
	if _screens.has(name):
		return _screens[name]
	var path := "%s/%s.json" % [DIR, name]
	var data: Dictionary = {}
	if FileAccess.file_exists(path):
		var file := FileAccess.open(path, FileAccess.READ)
		if file != null:
			var parsed: Variant = JSON.parse_string(file.get_as_text())
			if parsed is Dictionary:
				data = parsed
			else:
				push_error("[UIGeometry] %s n'est pas un objet JSON." % path)
		else:
			push_error("[UIGeometry] %s illisible." % path)
	else:
		push_error("[UIGeometry] fichier de géométrie manquant : %s" % path)
	_screens[name] = data
	return data


static func _warn(screen_name: String, key: String, why: String) -> void:
	push_error("[UIGeometry] %s:%s %s" % [screen_name, key, why])


## Zone cliquable `[x, y, largeur, hauteur]`.
static func rect(screen_name: String, key: String) -> Rect2:
	var table: Dictionary = screen(screen_name).get("rects", {})
	if not table.has(key):
		_warn(screen_name, key, "introuvable dans rects"); return Rect2()
	var raw: Variant = table[key]
	if not (raw is Array) or (raw as Array).size() != 4:
		_warn(screen_name, key, "doit être [x, y, w, h]"); return Rect2()
	var a: Array = raw
	if typeof(a[0]) != TYPE_FLOAT and typeof(a[0]) != TYPE_INT:
		_warn(screen_name, key, "valeurs non numériques"); return Rect2()
	return Rect2(float(a[0]), float(a[1]), float(a[2]), float(a[3]))


## Position `[x, y]`.
static func vector(screen_name: String, key: String) -> Vector2:
	var table: Dictionary = screen(screen_name).get("vectors", {})
	if not table.has(key):
		_warn(screen_name, key, "introuvable dans vectors"); return Vector2.ZERO
	var raw: Variant = table[key]
	if not (raw is Array) or (raw as Array).size() != 2:
		_warn(screen_name, key, "doit être [x, y]"); return Vector2.ZERO
	var a: Array = raw
	return Vector2(float(a[0]), float(a[1]))


## Taille `[largeur, hauteur]` d'une zone déclarée dans `sizes`.
static func size(screen_name: String, key: String) -> Vector2:
	var table: Dictionary = screen(screen_name).get("sizes", {})
	if not table.has(key):
		_warn(screen_name, key, "introuvable dans sizes"); return Vector2.ZERO
	var raw: Variant = table[key]
	if not (raw is Array) or (raw as Array).size() != 2:
		_warn(screen_name, key, "doit être [w, h]"); return Vector2.ZERO
	var a: Array = raw
	return Vector2(float(a[0]), float(a[1]))


## Dimensions de la scène déclarée par l'écran (défaut 820 × 480).
static func stage_size(screen_name: String) -> Vector2:
	var raw: Variant = screen(screen_name).get("stage", {})
	if not (raw is Dictionary):
		return Vector2(820.0, 480.0)
	return Vector2(float((raw as Dictionary).get("w", 820)),
		float((raw as Dictionary).get("h", 480)))


## Paires de zones qui ne doivent JAMAIS se recouvrir.
## Format : `[["A", "B"], ...]`. Le recouvrement toléré est dans `tolerance`.
static func no_overlap(screen_name: String) -> Array:
	var raw: Variant = screen(screen_name).get("noOverlap", [])
	if raw is Array:
		return raw
	return []


## Toutes les clés déclarées d'un écran (pour les tests et les outils).
static func keys(screen_name: String) -> Array:
	var data := screen(screen_name)
	var out: Array = []
	for group in ["rects", "vectors", "sizes"]:
		for key in (data.get(group, {}) as Dictionary).keys():
			out.append(key)
	return out


static func known_screens() -> Array:
	var out: Array = []
	var dir := DirAccess.open(DIR)
	if dir == null:
		return out
	for file in dir.get_files():
		if file.ends_with(".json"):
			out.append(file.get_basename())
	return out


## Rectangles des nœuds d'un layout de scène, dans le repère du contrôle
## `layout`. Masque le layout si demandé. Sans nœud, retourne un dictionnaire
## vide.
static func layout_rects(layout: Node, hide_layout: bool = true) -> Dictionary:
	var out: Dictionary = {}
	if layout == null:
		return out
	var origin := Vector2.ZERO
	if layout is Control:
		origin = (layout as Control).position
	for value in layout.get_children():
		var control := value as Control
		if control == null:
			continue
		out[String(control.name)] = Rect2(control.position + origin, control.size)
	if hide_layout:
		layout.visible = false
	return out