## Dessin de l'écran `winroom` (aucun état, aucune entrée).
##
## Les trois textes sont décrits en données dans `winroom_geometry.gd` : la mise
## en page se lit d'un coup sans parcourir du code de dessin, et ajouter une
## ligne ne demande aucune modification ici.
##
## Pas de `class_name` (cache de l'éditeur absent d'un export).

const GEOMETRY := preload("res://scripts/menu/winroom_geometry.gd")


static func draw(overlay: Control, hover_close: bool,
		close_rect: Rect2 = Rect2(), text_x: float = 0.0) -> void:
	var font := HangarAssets.font()
	for entry in GEOMETRY.TEXTS:
		overlay.draw_string(font, Vector2(text_x, float(entry["y"])),
			DataStore.get_text(str(entry["key"]), "default"),
			HORIZONTAL_ALIGNMENT_CENTER, GEOMETRY.TEXT_WIDTH,
			int(entry["size"]), entry["color"] as Color)
	if hover_close:
		var rect := close_rect if close_rect.size.x > 0.0 else GEOMETRY.close_rect()
		overlay.draw_circle(rect.get_center(),
			GEOMETRY.CLOSE_HALO_RADIUS, GEOMETRY.CLOSE_HALO_COLOR)