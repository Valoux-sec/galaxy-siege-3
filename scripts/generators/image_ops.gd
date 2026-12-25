class_name GenImageOps
extends RefCounted
## Opérations bitmap CPU pour les générateurs (pas de rendu GPU, donc
## fonctionnement identique en headless et dans la fenêtre Godot).
##
## Les PNG FFDec sont dessinés autour de leur origine Flash : `anchor` est la
## position de cette origine dans l'image source. Une pièce est transformée
## autour de son origine, comme un MovieClip Flash (scaleX/scaleY/rotation).
##
## Les traitements chauds (blit, lueur, matrice de couleur) travaillent
## directement sur les octets RGBA8 : même résultat que get_pixel/set_pixel,
## sans allouer un Color par pixel, ce qui compte sur les canevas HD 512×512.

const BYTE_EPSILON := 0.00001
const INV_255 := 1.0 / 255.0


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


static func _rgba8_image(image: Image) -> Image:
	if not image.is_compressed() and image.get_format() == Image.FORMAT_RGBA8:
		return image
	var copy := image.duplicate() as Image
	if copy.is_compressed():
		copy.decompress()
	if copy.get_format() != Image.FORMAT_RGBA8:
		copy.convert(Image.FORMAT_RGBA8)
	return copy


static func _byte(value: float) -> int:
	if value <= 0.0:
		return 0
	if value >= 255.0:
		return 255
	return int(value + BYTE_EPSILON)


static func _blit_bounds(destination: Image, origin: Vector2, anchor: Vector2,
		scale: Vector2, cosine: float, sine: float, source_rect: Rect2) -> Rect2i:
	## Rectangle de destination couvert par la source transformée, borné au
	## canevas et élargi d'un pixel pour l'interpolation.
	var src_end := source_rect.end
	var min_x := INF
	var min_y := INF
	var max_x := -INF
	var max_y := -INF
	for corner_value in [source_rect.position,
			Vector2(src_end.x, source_rect.position.y),
			Vector2(source_rect.position.x, src_end.y), src_end]:
		var local := ((corner_value as Vector2) - anchor) * scale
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
	return Rect2i(left, top, right - left, bottom - top)


