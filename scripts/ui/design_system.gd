class_name DesignSystem
extends RefCounted
## Design System — Retro-Gaming Minimalist HD
##
## Esthétique : bornes d'arcade 80/90, consoles 16-bit, UI terminal.
## - Palette limitée (4-5 couleurs max à l'écran)
## - Polices monospace/pixel (172_Days comme base)
## - Coins vifs, pas d'arrondis
## - Scanlines + vignette + légère distorsion CRT
## - Neon glow sur accents (cyan, magenta, amber, vert)
## - Fond noir profond (#050508) + grille subtile
## - Aucun arrondi, aucune ombre portée "moderne"

const BG_DEEP := Color("#050508")           # Noir quasi pur
const BG_PANEL := Color("#0a0f1a")          # Panneau très sombre
const BG_PANEL_HOVER := Color("#0f1522")    # Panneau hover
const FG_PRIMARY := Color("#00ffe1")        # Cyan néon (principal)
const FG_SECONDARY := Color("#ff00c8")      # Magenta néon (secondaire)
const FG_ACCENT := Color("#ffcc00")         # Ambre/or (accents)
const FG_SUCCESS := Color("#00ff44")        # Vert néon (succès)
const FG_DANGER := Color("#ff2244")         # Rouge néon (danger)
const FG_MUTED := Color("#445566")          # Texte désactivé
const FG_TEXT := Color("#cceeff")           # Texte principal (cyan très clair)
const FG_TEXT_DIM := Color("#668899")       # Texte secondaire
const BORDER_COLOR := Color("#00ffcc")      # Bordure cyan
const BORDER_DIM := Color("#223344")        # Bordure discrète
const GRID_COLOR := Color("#002211")        # Grille de fond très subtile
const SCANLINE_ALPHA := 0.08                # Opacité scanlines
const VIGNETTE_ALPHA := 0.35                # Vignette coins
const CRT_CURVATURE := 0.02                 # Légère courbure

# Tailles
const FONT_SMALL := 8
const FONT_NORMAL := 10
const FONT_MEDIUM := 12
const FONT_LARGE := 16
const FONT_XL := 24

const SPACING_XS := 2
const SPACING_SM := 4
const SPACING_MD := 8
const SPACING_LG := 16
const SPACING_XL := 24

const BORDER_WIDTH := 1.0                   # 1px only
const BUTTON_HEIGHT := 28
const BUTTON_PADDING_X := 16
const PANEL_PADDING := 12
const FONT_PATH := "res://assets/fonts/172_Days.ttf"

# Variantes bouton
enum ButtonVariant { PRIMARY, SECONDARY, ACCENT, GHOST, DANGER }
enum ButtonSize { SMALL, NORMAL, LARGE }

static var _font: Font = null
static var _scanline_texture: Texture2D = null
static var _vignette_texture: Texture2D = null


static func init() -> void:
	# Charger police pixel/monospace
	_font = ResourceLoader.load(FONT_PATH, "FontFile")
	if _font == null:
		_font = ResourceLoader.load("res://assets/fonts/172_Days.ttf", "FontFile")
	
	# Générer texture scanlines (une fois)
	_scanline_texture = _make_scanlines(1024, 1024)
	_vignette_texture = _make_vignette(1024, 1024)


static func _make_scanlines(w: int, h: int) -> Texture2D:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in range(0, h, 2):
		for x in range(w):
			img.set_pixel(x, y, Color(0, 0, 0, SCANLINE_ALPHA))
	return ImageTexture.create_from_image(img)


static func _make_vignette(w: int, h: int) -> Texture2D:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var cx := w / 2.0
	var cy := h / 2.0
	var max_dist := sqrt(cx * cx + cy * cy)
	for y in range(h):
		for x in range(w):
			var dx := x - cx
			var dy := y - cy
			var dist := sqrt(dx * dx + dy * dy) / max_dist
			var v := pow(dist, 2.0) * VIGNETTE_ALPHA
			img.set_pixel(x, y, Color(0, 0, 0, v))
	return ImageTexture.create_from_image(img)


static func get_font() -> Font:
	if _font == null:
		init()
	return _font


