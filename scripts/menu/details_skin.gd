## Dessin de l'écran `details` (aucun état, aucune entrée).
##
## Pas de `class_name` (cache de l'éditeur absent d'un export).

const GEOMETRY := preload("res://scripts/menu/details_geometry.gd")


static func draw(overlay: Control, hover_key: String) -> void:
	var font := HangarAssets.font()
	draw_button(overlay, font, GEOMETRY.back_rect(), "back", GEOMETRY.back_label(), hover_key)


static func draw_button(overlay: Control, font: Font, rect: Rect2, key: String,
		label: String, hover_key: String) -> void:
	var hovered := hover_key == key
	var icon_rect := GEOMETRY.icon_rect()
	if hovered:
		overlay.draw_circle(icon_rect.get_center(), icon_rect.size.y * GEOMETRY.HALO_SCALE,
			GEOMETRY.HALO_COLOR)
	# La scène d'origine portait la flèche en bas à droite : elle est dessinée
	# ici, en HD, sur la même zone cliquable.
	var texture := HangarAssets.texture(GEOMETRY.BACK_TEXTURE, 0)
	if texture != null:
		var natural := HangarAssets.display_size(texture)
		var fit := minf(icon_rect.size.x / maxf(natural.x, 1.0),
			icon_rect.size.y / maxf(natural.y, 1.0))
		var icon_scale := fit * (GEOMETRY.ICON_HOVER_SCALE if hovered else 1.0)
		overlay.draw_set_transform(icon_rect.get_center(), 0.0, Vector2.ONE * icon_scale)
		overlay.draw_texture_rect(texture, Rect2(-natural / 2.0, natural), false,
			Color(1, 1, 1, GEOMETRY.ICON_ALPHA_HOVER if hovered else GEOMETRY.ICON_ALPHA_IDLE))
		overlay.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	overlay.draw_string(font,
		Vector2(rect.position.x + GEOMETRY.LABEL_MARGIN_X, rect.position.y + GEOMETRY.LABEL_MARGIN_Y),
		label, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x + GEOMETRY.LABEL_WIDTH_PAD,
		GEOMETRY.LABEL_SIZE,
		GEOMETRY.LABEL_COLOR_HOVERED if hovered else GEOMETRY.LABEL_COLOR_IDLE)