static func blit(destination: Image, source: Image, origin: Vector2, anchor: Vector2,
		scale: Vector2, rotation: float, alpha: float = 1.0) -> void:
	if source == null or source.is_empty():
		return
	if absf(scale.x) < 0.00001 or absf(scale.y) < 0.00001:
		return
	if destination.is_compressed() or destination.get_format() != Image.FORMAT_RGBA8 \
			or destination.has_mipmaps():
		_blit_reference(destination, source, origin, anchor, scale, rotation, alpha)
		return

	var source_rgba := _rgba8_image(source)
	var sw := source_rgba.get_width()
	var sh := source_rgba.get_height()
	if sw <= 0 or sh <= 0:
		return
	# Les pièces HD (épines, yeux, mâchoires) ont de grandes marges
	# transparentes : borner le balayage à leur emprise opaque élargie de 2 px
	# pour l'interpolation bilinéaire évite la majorité des pixels inutiles.
	# Tout pixel hors de cette emprise a un alpha nul dans l'original.
	var used := source_rgba.get_used_rect()
	if used.size.x <= 0 or used.size.y <= 0:
		return
	var src_x0 := float(maxi(0, used.position.x - 2))
	var src_y0 := float(maxi(0, used.position.y - 2))
	var src_x1 := float(mini(sw, used.position.x + used.size.x + 2))
	var src_y1 := float(mini(sh, used.position.y + used.size.y + 2))
	var cosine := cos(rotation)
	var sine := sin(rotation)
	var bounds := _blit_bounds(destination, origin, anchor, scale, cosine, sine,
		Rect2(src_x0, src_y0, src_x1 - src_x0, src_y1 - src_y0))
	if bounds.size.x <= 0 or bounds.size.y <= 0:
		return
	var left := bounds.position.x
	var top := bounds.position.y
	var right := bounds.end.x
	var bottom := bounds.end.y
	var src := source_rgba.get_data()
	var dst := destination.get_data()
	var dest_w := destination.get_width()
	var inv_sx := 1.0 / scale.x
	var inv_sy := 1.0 / scale.y
	var anchor_x := anchor.x - 0.5
	var anchor_y := anchor.y - 0.5
	var origin_x := origin.x
	var origin_y := origin.y
	var unrotated := absf(sine) < 0.000000001 and cosine > 0.0
	var last_x := sw - 1
	var last_y := sh - 1
	var scaled_alpha := absf(alpha - 1.0) > 0.000000001
	# Coordonnées source incrémentales : un pas en x ajoute toujours le même
	# delta, ce qui évite cos/sin et les multiplications par pixel.
	var cos_inv_x := cosine * inv_sx
	var sin_inv_x := sine * inv_sx
	var neg_sin_inv_y := -sine * inv_sy
	var cos_inv_y := cosine * inv_sy
	var step_sx := inv_sx if unrotated else cos_inv_x
	var step_sy := 0.0 if unrotated else neg_sin_inv_y
	var point_x0 := float(left) + 0.5 - origin_x

	for y in range(top, bottom):
		var point_y := float(y) + 0.5 - origin_y
		var row_offset := y * dest_w
		var sx := point_x0 * inv_sx + anchor_x if unrotated \
			else (cos_inv_x * point_x0 + sin_inv_x * point_y + anchor_x)
		var sy := point_y * inv_sy + anchor_y if unrotated \
			else (neg_sin_inv_y * point_x0 + cos_inv_y * point_y + anchor_y)
		for x in range(left, right):
			var px_sx := sx
			var px_sy := sy
			sx += step_sx
			sy += step_sy
			if px_sx < 0.0 or px_sy < 0.0 or px_sx >= sw or px_sy >= sh:
				continue
			var x0 := int(px_sx)
			var y0 := int(px_sy)
			var x1 := x0 + 1 if x0 < last_x else last_x
			var y1 := y0 + 1 if y0 < last_y else last_y
			var i00 := (y0 * sw + x0) * 4
			var i10 := (y0 * sw + x1) * 4
			var i01 := (y1 * sw + x0) * 4
			var i11 := (y1 * sw + x1) * 4
			var a00 := src[i00 + 3]
			var a10 := src[i10 + 3]
			var a01 := src[i01 + 3]
			var a11 := src[i11 + 3]
			if (a00 | a10 | a01 | a11) == 0:
				continue
			var fx := px_sx - float(x0)
			var fy := px_sy - float(y0)
			var sr: float
			var sg: float
			var sb: float
			var sa: float
			if fx == 0.0 and fy == 0.0:
				sr = float(src[i00])
				sg = float(src[i00 + 1])
				sb = float(src[i00 + 2])
				sa = float(a00)
			else:
				var w00 := (1.0 - fx) * (1.0 - fy)
				var w10 := fx * (1.0 - fy)
				var w01 := (1.0 - fx) * fy
				var w11 := fx * fy
				sr = float(src[i00]) * w00 + float(src[i10]) * w10 \
					+ float(src[i01]) * w01 + float(src[i11]) * w11
				sg = float(src[i00 + 1]) * w00 + float(src[i10 + 1]) * w10 \
					+ float(src[i01 + 1]) * w01 + float(src[i11 + 1]) * w11
				sb = float(src[i00 + 2]) * w00 + float(src[i10 + 2]) * w10 \
					+ float(src[i01 + 2]) * w01 + float(src[i11 + 2]) * w11
				sa = float(a00) * w00 + float(a10) * w10 \
					+ float(a01) * w01 + float(a11) * w11
			sa *= INV_255
			if scaled_alpha:
				sa *= alpha
			if sa <= 0.001:
				continue
			sr *= INV_255
			sg *= INV_255
			sb *= INV_255
			var di := (row_offset + x) * 4
			var da := float(dst[di + 3]) * INV_255
			if da == 0.0:
				# Source sur fond transparent : la couleur reste celle de la source.
				dst[di] = _byte(sr * 255.0)
				dst[di + 1] = _byte(sg * 255.0)
				dst[di + 2] = _byte(sb * 255.0)
				dst[di + 3] = _byte(sa * 255.0)
				continue
			var inv_sa := 1.0 - sa
			var out_a := sa + da * inv_sa
			if out_a <= 0.00001:
				dst[di] = 0
				dst[di + 1] = 0
				dst[di + 2] = 0
				dst[di + 3] = 0
				continue
			var inv_out_a := 1.0 / out_a
			var dr := float(dst[di]) * INV_255
			var dg := float(dst[di + 1]) * INV_255
			var db := float(dst[di + 2]) * INV_255
			var da_weight := da * inv_sa
			dst[di] = _byte((sr * sa + dr * da_weight) * inv_out_a * 255.0)
			dst[di + 1] = _byte((sg * sa + dg * da_weight) * inv_out_a * 255.0)
			dst[di + 2] = _byte((sb * sa + db * da_weight) * inv_out_a * 255.0)
			dst[di + 3] = _byte(out_a * 255.0)
	destination.set_data(dest_w, destination.get_height(), false,
		Image.FORMAT_RGBA8, dst)