# --- Dessins primitifs -------------------------------------------------------

static func draw_panel(canvas: CanvasItem, rect: Rect2, hovered: bool = false, focused: bool = false) -> void:
	var bg := BG_PANEL
	if focused:
		bg = Color("#121a2e")
	elif hovered:
		bg = BG_PANEL_HOVER
	
	# Fond
	canvas.draw_rect(rect, bg)
	
	# Bordure 1px
	var border_col := BORDER_DIM
	if focused:
		border_col = FG_PRIMARY
	elif hovered:
		border_col = FG_SECONDARY
	canvas.draw_rect(rect, border_col, false, BORDER_WIDTH)
	
	# Coin accents (2px aux 4 coins)
	var accent_size := 4.0
	var accent_col := FG_ACCENT
	if focused:
		accent_col = FG_PRIMARY
	elif hovered:
		accent_col = FG_SECONDARY
	
	# TL
	canvas.draw_rect(Rect2(rect.position, Vector2(accent_size, accent_size)), accent_col)
	# TR
	canvas.draw_rect(Rect2(rect.position + Vector2(rect.size.x - accent_size, 0), Vector2(accent_size, accent_size)), accent_col)
	# BL
	canvas.draw_rect(Rect2(rect.position + Vector2(0, rect.size.y - accent_size), Vector2(accent_size, accent_size)), accent_col)
	# BR
	canvas.draw_rect(Rect2(rect.position + rect.size - Vector2(accent_size, accent_size), Vector2(accent_size, accent_size)), accent_col)


static func draw_button(canvas: CanvasItem, rect: Rect2, text: String, variant: int = 0, hovered: bool = false, pressed: bool = false, disabled: bool = false, focused: bool = false) -> void:
	var colors := _button_colors(variant, hovered, pressed, disabled, focused)
	var bg: Color = colors[0]
	var border: Color = colors[1]
	var text_col: Color = colors[2]
	
	# Fond
	canvas.draw_rect(rect, bg)
	
	# Bordure
	canvas.draw_rect(rect, border, false, BORDER_WIDTH)
	
	# Coin accents
	var accent_size := 4.0
	var accent_col := FG_ACCENT
	if variant == int(ButtonVariant.PRIMARY):
		accent_col = FG_PRIMARY
	elif variant == int(ButtonVariant.SECONDARY):
		accent_col = FG_SECONDARY
	elif variant == int(ButtonVariant.DANGER):
		accent_col = FG_DANGER
	
	if focused or hovered:
		canvas.draw_rect(Rect2(rect.position, Vector2(accent_size, accent_size)), accent_col)
		canvas.draw_rect(Rect2(rect.position + Vector2(rect.size.x - accent_size, 0), Vector2(accent_size, accent_size)), accent_col)
		canvas.draw_rect(Rect2(rect.position + Vector2(0, rect.size.y - accent_size), Vector2(accent_size, accent_size)), accent_col)
		canvas.draw_rect(Rect2(rect.position + rect.size - Vector2(accent_size, accent_size), Vector2(accent_size, accent_size)), accent_col)
	
	# Texte centré
	var font := get_font()
	var font_size := FONT_NORMAL
	if disabled:
		text_col = FG_MUTED
	
	draw_string_centered(canvas, font, rect, text, text_col, font_size)


