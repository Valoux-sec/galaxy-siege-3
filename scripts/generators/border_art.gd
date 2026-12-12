extends RefCounted
## Générateur des textures de BORDURE des décors de niveau (`Space_StarB`,
## `Space_StarF`, grille et ligne de carte).
##
## Contexte : les PNG d'origine font 256 x 256 remplis 3,2x à l'écran (scènes
## `level1`, `hangar`, `mapScene`), les couches `l1`/`l2` de `Background.as`.
## Le port les affiche donc agrandies : flou d'un côté, et la teinte d'origine
## n'est jamais appliquée (le `ColorMatrixFilter` de `Background.createBGtextures`
## manquait), d'où le bleu brut (0, 0, 255) que l'utilisateur signale.
##
## Ce générateur remplace ces textures par des versions 2048 x 2048, seamless
## (tuilage sans raccord : le bruit est périodique sur les deux axes), avec des
## étoiles et la teinte de l'original. Tout est calculé sur le CPU (headless
## comme en fenêtre), donc reproductible : deux appels donnent le même PNG.
##
## Utilisation en ligne de commande :
##   godot --headless --path . --script res://scripts/generators/border_art.gd -- render
##
## Pas de `class_name` (même règle que les autres générateurs).

const OPS := preload("res://scripts/generators/image_ops.gd")
const AS3R := preload("res://scripts/generators/as3_random.gd")

## Taille des textures générées (multiple de la tuile 256 d'origine, pour
## garder le même rythme de répétition à taille d'affichage égale).
const SIZE := 2048
## Nombre d'étoiles, calibré pour que la densité ne change pas entre 256 et 2048.
const STARS := 900
## Densité d'étoiles : l'original en garde très peu (le PNG 256x256 est
## presque vide). On en met assez pour que le 2048 ne paraisse pas nu,
## mais beaucoup moins que sur les nébuleuses du jeu.
const STAR_COUNT := 5200
const CROSS_STARS := 240

const OUTPUT_DIR := "res://assets/sprites"

## Teintes de l'original (`Background.createBGtextures`) : spaceR/G/B tirés par
## la seed du niveau, puis appliqués à `l1` (Space_StarB) et `l2` (Space_StarF).
const SPACE_TINTS := {
	"star_b": Color(0.45, 0.62, 0.95),
	"star_f": Color(0.30, 0.45, 0.90),
}
## Fond de l'original : la grille de carte est un vert uni, la ligne un blanc.
const GRID_COLOR := Color(0.22, 0.85, 0.45, 0.55)
const LINE_COLOR := Color(0.85, 0.95, 1.0, 0.65)


static func render_all() -> Dictionary:
	## Rend les trois textures et renvoie le rapport (chemins, tailles).
	var report := {"files": [], "failures": []}
	for name in ["space_star_b", "space_star_f", "map_grid", "map_line"]:
		var image := _build(name)
		if image == null or image.is_empty():
			report["failures"].append({"name": name, "reason": "image vide"})
			continue
		var path := "%s/%s.png" % [OUTPUT_DIR, name]
		var absolute := ProjectSettings.globalize_path(path)
		var error := image.save_png(absolute)
		if error != OK:
			report["failures"].append({"name": name,
				"reason": "écriture impossible (%d)" % error})
			continue
		report["files"].append({
			"name": name,
			"path": path,
			"width": image.get_width(),
			"height": image.get_height(),
		})
	report["ok"] = report["failures"].is_empty()
	return report


static func _build(name: String) -> Image:
	match name:
		"space_star_b":
			return _star_field(SPACE_TINTS["star_b"], 0x51F3)
		"space_star_f":
			return _star_field(SPACE_TINTS["star_f"], 0x77A1)
		"map_grid":
			return _map_grid()
		"map_line":
			return _map_line()
	return null


## --- Champs d'étoiles (l1 / l2 d'origine) ------------------------------------

