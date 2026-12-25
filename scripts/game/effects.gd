class_name Effects
extends Node2D
## Système d'effets visuels (particules) : Coin.spawn, LosedDetail, Scream.
##
## Remplace les effets manquants de l'original :
## - Coin.spawn : pièce animée (animation 130) avec physique (vitesse, gravité, rotation)
## - LosedDetail : détail de perte (éclats, texte, etc.)
## - Scream : cri de mort des aliens (particules + son)

const COIN_ANIMATION := 130
const LOSED_DETAIL_ANIMATIONS := [90, 91, 92]  # exp_s, exp_m, exp_l
const SCREAM_COLORS := [
	Color(1.0, 0.3, 0.2, 1.0),   # rouge
	Color(1.0, 0.6, 0.1, 1.0),   # orange
	Color(1.0, 0.9, 0.2, 1.0),   # jaune
	Color(0.8, 0.3, 1.0, 1.0),   # violet alien
]


var _coins: Array = []
var _losed_details: Array = []
var _screams: Array = []
var _time := 0.0


func _ready() -> void:
	set_process(true)
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	
	# Update coins
	for i in range(_coins.size() - 1, -1, -1):
		var coin: Dictionary = _coins[i]
		var fall: Vector2 = coin["velocity"]
		fall.y += 450.0 * delta  # gravité en pixels/s² (≈ 9.8 * 46 pour échelle pixel)
		coin["velocity"] = fall
		coin["position"] += coin["velocity"] * delta
		coin["rotation"] += coin["rot_speed"] * delta
		coin["life"] -= delta
		# Le nœud est décalé de -camera par GameScreen : le seuil de sortie
		# se juge en coordonnées écran, pas en coordonnées monde (la Faille
		# décale monde et caméra ensemble lors de l'extension du niveau).
		var screen_y: float = coin["position"].y + position.y
		if coin["life"] <= 0 or screen_y > 600.0:
			_coins.remove_at(i)

	# Update losed details
	for i in range(_losed_details.size() - 1, -1, -1):
		var detail: Dictionary = _losed_details[i]
		detail["life"] -= delta
		if detail["life"] <= 0:
			_losed_details.remove_at(i)

	# Update screams
	for i in range(_screams.size() - 1, -1, -1):
		var scream: Dictionary = _screams[i]
		scream["life"] -= delta
		if scream["life"] <= 0:
			_screams.remove_at(i)
	
	queue_redraw()


func spawn_coin(at: Vector2, kind: String = "res_C", velocity: Vector2 = Vector2.ZERO) -> void:
	## Coin.spawn : pièce qui tombe avec rotation (animSpeed 0.215, rSpeed 0.037)
	## Animation 130, frame initial 1, ySpeed -12, xSpeed -1.4
	var rng := AS3Random.new(int(at.x * 1000 + at.y))
	var coin := {
		"position": at + Vector2(rng.rnd() * 20 - 10, rng.rnd() * 10),
		"velocity": velocity + Vector2(rng.rnd() * 4 - 2, -12 + rng.rnd() * 4),
		"rotation": 0.0,
		"rot_speed": 0.037 + rng.rnd() * 0.02,
		"kind": kind,
		"life": 4.0,  # durée de vie
		"anim_frame": 1,
		"anim_timer": 0.0,
	}
	_coins.append(coin)


func spawn_losed_detail(at: Vector2, kind: int = 0) -> void:
	## LosedDetail : effet visuel quand quelque chose est perdu/détruit
	## Animation exp_s (90) avec timeline de suppression
	var detail := {
		"position": at,
		"kind": kind,
		"life": 2.0,
		"frame": 1,
		"timer": 0.0,
	}
	_losed_details.append(detail)


func spawn_scream(at: Vector2) -> void:
	## Scream : cri de mort des aliens (particules + son)
	## Appelé via EnemyAlien.onDie -> context.scream(position)
	var rng := AS3Random.new(int(at.x * 1000 + at.y))
	var particle_count := 8 + rng.g() % 8
	for _particle in range(particle_count):
		var angle := rng.rnd() * TAU
		var speed := 50 + rng.rnd() * 100
		_screams.append({
			"position": at,
			"velocity": Vector2(cos(angle), sin(angle)) * speed,
			"life": 0.8 + rng.rnd() * 0.4,
			"color": _scream_color(rng),
			"size": 4 + rng.rnd() * 6,
		})
	Audio.play_sfx(37)  # Snd_slugExp_1 - son d'explosion alien pour cri de mort


func _scream_color(rng: AS3Random) -> Color:
	return SCREAM_COLORS[rng.g() % SCREAM_COLORS.size()]


func _draw() -> void:
	# Dessiner coins
	for coin in _coins:
		var texture := HangarAssets.texture(COIN_ANIMATION, coin["anim_frame"])
		if texture != null:
			var size := HangarAssets.display_size(texture)
			draw_set_transform(coin["position"], coin["rotation"],
				Vector2(0.8, 0.8))
			draw_texture_rect(texture, Rect2(-size / 2.0, size), false,
				Color(1, 1, 1, coin["life"] / 4.0))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	
	# Dessiner losed details
	for detail in _losed_details:
		var anim_id: int = LOSED_DETAIL_ANIMATIONS[int(detail["kind"]) % LOSED_DETAIL_ANIMATIONS.size()]
		var texture := HangarAssets.texture(anim_id)
		if texture != null:
			var size := HangarAssets.display_size(texture)
			var alpha: float = float(detail["life"]) / 2.0
			draw_set_transform(detail["position"], 0.0, Vector2.ONE)
			draw_texture_rect(texture, Rect2(-size / 2.0, size), false,
				Color(1, 1, 1, alpha))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	
	# Dessiner screams
	for scream in _screams:
		draw_circle(scream["position"], scream["size"],
			Color(scream["color"].r, scream["color"].g, scream["color"].b, scream["life"] / 1.2))


func shift(offset: Vector2) -> void:
	## Décale les effets en coordonnées monde quand la ferme étend le niveau
	## vers le bas (les dessins restent attachés aux entités qui ont bougé).
	for coin in _coins:
		coin["position"] += offset
	for detail in _losed_details:
		detail["position"] += offset
	for scream in _screams:
		scream["position"] += offset
	queue_redraw()


func clear() -> void:
	_coins.clear()
	_losed_details.clear()
	_screams.clear()