static func _button_colors(variant: int, hovered: bool, pressed: bool, disabled: bool, focused: bool) -> Array:
	if disabled:
		return [Color("#080810"), BORDER_DIM, FG_MUTED]
	
	match variant:
		int(ButtonVariant.PRIMARY):
			var bg := Color("#003322") if pressed else (Color("#004433") if hovered else Color("#002218"))
			var border := FG_PRIMARY if focused else (Color("#00ffaa") if hovered else BORDER_COLOR)
			var txt := FG_TEXT
			if hovered: txt = FG_ACCENT
			return [bg, border, txt]
		
		int(ButtonVariant.SECONDARY):
			var bg := Color("#220033") if pressed else (Color("#330044") if hovered else Color("#180022"))
			var border := FG_SECONDARY if focused else (Color("#ff00dd") if hovered else FG_SECONDARY)
			var txt := FG_TEXT
			if hovered: txt = FG_ACCENT
			return [bg, border, txt]
		
		int(ButtonVariant.ACCENT):
			var bg := Color("#332200") if pressed else (Color("#443300") if hovered else Color("#1a1500"))
			var border := FG_ACCENT if focused else (FG_ACCENT if hovered else Color("#665500"))
			var txt := FG_ACCENT
			return [bg, border, txt]
		
		int(ButtonVariant.GHOST):
			var bg := BG_PANEL_HOVER if pressed else (BG_PANEL_HOVER if hovered else BG_PANEL)
			var border := FG_PRIMARY if focused else (FG_SECONDARY if hovered else BORDER_DIM)
			var txt := FG_TEXT_DIM
			if hovered: txt = FG_PRIMARY
			return [bg, border, txt]
		
		int(ButtonVariant.DANGER):
			var bg := Color("#330011") if pressed else (Color("#440022") if hovered else Color("#1a0008"))
			var border := FG_DANGER if focused else (FG_DANGER if hovered else Color("#661122"))
			var txt := FG_TEXT
			if hovered: txt = FG_ACCENT
			return [bg, border, txt]
	
	return [BG_PANEL, BORDER_DIM, FG_TEXT]


static func draw_string_centered(canvas: CanvasItem, font: Font, rect: Rect2, text: String, color: Color, font_size: int = FONT_NORMAL) -> void:
	if font == null or text.is_empty():
		return
	var pos := rect.position + Vector2(
		(rect.size.x - font.get_string_size(text).x) / 2.0,
		(rect.size.y + font_size * 0.35) / 2.0
	)
	canvas.draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


static func draw_text(canvas: CanvasItem, pos: Vector2, text: String, color: Color = FG_TEXT, font_size: int = FONT_NORMAL, align: int = HORIZONTAL_ALIGNMENT_LEFT, max_width: float = -1) -> void:
	var font := get_font()
	if font == null:
		return
	canvas.draw_string(font, pos, text, align, max_width, font_size, color)


static func _draw_hud_icon(canvas: CanvasItem, kind: String, center: Vector2, radius: float, color: Color) -> void:
	## Dessine les icônes HUD vectorielles (style retro-gaming)
	match kind:
		"fuel":
			_icon_fuel(canvas, center, radius, color)
		"capacity":
			_icon_capacity(canvas, center, radius, color)
		"crew":
			_icon_crew(canvas, center, radius, color)
		"planet":
			_icon_planet(canvas, center, radius, color)
		"crystal":
			_icon_crystal(canvas, center, radius, color)
		"settings":
			_icon_gear(canvas, center, radius, color)
		"shop":
			_icon_shop(canvas, center, radius, color)
		"map":
			_icon_map(canvas, center, radius, color)
		"modules":
			_icon_modules(canvas, center, radius, color)
		"craft":
			_icon_flask(canvas, center, radius, color)
		"rocket":
			_icon_rocket(canvas, center, radius, color)
		"star":
			_icon_star(canvas, center, radius, color)


static func _icon_fuel(canvas: CanvasItem, center: Vector2, r: float, color: Color) -> void:
	canvas.draw_colored_polygon(PackedVector2Array([
		center + Vector2(0.0, -r),
		center + Vector2(r * 0.38, -r * 0.4),
		center + Vector2(r * 0.62, r * 0.08),
		center + Vector2(r * 0.46, r * 0.56),
		center + Vector2(0.0, r * 0.78),
		center + Vector2(-r * 0.46, r * 0.56),
		center + Vector2(-r * 0.62, r * 0.08),
		center + Vector2(-r * 0.38, -r * 0.4),
	]), color)


static func _icon_capacity(canvas: CanvasItem, center: Vector2, r: float, color: Color) -> void:
	## Trois plaques empilées : la capacité de soute.
	for index in range(3):
		var width := r * (1.5 - index * 0.2)
		var height := r * 0.3
		var y := center.y - r * 0.55 + index * r * 0.5
		canvas.draw_rect(Rect2(center.x - width / 2.0, y - height / 2.0, width, height), color)
		canvas.draw_circle(Vector2(center.x - width / 2.0, y), height / 2.0, color, true, -1.0, true)
		canvas.draw_circle(Vector2(center.x + width / 2.0, y), height / 2.0, color, true, -1.0, true)