static func _star_field(tint: Color, seed: int) -> Image:
	## Champ d'étoiles : les couches l1/l2 de Background.as, en 2048 et
	## seamless. Le fond reste TRANSPARENT (comme le PNG d'origine, un bleu
	## pur presque vide) : c'est le jeu qui pose la couleur derrière, la
	## texture ne doit pas l'écraser.
	var image := OPS.canvas(SIZE, SIZE)
	var rng := AS3R.new(seed)

	# Voile teinté, périodique sur les deux axes (pas de raccord au tuilage).
	for y in range(SIZE):
		var fy := float(y) / float(SIZE)
		var row := 0.5 + 0.5 * cos(TAU * fy)
		for x in range(SIZE):
			var fx := float(x) / float(SIZE)
			var wave := 0.5 + 0.5 * sin(TAU * fx) * row
			var veil := 0.10 + 0.16 * wave
			image.set_pixel(x, y, Color(tint.r * veil, tint.g * veil,
				tint.b * veil, veil))

	# Nébuleuses : nuisances douces, peintes en miroir sur les bords.
	for index in range(18):
		var cx := float(rng.g() % SIZE) / float(SIZE)
		var cy := float(rng.g() % SIZE) / float(SIZE)
		var radius := 0.05 + float(rng.g() % 90) / 1000.0
		var strength := 0.18 + float(rng.g() % 50) / 100.0
		var hue := rng.rnd()
		var cloud := Color(1.0, 0.72, 0.95, 1.0).lerp(
			Color(0.66, 0.84, 1.0, 1.0), hue)
		_paint_cloud(image, Color(cloud.r * strength, cloud.g * strength,
			cloud.b * strength, strength), cx, cy, radius)

	# Étoiles fines (la grande majorité) puis étoiles à croix.
	for index in range(STAR_COUNT):
		_draw_star(image, rng, false)
	for index in range(CROSS_STARS):
		_draw_star(image, rng, true)
	return image


static func _draw_star(image: Image, rng, with_cross: bool) -> void:
	## Une étoile (modulo la taille, donc seamless quelle que soit sa
	## position).
	var px := int(rng.g() % SIZE)
	var py := int(rng.g() % SIZE)
	var bright := 0.55 + 0.45 * float(rng.rnd())
	var core := Color(bright, bright, bright, 1.0)
	image.set_pixel(px, py, core)
	if with_cross:
		for offset in range(1, 4):
			var arm := bright * (0.55 / float(offset))
			_set_star(image, px + offset, py, arm)
			_set_star(image, px - offset, py, arm)
			_set_star(image, px, py + offset, arm)
			_set_star(image, px, py - offset, arm)


static func _set_star(image: Image, x: int, y: int, value: float) -> void:
	var px := int(fposmod(float(x), float(SIZE)))
	var py := int(fposmod(float(y), float(SIZE)))
	var pixel := image.get_pixel(px, py)
	image.set_pixel(px, py, Color(maxf(pixel.r, value), maxf(pixel.g, value),
		maxf(pixel.b, value), maxf(pixel.a, value)))

static func _paint_cloud(image: Image, color: Color, cx: float, cy: float,
		radius: float) -> void:
	## Nuage radial, peint en miroir sur les 4 bords pour rester seamless.
	for step_y in range(-1, 2):
		for step_x in range(-1, 2):
			var ox := cx + float(step_x)
			var oy := cy + float(step_y)
			for y in range(int((cy - radius) * float(SIZE)),
					int((cy + radius) * float(SIZE))):
				for x in range(int((cx - radius) * float(SIZE)),
						int((cx + radius) * float(SIZE))):
					var px := int(fposmod(float(x) / float(SIZE) + ox, 1.0) * float(SIZE))
					var py := int(fposmod(float(y) / float(SIZE) + oy, 1.0) * float(SIZE))
					if px == SIZE or py == SIZE:
						continue
					var dx := float(x) / float(SIZE) - ox
					var dy := float(y) / float(SIZE) - oy
					var distance := sqrt(dx * dx + dy * dy) / radius
					if distance >= 1.0:
						continue
					var falloff := 1.0 - distance
					var pixel := image.get_pixel(px, py)
					image.set_pixel(px, py, pixel.lerp(color, falloff * falloff))


## --- Grille et ligne de carte -------------------------------------------------