static func _blit_reference(destination: Image, source: Image, origin: Vector2,
		anchor: Vector2, scale: Vector2, rotation: float, alpha: float) -> void:
	## Chemin générique pour les images non RGBA8 ou déjà munies de mipmaps.
	var cosine := cos(rotation)
	var sine := sin(rotation)
	var bounds := _blit_bounds(destination, origin, anchor, scale, cosine, sine,
		Rect2(0, 0, source.get_width(), source.get_height()))
	if bounds.size.x <= 0 or bounds.size.y <= 0:
		return
	for y in range(bounds.position.y, bounds.end.y):
		for x in range(bounds.position.x, bounds.end.x):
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
	## Retourne une copie transformée ; l'image source n'est jamais modifiée.
	if matrix.size() < 20:
		return image.duplicate()
	if image.is_compressed() or image.get_format() != Image.FORMAT_RGBA8:
		return _apply_color_matrix_reference(image, matrix)
	var width := image.get_width()
	var height := image.get_height()
	var data := image.get_data()
	var output := PackedByteArray()
	output.resize(data.size())
	var m0 := float(matrix[0])
	var m1 := float(matrix[1])
	var m2 := float(matrix[2])
	var m3 := float(matrix[3])
	var m4 := float(matrix[4])
	var m5 := float(matrix[5])
	var m6 := float(matrix[6])
	var m7 := float(matrix[7])
	var m8 := float(matrix[8])
	var m9 := float(matrix[9])
	var m10 := float(matrix[10])
	var m11 := float(matrix[11])
	var m12 := float(matrix[12])
	var m13 := float(matrix[13])
	var m14 := float(matrix[14])
	var m15 := float(matrix[15])
	var m16 := float(matrix[16])
	var m17 := float(matrix[17])
	var m18 := float(matrix[18])
	var m19 := float(matrix[19])
	var alpha_identity := m15 == 0.0 and m16 == 0.0 and m17 == 0.0 \
		and m18 == 1.0 and m19 == 0.0
	var zero_r := _byte(m4)
	var zero_g := _byte(m9)
	var zero_b := _byte(m14)
	var zero_ink := (zero_r | zero_g | zero_b) != 0
	var used := image.get_used_rect()
	var row_start := 0
	var row_end := height
	var col_start := 0
	var col_end := width
	if alpha_identity and not zero_ink:
		if used.size.x <= 0 or used.size.y <= 0:
			return Image.create_from_data(width, height, false, Image.FORMAT_RGBA8, output)
		row_start = used.position.y
		row_end = used.position.y + used.size.y
		col_start = used.position.x
		col_end = used.position.x + used.size.x
	for y in range(row_start, row_end):
		var i := (y * width + col_start) * 4
		var row_end_index := (y * width + col_end) * 4
		while i < row_end_index:
			var rb := data[i]
			var gb := data[i + 1]
			var bb := data[i + 2]
			var ab := data[i + 3]
			if (rb | gb | bb | ab) == 0:
				if zero_ink:
					output[i] = zero_r
					output[i + 1] = zero_g
					output[i + 2] = zero_b
				i += 4
				continue
			var r := float(rb)
			var g := float(gb)
			var b := float(bb)
			var a := float(ab)
			var out_r := m0 * r + m1 * g + m2 * b + m3 * a + m4
			var out_g := m5 * r + m6 * g + m7 * b + m8 * a + m9
			var out_b := m10 * r + m11 * g + m12 * b + m13 * a + m14
			output[i] = _byte(out_r)
			output[i + 1] = _byte(out_g)
			output[i + 2] = _byte(out_b)
			if alpha_identity:
				output[i + 3] = ab
			else:
				var out_a := m15 * r + m16 * g + m17 * b + m18 * a + m19
				output[i + 3] = _byte(out_a)
			i += 4
	var result := image.duplicate() as Image
	result.set_data(width, height, false, Image.FORMAT_RGBA8, output)
	return result