static func _icon_crew(canvas: CanvasItem, center: Vector2, r: float, color: Color) -> void:
	## Tête et épaules : l'équipage / les modules embarqués.
	canvas.draw_circle(center + Vector2(0.0, -r * 0.38), r * 0.3, color, true, -1.0, true)
	var width := r * 1.3
	var height := r * 0.55
	var y := center.y + r * 0.45
	canvas.draw_rect(Rect2(center.x - width / 2.0, y - height / 2.0, width, height), color)
	canvas.draw_circle(Vector2(center.x - width / 2.0, y), height / 2.0, color, true, -1.0, true)
	canvas.draw_circle(Vector2(center.x + width / 2.0, y), height / 2.0, color, true, -1.0, true)


static func _icon_planet(canvas: CanvasItem, center: Vector2, r: float, color: Color) -> void:
	canvas.draw_set_transform(center, -0.35, Vector2(1.55, 0.5))
	canvas.draw_arc(Vector2.ZERO, r * 0.95, 0.0, TAU, 32, color, r * 0.14, true)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	canvas.draw_circle(center, r * 0.55, color, true, -1.0, true)


static func _icon_crystal(canvas: CanvasItem, center: Vector2, r: float, color: Color) -> void:
	canvas.draw_colored_polygon(PackedVector2Array([
		center + Vector2(0.0, -r),
		center + Vector2(r * 0.62, -r * 0.12),
		center + Vector2(0.0, r * 0.82),
		center + Vector2(-r * 0.62, -r * 0.12),
	]), color)
	canvas.draw_line(center + Vector2(0.0, -r), center + Vector2(0.0, r * 0.82), Color(1, 1, 1, 0.35), 1.0, true)
	canvas.draw_line(center + Vector2(-r * 0.62, -r * 0.12), center + Vector2(r * 0.62, -r * 0.12), Color(1, 1, 1, 0.22), 1.0, true)


static func _icon_gear(canvas: CanvasItem, center: Vector2, r: float, color: Color) -> void:
	canvas.draw_arc(center, r * 0.6, 0.0, TAU, 32, color, r * 0.28, true)
	for index in range(8):
		var angle := index * TAU / 8.0
		var direction := Vector2(cos(angle), sin(angle))
		canvas.draw_line(center + direction * r * 0.72, center + direction * r, color, r * 0.26, true)


static func _icon_shop(canvas: CanvasItem, center: Vector2, r: float, color: Color) -> void:
	canvas.draw_arc(center + Vector2(0.0, -r * 0.32), r * 0.34, PI, TAU, 20, color, r * 0.13, true)
	var top := center + Vector2(0.0, -r * 0.22)
	canvas.draw_colored_polygon(PackedVector2Array([
		top + Vector2(-r * 0.55, 0.0),
		top + Vector2(r * 0.55, 0.0),
		center + Vector2(r * 0.44, r * 0.62),
		center + Vector2(-r * 0.44, r * 0.62),
	]), color)


static func _icon_map(canvas: CanvasItem, center: Vector2, r: float, color: Color) -> void:
	var pin := center + Vector2(0.0, -r * 0.16)
	canvas.draw_arc(pin, r * 0.48, 0.0, TAU, 24, color, r * 0.2, true)
	canvas.draw_colored_polygon(PackedVector2Array([
		pin + Vector2(-r * 0.3, r * 0.22),
		pin + Vector2(r * 0.3, r * 0.22),
		pin + Vector2(0.0, r * 0.78),
	]), color)


static func _icon_modules(canvas: CanvasItem, center: Vector2, r: float, color: Color) -> void:
	for dx in [-1.0, 1.0]:
		for dy in [-1.0, 1.0]:
			var corner := center + Vector2(dx * r * 0.52, dy * r * 0.52)
			var half := r * 0.34
			canvas.draw_rect(Rect2(corner - Vector2(half, half), Vector2(half * 2.0, half * 2.0)), color, false, r * 0.14, true)