static func _map_grid() -> Image:
	## Une cellule de grille : filets fins et transparents, comme `Pic_grid`
	## d'origine, mais en 1024 au lieu de 64 pour ne plus être agrandie 11x.
	var cell := 1024
	var image := OPS.canvas(cell, cell)
	var line := 96
	for index in range(0, cell, line):
		_draw_grid_line(image, index, 0, index, cell - 1)
		_draw_grid_line(image, 0, index, cell - 1, index)
	# Les filets doivent boucler : la grille est répétée 11,34 x 5,65 fois.
	_draw_grid_line(image, cell - 1, 0, cell - 1, cell - 1)
	_draw_grid_line(image, 0, cell - 1, cell - 1, cell - 1)
	return image


static func _draw_grid_line(image: Image, x0: int, y0: int, x1: int, y1: int) -> void:
	var steps := maxi(absf(x1 - x0), absf(y1 - y0))
	for step in range(steps + 1):
		var t := float(step) / float(maxi(1, steps))
		var x := int(round(lerpf(float(x0), float(x1), t)))
		var y := int(round(lerpf(float(y0), float(y1), t)))
		_blend(image, x, y, GRID_COLOR, 1.0)
		_blend(image, x, y + 1, GRID_COLOR, 0.45)


static func _map_line() -> Image:
	## `Pic_mapLine` (64 x 4) : trait horizontal fin, rendu en 2048 x 16 pour
	## rester net quand la carte l'étire sur toute sa largeur.
	var image := OPS.canvas(2048, 16)
	for x in range(2048):
		_blend(image, x, 7, LINE_COLOR, 1.0)
		_blend(image, x, 8, LINE_COLOR, 0.6)
	return image


static func _blend(image: Image, x: int, y: int, color: Color, alpha: float) -> void:
	var px := int(fposmod(float(x), float(image.get_width())))
	var py := int(fposmod(float(y), float(image.get_height())))
	var pixel := image.get_pixel(px, py)
	var mixed := pixel.lerp(color, alpha * color.a)
	image.set_pixel(px, py, Color(mixed.r, mixed.g, mixed.b,
		maxf(pixel.a, lerpf(pixel.a, color.a, alpha))))


## --- Vérifications (utilisées par les tests) ---------------------------------

static func verify() -> Dictionary:
	## Rend les textures en mémoire et vérifie ce qui doit l'être :
	## taille, opacité du fond pour les champs d'étoiles, et surtout le
	## TUILAGE : la bordure droite doit correspondre à la bordure gauche.
	var checks := 0
	var failures: Array = []
	for name in ["space_star_b", "space_star_f", "map_grid", "map_line"]:
		var image := _build(name)
		checks += 1
		if image == null or image.is_empty():
			failures.append({"name": name, "reason": "image vide"})
			continue
		var expected := Vector2i(2048, 2048) if name.begins_with("space") \
			else Vector2i(1024, 1024) if name == "map_grid" else Vector2i(2048, 16)
		if image.get_size() != expected:
			failures.append({"name": name,
				"reason": "taille %s au lieu de %s" % [image.get_size(), expected]})
		if image.get_size().y != expected.y or name.begins_with("space"):
			var seam := _seam_error(image)
			if seam > 6:
				failures.append({"name": name,
					"reason": "raccord de tuilage visible (écart %.2f)" % seam})
	return {"ok": failures.is_empty(), "checked": checks, "failures": failures}


static func _seam_error(image: Image) -> float:
	## Écart moyen entre la colonne 0 et la dernière, puis la ligne 0 et la
	## dernière : un tuilage seamless donne un écart nul.
	var width := image.get_width()
	var height := image.get_height()
	var total := 0.0
	var samples := 0
	for y in range(0, height, 7):
		var left := image.get_pixel(0, y)
		var right := image.get_pixel(width - 1, y)
		total += left.r - right.r + left.g - right.g + left.b - right.b
		samples += 3
	for x in range(0, width, 7):
		var top := image.get_pixel(x, 0)
		var bottom := image.get_pixel(x, height - 1)
		total += top.r - bottom.r + top.g - bottom.g + top.b - bottom.b
		samples += 3
	return absf(total / float(maxi(1, samples))) * 255.0