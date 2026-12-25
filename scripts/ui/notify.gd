class_name Notify
extends Control
## Système de notification animée (remplace `engine.Notify`).
##
## Affiche une bulle avec titre + description + étoiles, avec animation
## d'apparition/disparition et auto-hide. Utilisé pour trophées obtenus,
## déblocages, etc.

signal finished

const WIDTH := 420.0
const HEIGHT := 140.0
const APPEAR_TIME := 0.5
const STAY_TIME := 3.0
const FADE_TIME := 0.5
const STAR_COUNT := 12
const STAR_MAX_RADIUS := 180.0

var _title := ""
var _detail := ""
var _timer := 0.0
var _phase := 0  # 0=appearing, 1=visible, 2=fading
var _stars: Array[Dictionary] = []
var _center := Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Position par défaut : centrée en bas de l'écran
	_center = Vector2(410, 380)
	visible = false
	queue_redraw()


func show_notification(title: String, detail: String, center: Vector2 = Vector2(410, 380)) -> void:
	_title = title
	_detail = detail
	_center = center
	_timer = 0.0
	_phase = 0
	_init_stars()
	set_process(true)
	visible = true
	move_to_front()
	queue_redraw()


func _init_stars() -> void:
	## RNG seme (comme trophy_overlay) : une animation de trophee doit etre
	## identique d'une execution a l'autre, sinon les tests golden-image
	## compareraient du bruit.
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261207
	_stars.clear()
	for _i in range(STAR_COUNT):
		var angle := rng.randf() * TAU
		var speed := rng.randf_range(18.0, 42.0)
		var delay := rng.randf_range(0.0, 0.3)
		_stars.append({
			"angle": angle,
			"speed": speed,
			"delay": delay,
			"radius": 0.0,
			# L'alpha decroit avec le rayon : les etoiles s'effacent en
			# s'eloignant au lieu de rester des points durs au bord.
			"alpha": 0.5,
			"size": rng.randf_range(1.6, 3.2),
			"color": _star_color(rng)
		})


func _star_color(rng: RandomNumberGenerator = null) -> Color:
	# Tons chauds desatures (blanc dore, ambre doux, orange de braise) :
	# jamais de jaune de plumage, qui se lit comme du confetti.
	var colors := [
		Color(1.0, 0.98, 0.86, 1.0),
		Color(1.0, 0.90, 0.62, 1.0),
		Color(1.0, 0.82, 0.45, 1.0),
	]
	if rng == null:
		return colors[randi() % colors.size()]
	return colors[rng.randi() % colors.size()]


func _process(delta: float) -> void:
	if not visible:
		return
	_timer += delta
	
	match _phase:
		0:  # appearing
			if _timer >= APPEAR_TIME:
				_timer = 0.0
				_phase = 1
		1:  # visible
			if _timer >= STAY_TIME:
				_timer = 0.0
				_phase = 2
		2:  # fading
			if _timer >= FADE_TIME:
				visible = false
				set_process(false)
				finished.emit()
				return
	
	# Update stars
	for star in _stars:
		if _phase == 0 or _phase == 1:
			if star["delay"] > 0:
				star["delay"] -= delta
			else:
				star["radius"] += star["speed"] * delta
				# Fondu radial : plus l'etoile est loin, plus elle est discrete.
				var r_falloff: float = 1.0 - clampf(
					float(star["radius"]) / STAR_MAX_RADIUS, 0.0, 1.0)
				star["alpha"] = 0.5 * (r_falloff * r_falloff)
		if _phase == 2:
			star["alpha"] = maxf(0.0, star["alpha"] - delta / FADE_TIME)
	
	queue_redraw()


func _draw() -> void:
	if not visible:
		return
	
	var phase_alpha := 1.0
	if _phase == 0:
		phase_alpha = _timer / APPEAR_TIME
		phase_alpha = phase_alpha * phase_alpha * (3.0 - 2.0 * phase_alpha)  # ease out
	elif _phase == 2:
		phase_alpha = 1.0 - (_timer / FADE_TIME)
	
	# Fond de la notification
	var rect := Rect2(_center - Vector2(WIDTH/2, HEIGHT/2), Vector2(WIDTH, HEIGHT))
	draw_rect(rect, Color(0.05, 0.08, 0.12, 0.95 * phase_alpha), true)
	draw_rect(rect, Color(0.4, 0.82, 0.7, 0.8 * phase_alpha), false, 2.0)
	
	# Étoiles (derrière le texte) : halo + noyau + pupille, comme la poussiere
	# du trophyRoom. Un simple aplat se lit comme des friandises.
	if _phase == 0 or _phase == 1:
		for star in _stars:
			if star["delay"] <= 0 and star["radius"] > 0:
				var pos := _center + Vector2(
					cos(star["angle"]) * star["radius"],
					sin(star["angle"]) * star["radius"]
				)
				var c: Color = star["color"]
				var a: float = star["alpha"] * phase_alpha
				if a <= 0.002:
					continue
				var sz: float = star["size"]
				draw_circle(pos, sz * 2.6, Color(c.r, c.g, c.b, a * 0.18))
				draw_circle(pos, sz, Color(c.r, c.g, c.b, a))
				draw_circle(pos, sz * 0.45, Color(1.0, 1.0, 1.0, a * 0.55))
	
	# Titre
	var font := HangarAssets.font()
	draw_string(font, _center + Vector2(0, -35), _title,
		HORIZONTAL_ALIGNMENT_CENTER, WIDTH - 40, 18,
		Color(0.55, 1.0, 0.78, 0.98 * phase_alpha))
	
	# Détail
	draw_multiline_string(font, _center + Vector2(-WIDTH/2 + 20, 5), _detail,
		HORIZONTAL_ALIGNMENT_CENTER, WIDTH - 40, 11, 3,
		Color(0.76, 0.86, 0.92, 0.92 * phase_alpha))