static func _apply_color_matrix_reference(image: Image, matrix: Array) -> Image:
	var output: Image = image.duplicate()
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
	# Le chemin rapide ne fait qu'une passe : au-delà, le halo s'étend sur
	# plusieurs rayons et le recadrage à ±rayon le tronquerait.
	if not inner and not knockout and quality <= 1 and not image.is_compressed() \
			and image.get_format() == Image.FORMAT_RGBA8:
		return _glow_under_outer_fast(image, glow_color, blur_x, blur_y,
			strength, quality, alpha)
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
	for _pass_idx in range(quality):
		blurred = _box_blur_cropped(blurred, width, height, 0, 0, width, height,
			radius_x, radius_y)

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
		# Lueur externe (défaut) : lueur SOUS l'image ; en knockout, seule la
		# lueur reste.
		blit(output, glow, Vector2.ZERO, Vector2.ZERO, Vector2.ONE, 0.0, 1.0)
		if not knockout:
			blit(output, image, Vector2.ZERO, Vector2.ZERO, Vector2.ONE, 0.0, 1.0)
	return output


static func _glow_under_outer_fast(image: Image, glow_color: Color,
		blur_x: float, blur_y: float, strength: float, quality: int,
		alpha: float) -> Image:
	var width := image.get_width()
	var height := image.get_height()
	if width <= 0 or height <= 0:
		return canvas(maxi(1, width), maxi(1, height))
	var used := image.get_used_rect()
	var output := PackedByteArray()
	output.resize(width * height * 4)
	if used.size.x <= 0 or used.size.y <= 0:
		return Image.create_from_data(width, height, false, Image.FORMAT_RGBA8, output)
	var radius_x := maxi(1, int(ceil(blur_x)))
	var radius_y := maxi(1, int(ceil(blur_y)))
	# Seule l'emprise opaque élargie du rayon de flou peut produire une lueur :
	# le reste du canevas reste transparent. Les diviseurs du flou gardent les
	# bornes du canevas complet pour reproduire exactement les bords clippés.
	var crop_x0 := maxi(0, used.position.x - radius_x)
	var crop_y0 := maxi(0, used.position.y - radius_y)
	var crop_x1 := mini(width, used.position.x + used.size.x + radius_x)
	var crop_y1 := mini(height, used.position.y + used.size.y + radius_y)
	var crop_w := crop_x1 - crop_x0
	var crop_h := crop_y1 - crop_y0
	if crop_w <= 0 or crop_h <= 0:
		return Image.create_from_data(width, height, false, Image.FORMAT_RGBA8, output)
	var data := image.get_data()
	var mask := PackedFloat32Array()
	mask.resize(crop_w * crop_h)
	for cy in range(crop_h):
		var sy := crop_y0 + cy
		var mask_row := cy * crop_w
		var data_row := sy * width * 4
		for cx in range(crop_w):
			mask[mask_row + cx] = float(data[data_row + (crop_x0 + cx) * 4 + 3]) * INV_255
	var blurred := mask
	for _pass_idx in range(quality):
		blurred = _box_blur_cropped(blurred, crop_w, crop_h, crop_x0, crop_y0,
			width, height, radius_x, radius_y)
	# La lueur est stockée en RGBA8 puis composée sous l'image : ces octets
	# constants reproduisent exactement le set_pixel(Color(glow_r, ...)).
	var glow_r_byte := _byte(clampf(glow_color.r * alpha, 0.0, 1.0) * 255.0)
	var glow_g_byte := _byte(clampf(glow_color.g * alpha, 0.0, 1.0) * 255.0)
	var glow_b_byte := _byte(clampf(glow_color.b * alpha, 0.0, 1.0) * 255.0)
	var strength_scale := strength / 255.0
	for cy in range(crop_h):
		var gy := crop_y0 + cy
		var blur_row := cy * crop_w
		var di_row := (gy * width + crop_x0) * 4
		for cx in range(crop_w):
			var di := di_row + cx * 4
			var ia := data[di + 3]
			if ia == 255:
				output[di] = data[di]
				output[di + 1] = data[di + 1]
				output[di + 2] = data[di + 2]
				output[di + 3] = 255
				continue
			var a := blurred[blur_row + cx] * strength_scale
			if a > 1.0:
				a = 1.0
			var glow_a_byte := 0
			if a > 0.001:
				glow_a_byte = _byte(a * 255.0)
			if ia == 0:
				if glow_a_byte > 0:
					output[di] = glow_r_byte
					output[di + 1] = glow_g_byte
					output[di + 2] = glow_b_byte
					output[di + 3] = glow_a_byte
				continue
			if glow_a_byte == 0:
				output[di] = data[di]
				output[di + 1] = data[di + 1]
				output[di + 2] = data[di + 2]
				output[di + 3] = ia
				continue
			var sa := float(ia) * INV_255
			var da := float(glow_a_byte) * INV_255
			var inv_sa := 1.0 - sa
			var out_a := sa + da * inv_sa
			var inv_out_a := 1.0 / out_a
			var da_weight := da * inv_sa
			output[di] = _byte((float(data[di]) * sa + float(glow_r_byte) * da_weight) \
				* inv_out_a)
			output[di + 1] = _byte((float(data[di + 1]) * sa + float(glow_g_byte) * da_weight) \
				* inv_out_a)
			output[di + 2] = _byte((float(data[di + 2]) * sa + float(glow_b_byte) * da_weight) \
				* inv_out_a)
			output[di + 3] = _byte(out_a * 255.0)
	return Image.create_from_data(width, height, false, Image.FORMAT_RGBA8, output)


