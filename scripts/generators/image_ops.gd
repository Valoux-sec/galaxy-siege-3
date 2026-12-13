class_name GenImageOps
extends RefCounted
## Opérations bitmap CPU pour les générateurs (pas de rendu GPU, donc
## fonctionnement identique en headless et dans la fenêtre Godot).
##
## Les PNG FFDec sont dessinés autour de leur origine Flash : `anchor` est la
## position de cette origine dans l'image source. Une pièce est transformée
## autour de son origine, comme un MovieClip Flash (scaleX/scaleY/rotation).


static func canvas(width: int, height: int) -> Image:
	var image := Image.create(width, height, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	return image


static func sample(image: Image, x: float, y: float) -> Color:
	if x < 0.0 or y < 0.0 or x >= image.get_width() or y >= image.get_height():
		return Color(0, 0, 0, 0)
	var x0 := int(floor(x))
	var y0 := int(floor(y))
	var x1 := mini(x0 + 1, image.get_width() - 1)
	var y1 := mini(y0 + 1, image.get_height() - 1)
	var fx := x - x0
	var fy := y - y0
	var c00 := image.get_pixel(x0, y0)
	var c10 := image.get_pixel(x1, y0)
	var c01 := image.get_pixel(x0, y1)
	var c11 := image.get_pixel(x1, y1)
	var top := c00.lerp(c10, fx)
	var bottom := c01.lerp(c11, fx)
	return top.lerp(bottom, fy)


static func alpha_at(image: Image, x: float, y: float) -> float:
	if x < 0.0 or y < 0.0 or x >= image.get_width() or y >= image.get_height():
		return 0.0
	return image.get_pixel(int(floor(x)), int(floor(y))).a


static func blit(destination: Image, source: Image, origin: Vector2, anchor: Vector2,
		scale: Vector2, rotation: float, alpha: float = 1.0) -> void:
	if source == null or source.is_empty():
		return
	if absf(scale.x) < 0.00001 or absf(scale.y) < 0.00001:
		return

	var cosine := cos(rotation)
	var sine := sin(rotation)
	var corners := [
		Vector2(0, 0), Vector2(source.get_width(), 0),
		Vector2(0, source.get_height()), Vector2(source.get_width(), source.get_height()),
	]
	var min_x := INF
	var min_y := INF
	var max_x := -INF
	var max_y := -INF
	for corner_value in corners:
		var corner: Vector2 = corner_value
		var local := (corner - anchor) * scale
		var point := origin + Vector2(cosine * local.x - sine * local.y,
			sine * local.x + cosine * local.y)
		min_x = minf(min_x, point.x)
		min_y = minf(min_y, point.y)
		max_x = maxf(max_x, point.x)
		max_y = maxf(max_y, point.y)

	var left := maxi(0, int(floor(min_x)) - 1)
	var top := maxi(0, int(floor(min_y)) - 1)
	var right := mini(destination.get_width(), int(ceil(max_x)) + 1)
	var bottom := mini(destination.get_height(), int(ceil(max_y)) + 1)
	if left >= right or top >= bottom:
		return

	for y in range(top, bottom):
		for x in range(left, right):
			var point := Vector2(x + 0.5, y + 0.5) - origin
			var local_x := cosine * point.x + sine * point.y
			var local_y := -sine * point.x + cosine * point.y
			var source_x := local_x / scale.x + anchor.x
			var source_y := local_y / scale.y + anchor.y
			var color := sample(source, source_x - 0.5, source_y - 0.5)
			color.a *= alpha
			if color.a <= 0.001:
				continue
			_blend_pixel(destination, x, y, color)


static func _blend_pixel(image: Image, x: int, y: int, source: Color) -> void:
	var destination := image.get_pixel(x, y)
	var out_alpha := source.a + destination.a * (1.0 - source.a)
	if out_alpha <= 0.00001:
		image.set_pixel(x, y, Color(0, 0, 0, 0))
		return
	var out_r := (source.r * source.a + destination.r * destination.a * (1.0 - source.a)) / out_alpha
	var out_g := (source.g * source.a + destination.g * destination.a * (1.0 - source.a)) / out_alpha
	var out_b := (source.b * source.a + destination.b * destination.a * (1.0 - source.a)) / out_alpha
	image.set_pixel(x, y, Color(out_r, out_g, out_b, out_alpha))


static func apply_color_matrix(image: Image, matrix: Array) -> Image:
	var output: Image = image.duplicate()
	if matrix.size() < 20:
		return output
	for y in range(output.get_height()):
		for x in range(output.get_width()):
			var color: Color = output.get_pixel(x, y)
			var r: float = color.r
			var g: float = color.g
			var b: float = color.b
			var a: float = color.a
			var out_r: float = float(matrix[0]) * r + float(matrix[1]) * g + float(matrix[2]) * b \
				+ float(matrix[3]) * a + float(matrix[4]) / 255.0
			var out_g: float = float(matrix[5]) * r + float(matrix[6]) * g + float(matrix[7]) * b \
				+ float(matrix[8]) * a + float(matrix[9]) / 255.0
			var out_b: float = float(matrix[10]) * r + float(matrix[11]) * g + float(matrix[12]) * b \
				+ float(matrix[13]) * a + float(matrix[14]) / 255.0
			var out_a: float = float(matrix[15]) * r + float(matrix[16]) * g + float(matrix[17]) * b \
				+ float(matrix[18]) * a + float(matrix[19]) / 255.0
			output.set_pixel(x, y, Color(
				clampf(out_r, 0.0, 1.0), clampf(out_g, 0.0, 1.0),
				clampf(out_b, 0.0, 1.0), clampf(out_a, 0.0, 1.0)))
	return output


static func glow_under(image: Image, glow_color: Color, blur_x: float, blur_y: float,
		strength: float, quality: int = 1, inner: bool = false,
		knockout: bool = false, alpha: float = 1.0) -> Image:
	## Approximation améliorée du GlowFilter Flash.
	##
	## Paramètres (conformes à flash.filters.GlowFilter) :
	## - glow_color: couleur de la lueur (RGB), alpha contrôlé par `alpha`
	## - blur_x, blur_y: rayon de flou horizontal/vertical (0-255)
	## - strength: force de l'empreinte (0-255), plus fort = plus de contraste
	## - quality: nombre de passes de flou (1=LOW, 2=MEDIUM, 3=HIGH)
	## - inner: lueur interne au lieu d'externe
	## - knockout: rend le remplissage de l'objet transparent
	## - alpha: transparence de la couleur de lueur (0-1)
	##
	## Implémentation : flou boîte séparable itéré (approxime un gaussien),
	## composition de la lueur SOUS (outer) ou SUR (inner) l'image.
	## Les puissances de 2 pour blur_x/y sont optimisées côté Flash ; ici on
	## utilise un rayon entier = ceil(blur).
	var width := image.get_width()
	var height := image.get_height()
	
	# Extraction du canal alpha comme masque
	var mask := PackedFloat32Array()
	mask.resize(width * height)
	for y in range(height):
		for x in range(width):
			mask[y * width + x] = image.get_pixel(x, y).a
	
	# Rayon de flou (entier, minimum 1)
	var radius_x := maxi(1, int(ceil(blur_x)))
	var radius_y := maxi(1, int(ceil(blur_y)))
	
	# Appliquer le flou `quality` fois (approximation gaussienne par flous boîte répétés)
	var blurred := mask
	for pass_idx in range(quality):
		blurred = _box_blur_separable(blurred, width, height, radius_x, radius_y)
	
	# Créer la lueur
	var glow := canvas(width, height)
	var glow_r := glow_color.r * alpha
	var glow_g := glow_color.g * alpha
	var glow_b := glow_color.b * alpha
	
	for y in range(height):
		for x in range(width):
			# Strength échelle : Flash utilise strength/255 * blurred
			var a := clampf(blurred[y * width + x] * (strength / 255.0), 0.0, 1.0)
			if a > 0.001:
				glow.set_pixel(x, y, Color(glow_r, glow_g, glow_b, a))
	
	# Composition selon inner/knockout
	var output := canvas(width, height)
	if inner:
		# Lueur interne : lueur DANS les zones opaques de l'image
		for y in range(height):
			for x in range(width):
				var src := image.get_pixel(x, y)
				var glw := glow.get_pixel(x, y)
				if src.a > 0.0 and glw.a > 0.0:
					# Mélanger la lueur avec la couleur source (additif pour inner glow typique)
					var a := clampf(src.a + glw.a, 0.0, 1.0)
					var r := clampf(src.r + glw.r * glw.a, 0.0, 1.0)
					var g := clampf(src.g + glw.g * glw.a, 0.0, 1.0)
					var b := clampf(src.b + glw.b * glw.a, 0.0, 1.0)
					output.set_pixel(x, y, Color(r, g, b, a))
				elif src.a > 0.0:
					output.set_pixel(x, y, src)
				# zones transparentes restent transparentes
	else:
		# Lueur externe (défaut) : lueur SOUS l'image
		if knockout:
			# Knockout : l'image devient transparente, seule la lueur reste
			blit(output, glow, Vector2.ZERO, Vector2.ZERO, Vector2.ONE, 0.0, 1.0)
		else:
			# Normal : lueur derrière, image par-dessus
			blit(output, glow, Vector2.ZERO, Vector2.ZERO, Vector2.ONE, 0.0, 1.0)
			blit(output, image, Vector2.ZERO, Vector2.ZERO, Vector2.ONE, 0.0, 1.0)
	
	return output


static func _box_blur_separable(mask: PackedFloat32Array, width: int, height: int,
		radius_x: int, radius_y: int) -> PackedFloat32Array:
	## Flou boîte séparable (horizontal puis vertical).
	## Plus efficace et stable que la version inline précédente.
	var horizontal := PackedFloat32Array()
	horizontal.resize(width * height)
	
	# Passe horizontale
	for y in range(height):
		var row_start := y * width
		for x in range(width):
			var total := 0.0
			var count := 0
			var x_min := maxi(0, x - radius_x)
			var x_max := mini(width - 1, x + radius_x)
			for sx in range(x_min, x_max + 1):
				total += mask[row_start + sx]
				count += 1
			horizontal[row_start + x] = total / float(count)
	
	# Passe verticale
	var blurred := PackedFloat32Array()
	blurred.resize(width * height)
	for y in range(height):
		for x in range(width):
			var total := 0.0
			var count := 0
			var y_min := maxi(0, y - radius_y)
			var y_max := mini(height - 1, y + radius_y)
			for sy in range(y_min, y_max + 1):
				total += horizontal[sy * width + x]
				count += 1
			blurred[y * width + x] = total / float(count)
	
	return blurred


static func filter(image: Image, matrix: Array, border_kind: int,
		glow_scale: float = 1.0) -> Image:
	## `glow_scale` garde la même épaisseur de contour logique quand l'image
	## est composée en HD (8x) : le flou reste de 2 px à l'écran.
	var scale := maxf(0.01, glow_scale)
	var work := image.duplicate()
	if border_kind == 1:
		# Rocket shadow: outer glow, rouge, flou ~2px, force forte
		# strength 255 ≈ ancien 11.0 (ancien: a = blur * 11, nouveau: a = blur * (strength/255))
		work = glow_under(work, Color(100/255.0, 0.0, 0.0), 1.99 * scale, 1.99 * scale,
			255.0, 1, false, false, 1.0)
	elif border_kind == 2:
		# Rocket normal border: outer glow, rouge, flou ~1px, force forte
		work = glow_under(work, Color(100/255.0, 0.0, 0.0), 1.0 * scale, 1.1 * scale,
			255.0, 1, false, false, 1.0)
	return apply_color_matrix(work, matrix)


static func opaque_stats(image: Image) -> Dictionary:
	## Silhouette et couverture en un seul balayage des octets RGBA : assez
	## rapide pour les canevas HD 512 x 512. Alpha > 0 correspond au seuil
	## 0,001 de l'ancien `alpha_bbox` en 8 bits.
	if image == null or image.is_empty():
		return {"bounds": Rect2i(), "coverage": 0.0}
	var rgba: Image = image
	if rgba.is_compressed() or rgba.get_format() != Image.FORMAT_RGBA8:
		rgba = image.duplicate() as Image
		if rgba.is_compressed():
			rgba.decompress()
		if rgba.get_format() != Image.FORMAT_RGBA8:
			rgba.convert(Image.FORMAT_RGBA8)
	var width := rgba.get_width()
	var height := rgba.get_height()
	if width <= 0 or height <= 0:
		return {"bounds": Rect2i(), "coverage": 0.0}
	var data := rgba.get_data()
	var min_x := width
	var min_y := height
	var max_x := -1
	var max_y := -1
	var visible := 0
	for y in height:
		var row := y * width
		for x in width:
			if data[(row + x) * 4 + 3] > 0:
				visible += 1
				min_x = mini(min_x, x)
				min_y = mini(min_y, y)
				max_x = maxi(max_x, x)
				max_y = maxi(max_y, y)
	if max_x < 0:
		return {"bounds": Rect2i(), "coverage": 0.0}
	return {
		"bounds": Rect2i(min_x, min_y, max_x - min_x + 1, max_y - min_y + 1),
		"coverage": float(visible) / float(width * height),
	}


static func alpha_bbox(image: Image) -> Rect2i:
	return opaque_stats(image)["bounds"] as Rect2i


static func coverage(image: Image) -> float:
	return float(opaque_stats(image)["coverage"])


static func unique_colors(image: Image) -> int:
	var seen := {}
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			var color := image.get_pixel(x, y)
			if color.a > 0.001:
				seen[color.to_rgba32()] = true
	return seen.size()


static func mean_alpha(image: Image) -> float:
	var total := 0.0
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			total += image.get_pixel(x, y).a
	return total / float(image.get_width() * image.get_height())
