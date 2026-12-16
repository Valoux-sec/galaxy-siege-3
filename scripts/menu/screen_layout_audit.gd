extends RefCounted
## Cadre de dessin pour l'audit de mise en page des écrans localisés.
##
## Les écrans dessinent normalement sur un `CanvasItem`. En mode audit, ils
## reçoivent cet objet à la place : il accepte les mêmes primitives de dessin
## (sans rien peindre) et enregistre chaque texte avec sa police, sa taille et
## sa largeur maximale. `finalize()` refuse ensuite :
##   - une largeur non bornée (`width <= 0`) ;
##   - un texte plus large que la colonne demandée ;
##   - un texte hors de son cadre (`clip_rect`) quand `check_bounds` est vrai ;
##   - une chaîne multiligne tronquée par `max_lines` ou dont une ligne dépasse ;
##   - deux textes visibles dont les rectangles se chevauchent.
##
## Le contrôle est volontairement strict : aucune tolérance de largeur, aucune
## exception par clé et aucune locale ignorée. Les coordonnées restent dans le
## repère 820 x 480 (les calques défilants fournissent leur propre rectangle de
## découpe).

const STAGE_SIZE := Vector2(820.0, 480.0)
const EPSILON := 0.01

## Nom du contrôle affiché dans les diagnostics.
var label := ""
## Rectangle visible (écran ou fenêtre de défilement d'un calque).
var clip_rect := Rect2(Vector2.ZERO, STAGE_SIZE)
## Faux pour un calque volontairement découpé (liste défilante) : un texte
## partiellement coupé par le défilement n'est pas un débordement. Sa largeur
## reste contrôlée et ses collisions sont évaluées sur la partie visible.
var check_bounds := true

var errors: Array = []
var records: Array = []
var texts: Array = []
var _finalized := false


func _init(audit_label: String = "") -> void:
	label = audit_label


func _norm_alignment(alignment: int) -> int:
	if alignment == HORIZONTAL_ALIGNMENT_CENTER:
		return HORIZONTAL_ALIGNMENT_CENTER
	if alignment == HORIZONTAL_ALIGNMENT_RIGHT:
		return HORIZONTAL_ALIGNMENT_RIGHT
	return HORIZONTAL_ALIGNMENT_LEFT


func _align_x(start_x: float, width: float, measured: float, alignment: int) -> float:
	if width <= 0.0:
		return start_x
	if alignment == HORIZONTAL_ALIGNMENT_CENTER:
		return start_x + (width - measured) * 0.5
	if alignment == HORIZONTAL_ALIGNMENT_RIGHT:
		return start_x + width - measured
	return start_x


func _error(message: String) -> void:
	errors.append("%s%s" % [("%s : " % label) if not label.is_empty() else "", message])


func _bounds_ok(rect: Rect2) -> bool:
	if not check_bounds:
		return true
	return rect.position.x >= clip_rect.position.x - EPSILON \
		and rect.position.y >= clip_rect.position.y - EPSILON \
		and rect.end.x <= clip_rect.end.x + EPSILON \
		and rect.end.y <= clip_rect.end.y + EPSILON


func _add_rect(rect: Rect2, value: String) -> void:
	if not _bounds_ok(rect):
		_error("texte hors cadre (%.2f, %.2f, %.2f, %.2f) : « %s »" % [
			rect.position.x, rect.position.y, rect.size.x, rect.size.y, value])
	var visible := rect.intersection(clip_rect)
	if visible.size.x <= EPSILON or visible.size.y <= EPSILON:
		return
	records.append({"text": value, "rect": visible, "raw": rect})


func _check_width(measured: float, width: float, value: String,
		line_index: int = -1) -> void:
	if width <= 0.0:
		_error("largeur non bornée : « %s »" % value)
		return
	if measured > width + EPSILON:
		var prefix := "ligne %d : " % (line_index + 1) if line_index >= 0 else ""
		_error("débordement de %.2f px (%s%.2f > %.2f) : « %s »" % [
			measured - width, prefix, measured, width, value])


func _note_text(font: Font, value: String, font_size: int) -> void:
	if value.is_empty():
		return
	texts.append(value)
	if font == null:
		_error("police absente pour « %s »" % value)


func draw_string(font: Font, pos: Vector2, text: String,
		alignment: int = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0,
		font_size: int = 16, _modulate: Color = Color.WHITE,
		_justification_flags: int = 3, _direction: int = 0,
		_orientation: int = 0) -> void:
	var value := str(text)
	if value.is_empty() or font == null:
		return
	_note_text(font, value, font_size)
	var align := _norm_alignment(alignment)
	var measured := font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT,
		-1.0, font_size).x
	_check_width(measured, width, value)
	var x := _align_x(pos.x, width, measured, align)
	var ascent := font.get_ascent(font_size)
	var descent := font.get_descent(font_size)
	_add_rect(Rect2(x, pos.y - ascent, measured, ascent + descent), value)