static func _box_blur_cropped(mask: PackedFloat32Array, crop_w: int, crop_h: int,
		origin_x: int, origin_y: int, full_w: int, full_h: int,
		radius_x: int, radius_y: int) -> PackedFloat32Array:
	## Flou boîte en fenêtre glissante sur une sous-image, avec les diviseurs
	## clippés du canevas complet : identique au flou plein canevas, sans
	## balayer les marges vides. Pour le canevas entier : origine 0 et
	## full = crop.
	var count := crop_w * crop_h
	var horizontal := PackedFloat32Array()
	horizontal.resize(count)
	if crop_w > 0 and crop_h > 0:
		var first_hi_x := mini(crop_w - 1, radius_x)
		for y in range(crop_h):
			var row_start := y * crop_w
			var total := 0.0
			for sx in range(0, first_hi_x + 1):
				total += mask[row_start + sx]
			for x in range(crop_w):
				var raw_lo := x - radius_x
				var hi := mini(crop_w - 1, x + radius_x)
				var gx := origin_x + x
				var g_lo := maxi(0, gx - radius_x)
				var g_hi := mini(full_w - 1, gx + radius_x)
				horizontal[row_start + x] = total / float(g_hi - g_lo + 1)
				if raw_lo >= 0:
					total -= mask[row_start + raw_lo]
				var next_hi := hi + 1
				if next_hi < crop_w:
					total += mask[row_start + next_hi]
	var blurred := PackedFloat32Array()
	blurred.resize(count)
	if crop_w > 0 and crop_h > 0:
		var first_hi_y := mini(crop_h - 1, radius_y)
		var column_sums := PackedFloat32Array()
		column_sums.resize(crop_w)
		for sy in range(0, first_hi_y + 1):
			var row_offset := sy * crop_w
			for x in range(crop_w):
				column_sums[x] += horizontal[row_offset + x]
		for y in range(crop_h):
			var raw_lo := y - radius_y
			var hi := mini(crop_h - 1, y + radius_y)
			var gy := origin_y + y
			var g_lo := maxi(0, gy - radius_y)
			var g_hi := mini(full_h - 1, gy + radius_y)
			var divisor := float(g_hi - g_lo + 1)
			var out_row := y * crop_w
			for x in range(crop_w):
				blurred[out_row + x] = column_sums[x] / divisor
			if raw_lo >= 0:
				var remove_row := raw_lo * crop_w
				for x in range(crop_w):
					column_sums[x] -= horizontal[remove_row + x]
			var next_hi := hi + 1
			if next_hi < crop_h:
				var add_row := next_hi * crop_w
				for x in range(crop_w):
					column_sums[x] += horizontal[add_row + x]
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
	var rgba: Image = _rgba8_image(image)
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
