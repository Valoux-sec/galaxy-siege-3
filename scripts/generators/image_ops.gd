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
		strength: float) -> Image:
	## Approximation CPU du GlowFilter Flash (quality 1) : alpha dilatée/floutée
	## par une boîte séparable, puis composée SOUS l'image. Le flou exact de
	## Flash n'est pas documenté ; ce point est signalé dans docs/STEP2.md.
	var width := image.get_width()
	var height := image.get_height()
	var mask := PackedFloat32Array()
	mask.resize(width * height)
	for y in range(height):
		for x in range(width):
			mask[y * width + x] = image.get_pixel(x, y).a

	var radius_x := maxi(1, int(ceil(blur_x)))
	var radius_y := maxi(1, int(ceil(blur_y)))
	var horizontal := PackedFloat32Array()
	horizontal.resize(width * height)
	for y in range(height):
		for x in range(width):
			var total := 0.0
			var count := 0
			for dx in range(-radius_x, radius_x + 1):
				var sx := x + dx
				if sx >= 0 and sx < width:
					total += mask[y * width + sx]
					count += 1
			horizontal[y * width + x] = total / float(maxi(1, count))

	var blurred := PackedFloat32Array()
	blurred.resize(width * height)
	for y in range(height):
		for x in range(width):
			var total := 0.0
			var count := 0
			for dy in range(-radius_y, radius_y + 1):
				var sy := y + dy
				if sy >= 0 and sy < height:
					total += horizontal[sy * width + x]
					count += 1
			blurred[y * width + x] = total / float(maxi(1, count))

	var glow := canvas(width, height)
	for y in range(height):
		for x in range(width):
			var a := clampf(blurred[y * width + x] * strength, 0.0, 1.0)
			if a > 0.001:
				glow.set_pixel(x, y, Color(glow_color.r, glow_color.g, glow_color.b, a))

	# La lueur est derrière l'image ; l'image est ensuite composée par-dessus.
	var output := glow.duplicate()
	blit(output, image, Vector2.ZERO, Vector2.ZERO, Vector2.ONE, 0.0, 1.0)
	return output


static func filter(image: Image, matrix: Array, border_kind: int) -> Image:
	var work := image.duplicate()
	if border_kind == 1:
		work = glow_under(work, Color8(100, 0, 0), 1.99, 1.99, 11.0)
	elif border_kind == 2:
		work = glow_under(work, Color8(100, 0, 0), 1.0, 1.1, 11.0)
	return apply_color_matrix(work, matrix)


static func alpha_bbox(image: Image) -> Rect2i:
	var min_x := image.get_width()
	var min_y := image.get_height()
	var max_x := -1
	var max_y := -1
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			if image.get_pixel(x, y).a > 0.001:
				min_x = mini(min_x, x)
				min_y = mini(min_y, y)
				max_x = maxi(max_x, x)
				max_y = maxi(max_y, y)
	if max_x < 0:
		return Rect2i(0, 0, 0, 0)
	return Rect2i(min_x, min_y, max_x - min_x + 1, max_y - min_y + 1)


static func coverage(image: Image) -> float:
	var visible := 0
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			if image.get_pixel(x, y).a > 0.001:
				visible += 1
	return float(visible) / float(image.get_width() * image.get_height())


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