static func _icon_flask(canvas: CanvasItem, center: Vector2, r: float, color: Color) -> void:
	canvas.draw_rect(Rect2(center.x - r * 0.16, center.y - r * 0.88, r * 0.32, r * 0.5), color)
	canvas.draw_colored_polygon(PackedVector2Array([
		center + Vector2(-r * 0.62, r * 0.7),
		center + Vector2(r * 0.62, r * 0.7),
		center + Vector2(0.0, -r * 0.4),
	]), color)


static func _icon_rocket(canvas: CanvasItem, center: Vector2, r: float, color: Color) -> void:
	canvas.draw_colored_polygon(PackedVector2Array([
		center + Vector2(-r * 0.34, r * 0.12),
		center + Vector2(-r * 0.86, r * 0.78),
		center + Vector2(-r * 0.3, r * 0.6),
	]), color)
	canvas.draw_colored_polygon(PackedVector2Array([
		center + Vector2(r * 0.34, r * 0.12),
		center + Vector2(r * 0.86, r * 0.78),
		center + Vector2(r * 0.3, r * 0.6),
	]), color)
	canvas.draw_colored_polygon(PackedVector2Array([
		center + Vector2(-r * 0.2, r * 0.58),
		center + Vector2(r * 0.2, r * 0.58),
		center + Vector2(0.0, r * 1.05),
	]), Color(1.0, 0.72, 0.36, 0.95))
	canvas.draw_colored_polygon(PackedVector2Array([
		center + Vector2(0.0, -r),
		center + Vector2(r * 0.42, -r * 0.12),
		center + Vector2(r * 0.34, r * 0.5),
		center + Vector2(-r * 0.34, r * 0.5),
		center + Vector2(-r * 0.42, -r * 0.12),
	]), color)
	canvas.draw_circle(center + Vector2(0.0, -r * 0.28), r * 0.17, Color(0.03, 0.1, 0.14, 0.95), true, -1.0, true)


static func _icon_star(canvas: CanvasItem, center: Vector2, r: float, color: Color) -> void:
	var points := PackedVector2Array()
	for index in range(10):
		var angle := -PI / 2.0 + index * PI / 5.0
		var length := r if index % 2 == 0 else r * 0.45
		points.append(center + Vector2(cos(angle), sin(angle)) * length)
	canvas.draw_colored_polygon(points, color)


static func draw_crt_overlay(canvas: CanvasItem, viewport_size: Vector2) -> void:
	if _scanline_texture == null or _vignette_texture == null:
		init()
	
	# Scanlines
	canvas.draw_texture_rect(_scanline_texture, Rect2(Vector2.ZERO, viewport_size), false)
	
	# Vignette
	canvas.draw_texture_rect(_vignette_texture, Rect2(Vector2.ZERO, viewport_size), false)
	
	# Légère ligne horizontale centrale (CRT)
	var center_y := viewport_size.y / 2.0
	canvas.draw_line(Vector2(0, center_y), Vector2(viewport_size.x, center_y), Color(1, 1, 1, 0.005), 1.0)


static func draw_grid_background(canvas: CanvasItem, rect: Rect2, cell_size: float = 32.0) -> void:
	var cols := int(ceil(rect.size.x / cell_size)) + 1
	var rows := int(ceil(rect.size.y / cell_size)) + 1
	var start_x := rect.position.x
	var start_y := rect.position.y
	
	for i in range(cols + 1):
		var x := start_x + i * cell_size
		canvas.draw_line(Vector2(x, start_y), Vector2(x, start_y + rows * cell_size), GRID_COLOR, 0.5)
	
	for j in range(rows + 1):
		var y := start_y + j * cell_size
		canvas.draw_line(Vector2(start_x, y), Vector2(start_x + cols * cell_size, y), GRID_COLOR, 0.5)