func draw_multiline_string(font: Font, pos: Vector2, text: String,
		alignment: int = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0,
		font_size: int = 16, max_lines: int = -1,
		_modulate: Color = Color.WHITE, _brk_flags: int = 3,
		_justification_flags: int = 3, _direction: int = 0,
		_orientation: int = 0) -> void:
	var value := str(text)
	if value.is_empty() or font == null:
		return
	_note_text(font, value, font_size)
	if width <= 0.0:
		_error("largeur non bornée : « %s »" % value)
		return
	var align := _norm_alignment(alignment)
	var paragraph := TextParagraph.new()
	paragraph.add_string(value, font, font_size)
	paragraph.width = width
	paragraph.alignment = align
	var line_count := paragraph.get_line_count()
	if max_lines > 0 and line_count > max_lines:
		_error("troncature : %d lignes pour %d autorisée(s) : « %s »" % [
			line_count, max_lines, value])
	var block_size := paragraph.get_size()
	var block_x := _align_x(pos.x, width, block_size.x, align)
	if check_bounds:
		var first_ascent := float(paragraph.get_line_ascent(0)) if line_count > 0 else 0.0
		var block_rect := Rect2(block_x, pos.y - first_ascent,
			block_size.x, block_size.y)
		if not _bounds_ok(block_rect):
			_error("texte hors cadre (%.2f, %.2f, %.2f, %.2f) : « %s »" % [
				block_rect.position.x, block_rect.position.y,
				block_rect.size.x, block_rect.size.y, value])
	var top := pos.y - (float(paragraph.get_line_ascent(0)) if line_count > 0 else 0.0)
	for index in range(line_count):
		var line_size: Vector2 = paragraph.get_line_size(index)
		_check_width(line_size.x, width, value, index)
		var line_x := _align_x(pos.x, width, line_size.x, align)
		_add_rect(Rect2(line_x, top, line_size.x, line_size.y), value)
		top += line_size.y


func draw_string_outline(_font: Font, _pos: Vector2, _text: String,
		_alignment: int = HORIZONTAL_ALIGNMENT_LEFT, _width: float = -1.0,
		_font_size: int = 16, _size: int = 1,
		_modulate: Color = Color.WHITE, _justification_flags: int = 3,
		_direction: int = 0, _orientation: int = 0) -> void:
	## Le contour accompagne toujours un `draw_string` de même géométrie :
	## l'enregistrer deux fois créerait une collision artificielle avec lui.
	pass


func draw_multiline_string_outline(_font: Font, _pos: Vector2, _text: String,
		_alignment: int = HORIZONTAL_ALIGNMENT_LEFT, _width: float = -1.0,
		_font_size: int = 16, _max_lines: int = -1, _size: int = 1,
		_modulate: Color = Color.WHITE, _brk_flags: int = 3,
		_justification_flags: int = 3, _direction: int = 0,
		_orientation: int = 0) -> void:
	pass


func draw_rect(_rect: Rect2, _color: Color, _filled: bool = true,
		_width: float = -1.0, _antialiased: bool = false) -> void:
	pass


func draw_circle(_position: Vector2, _radius: float, _color: Color,
		_filled: bool = true, _width: float = -1.0,
		_antialiased: bool = false) -> void:
	pass


func draw_arc(_center: Vector2, _radius: float, _start_angle: float,
		_end_angle: float, _point_count: int, _color: Color,
		_width: float = -1.0, _antialiased: bool = false) -> void:
	pass


func draw_line(_from: Vector2, _to: Vector2, _color: Color,
		_width: float = -1.0, _antialiased: bool = false) -> void:
	pass


func draw_polyline(_points: PackedVector2Array, _color: Color,
		_width: float = -1.0, _antialiased: bool = false) -> void:
	pass


func draw_colored_polygon(_points: PackedVector2Array, _color: Color) -> void:
	pass


func draw_set_transform(_position: Vector2, _rotation: float = 0.0,
		_scale: Vector2 = Vector2.ONE) -> void:
	pass


func draw_texture_rect(_texture: Texture2D, _rect: Rect2, _tile: bool,
		_modulate: Color = Color.WHITE, _transpose: bool = false,
		_clip_uv: bool = true) -> void:
	pass


func draw_texture_rect_region(_texture: Texture2D, _rect: Rect2,
		_src_rect: Rect2, _modulate: Color = Color.WHITE,
		_transpose: bool = false, _clip_uv: bool = true) -> void:
	pass


func draw_style_box(_style: StyleBox, _rect: Rect2) -> void:
	pass


func finalize() -> Array:
	if _finalized:
		return errors
	_finalized = true
	for first in range(records.size()):
		var a: Dictionary = records[first]
		var ra: Rect2 = a["rect"]
		for second in range(first + 1, records.size()):
			var b: Dictionary = records[second]
			var rb: Rect2 = b["rect"]
			var overlap := ra.intersection(rb)
			if overlap.size.x > EPSILON and overlap.size.y > EPSILON:
				_error("collision entre « %s » (%.1f, %.1f, %.1f, %.1f) et « %s » (%.1f, %.1f, %.1f, %.1f)" % [
					str(a["text"]), ra.position.x, ra.position.y, ra.size.x, ra.size.y,
					str(b["text"]), rb.position.x, rb.position.y, rb.size.x, rb.size.y])
	return errors
