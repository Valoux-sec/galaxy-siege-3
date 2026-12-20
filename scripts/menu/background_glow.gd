extends Control
## Lueurs d'ambiance très légères des fonds statiques (`mainMenu`, `details`,
## `hangar`, `shop`, `settings`, `records`, `winroom`, `craft`).
##
## Couche séparée du décor : le fond (image, nébuleuse, grille, planètes) n'est
## jamais repeint, seuls ces halos respirent, à 20 images/s. Deux règles
## communes aux écrans :
## - respiration nulle à l'instant 0, montée douce sur 2,5 s puis palier
##   permanent ondulant entre 55 % et 100 % de l'opacité maximale
##   (`pulse_value`) : les rendus figés restent identiques au fond seul ;
## - horloge gelée à 0 par `set_render_mode(true)` (contrat de
##   `screens_renderer.gd`).
##
## Pas de `class_name` (même raison que les autres écrans).

const FRAME_RATE := 20.0
## Montée douce à l'ouverture, puis la lueur ne s'éteint plus : elle oscille
## entre 55 % et 100 % de son opacité maximale (période 2π / vitesse).
const FADE_IN_SECONDS := 2.5
const BREATH_FLOOR := 0.55
## Dégradé radial 256 px : assez large pour les grands halos sans bandes.
const TEXTURE_SIZE := 256
## Halos par défaut de `mainMenu` : centre en fractions de la largeur et de la
## hauteur, rayon en fraction de la hauteur, opacité maximale très basse.
const MAIN_MENU_GLOWS := [
	{"center": Vector2(0.24, 0.55), "radius": 0.62, "color": Color(1.0, 0.62, 0.30), "alpha": 0.11, "speed": 0.42},
	{"center": Vector2(0.58, 0.46), "radius": 0.26, "color": Color(1.0, 0.82, 0.62), "alpha": 0.05, "speed": 0.31},
]

static var _texture_cache: GradientTexture2D = null
var _glows: Array = []
## Horloge de la lueur, gelée à 0 en mode rendu.
var _time := 0.0
var _render_mode := false
var _last_animation_frame := -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	queue_redraw()


func set_glows(specs: Array) -> void:
	## Liste de halos : `center` et `radius` en fractions de la taille de la
	## couche, `color`, `alpha` (opacité maximale) et `speed` en rad/s.
	_glows = specs.duplicate(true)
	queue_redraw()


static func glow_texture() -> GradientTexture2D:
	## Dégradé radial blanc vers transparent, partagé par tous les halos.
	if _texture_cache != null:
		return _texture_cache
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1, 1, 1, 1))
	gradient.set_color(1, Color(1, 1, 1, 0))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = TEXTURE_SIZE
	texture.height = TEXTURE_SIZE
	_texture_cache = texture
	return texture


static func pulse_value(pulse_time: float, speed: float,
		fade_in: float = FADE_IN_SECONDS,
		floor_ratio: float = BREATH_FLOOR) -> float:
	## Respiration d'un halo : 0 à l'instant 0 (aucun dessin dans les rendus
	## figés), montée douce sur `fade_in` secondes, puis maintien entre
	## `floor_ratio` et 1 de l'opacité maximale : la lueur ne s'éteint jamais.
	var t := maxf(pulse_time, 0.0)
	var fade := smoothstep(0.0, maxf(fade_in, 0.001), t)
	var wave := 0.5 - 0.5 * cos(t * maxf(speed, 0.0))
	var low := clampf(floor_ratio, 0.0, 1.0)
	return fade * (low + (1.0 - low) * wave)


func set_render_mode(value: bool) -> void:
	## Horloge gelée à 0 dans les rendus : les halos sont éteints, l'image
	## rendue reste identique au fond seul.
	_render_mode = value
	_time = 0.0
	_last_animation_frame = -1
	set_process(not value)
	queue_redraw()


func _process(delta: float) -> void:
	if _render_mode:
		return
	_time += delta
	var animation_frame := int(_time * FRAME_RATE)
	if animation_frame == _last_animation_frame:
		return
	_last_animation_frame = animation_frame
	queue_redraw()


func _draw() -> void:
	var texture := glow_texture()
	if texture == null or size.x <= 0.0 or size.y <= 0.0:
		return
	for glow_value in _glows:
		var glow: Dictionary = glow_value
		var pulse := pulse_value(_time, float(glow["speed"]))
		if pulse <= 0.001:
			continue
		var radius := float(glow["radius"]) * size.y
		var norm: Vector2 = glow["center"]
		var center := Vector2(norm.x * size.x, norm.y * size.y)
		var color: Color = glow["color"]
		draw_texture_rect(texture,
			Rect2(center - Vector2(radius, radius),
				Vector2(radius * 2.0, radius * 2.0)),
			false, Color(color.r, color.g, color.b, float(glow["alpha"]) * pulse))