static func draw_progress_bar(canvas: CanvasItem, rect: Rect2, progress: float, color: Color = FG_PRIMARY, bg_color: Color = BG_PANEL) -> void:
	progress = clampf(progress, 0.0, 1.0)
	canvas.draw_rect(rect, bg_color)
	canvas.draw_rect(rect, BORDER_DIM, false, BORDER_WIDTH)
	if progress > 0.0:
		var fill_rect := Rect2(rect.position, Vector2(rect.size.x * progress, rect.size.y))
		canvas.draw_rect(fill_rect, color)
		# Highlight top
		canvas.draw_rect(Rect2(fill_rect.position, Vector2(fill_rect.size.x, 2.0)), Color(1, 1, 1, 0.3))


static func draw_tooltip(canvas: CanvasItem, pos: Vector2, text: String, max_width: float = 200.0) -> void:
	var font := get_font()
	if font == null or text.is_empty():
		return
	var size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, max_width, FONT_SMALL)
	var pad := 8.0
	var rect := Rect2(pos + Vector2(8, 8), size + Vector2(pad * 2, pad * 2))
	
	draw_panel(canvas, rect, true)
	draw_text(canvas, pos + Vector2(pad, pad), text, FG_TEXT, FONT_SMALL)


# --- Composants composites ----------------------------------------------------

static func draw_card(canvas: CanvasItem, rect: Rect2, title: String, content: String, icon_texture: Texture2D = null, hovered: bool = false) -> void:
	draw_panel(canvas, rect, hovered)
	
	var y := rect.position.y + PANEL_PADDING
	
	# Titre
	if not title.is_empty():
		draw_text(canvas, Vector2(rect.position.x + PANEL_PADDING, y), title, FG_ACCENT, FONT_MEDIUM)
		y += FONT_MEDIUM + SPACING_SM
	
	# Contenu
	if not content.is_empty():
		draw_text(canvas, Vector2(rect.position.x + PANEL_PADDING, y), content, FG_TEXT_DIM, FONT_NORMAL)
	
	# Icône optionnelle
	if icon_texture != null:
		var icon_size := 32.0
		var icon_pos := Vector2(rect.position.x + rect.size.x - PANEL_PADDING - icon_size, rect.position.y + PANEL_PADDING)
		canvas.draw_texture_rect(icon_texture, Rect2(icon_pos, Vector2(icon_size, icon_size)), false)


static func draw_stat_row(canvas: CanvasItem, pos: Vector2, label: String, value: String, width: float, font_size: int = FONT_NORMAL) -> void:
	draw_text(canvas, pos, label, FG_TEXT_DIM, font_size)
	draw_text(canvas, pos + Vector2(width, 0), value, FG_TEXT, font_size, HORIZONTAL_ALIGNMENT_RIGHT)


static func draw_separator(canvas: CanvasItem, start: Vector2, end: Vector2, color: Color = BORDER_DIM) -> void:
	canvas.draw_line(start, end, color, 1.0)


static func draw_corner_brackets(canvas: CanvasItem, rect: Rect2, size: float = 8.0, color: Color = FG_PRIMARY, thickness: float = 1.5) -> void:
	# TL
	canvas.draw_line(rect.position + Vector2(size, 0), rect.position + Vector2(0, 0), color, thickness)
	canvas.draw_line(rect.position + Vector2(0, size), rect.position + Vector2(0, 0), color, thickness)
	# TR
	canvas.draw_line(rect.position + Vector2(rect.size.x - size, 0), rect.position + Vector2(rect.size.x, 0), color, thickness)
	canvas.draw_line(rect.position + Vector2(rect.size.x, size), rect.position + Vector2(rect.size.x, 0), color, thickness)
	# BL
	canvas.draw_line(rect.position + Vector2(0, rect.size.y - size), rect.position + Vector2(0, rect.size.y), color, thickness)
	canvas.draw_line(rect.position + Vector2(size, rect.size.y), rect.position + Vector2(0, rect.size.y), color, thickness)
	# BR
	canvas.draw_line(rect.position + Vector2(rect.size.x - size, rect.size.y), rect.position + Vector2(rect.size.x, rect.size.y), color, thickness)
	canvas.draw_line(rect.position + Vector2(rect.size.x, rect.size.y - size), rect.position + Vector2(rect.size.x, rect.size.y), color, thickness)