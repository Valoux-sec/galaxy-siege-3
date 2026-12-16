class_name ResourceNode
extends RefCounted
## Ressource ramassable du niveau (Resource.as / Resource2.as).
##
## Le nom et la texture sont ceux de l'APK. Les ressources colorées et les
## conteneurs sont stockés dans le grappin ; le carburant est consommé
## immédiatement (`GameplayScene.fuelTaked` : +2, retour false).

## Échelle de dessin et oscillation verticale, source unique pour le rendu,
## le placement et les tests. La demi-emprise inclut l'art réel et l'oscillation.
const DRAW_SCALE_CONTAINER := 0.75
const DRAW_SCALE_DEFAULT := 0.9
const BOB_AMPLITUDE := 2.5
const BORDER_MARGIN := 1.0

var kind := "res_C"
var position := Vector2.ZERO
var state := "idle"  # idle / tractor / moving / collected
var module_id := ""
var velocity := Vector2.ZERO
var bob_phase := 0.0
var collect_count := 0

static var _half_extent_cache: Dictionary = {}


static func texture_id(kind_value: String) -> int:
	match kind_value:
		"res_C":
			return 106
		"res_R":
			return 153
		"res_G":
			return 152
		"res_B":
			return 151
		"res_f":
			return 137
		"res_cont":
			return 135
		"res_aust":
			return 148
		"res_enginer":
			return 147
	return 106


static func draw_scale(kind_value: String) -> float:
	return DRAW_SCALE_CONTAINER if kind_value == "res_cont" else DRAW_SCALE_DEFAULT


static func bob_offset(phase: float) -> Vector2:
	return Vector2(0.0, sin(phase) * BOB_AMPLITUDE)


static func draw_half_extent(kind_value: String) -> Vector2:
	## Demi-emprise maximale dessinée, oscillation verticale comprise.
	var key := texture_id(kind_value)
	if _half_extent_cache.has(key):
		return _half_extent_cache[key] as Vector2
	var texture := HangarAssets.texture(key)
	var half := Vector2(11.5, 10.5)
	if texture != null:
		half = HangarAssets.display_size(texture) * draw_scale(kind_value) * 0.5
	half.y += BOB_AMPLITUDE
	_half_extent_cache[key] = half
	return half


static func clearance_half(kind_value: String) -> Vector2:
	## Demi-emprise à garder libre autour du centre pour rester hors bordures.
	var half := draw_half_extent(kind_value)
	return half + Vector2(BORDER_MARGIN, BORDER_MARGIN)


func setup(kind_value: String, at: Vector2) -> void:
	kind = kind_value
	position = at
	state = "idle"
	module_id = ""
	velocity = Vector2.ZERO
	bob_phase = fposmod(at.x * 0.013 + at.y * 0.007, TAU)
	collect_count = 0


