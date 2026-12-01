class_name ResourceNode
extends RefCounted
## Ressource ramassable du niveau (Resource.as / Resource2.as).
##
## Le nom et la texture sont ceux de l'APK. Les ressources colorées et les
## conteneurs sont stockés dans le grappin ; le carburant est consommé
## immédiatement (`GameplayScene.fuelTaked` : +2, retour false).

var kind := "res_C"
var position := Vector2.ZERO
var state := "idle"  # idle / tractor / moving / collected
var module_id := ""
var velocity := Vector2.ZERO
var bob_phase := 0.0
var collect_count := 0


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


func setup(kind_value: String, at: Vector2) -> void:
	kind = kind_value
	position = at
	state = "idle"
	module_id = ""
	velocity = Vector2.ZERO
	bob_phase = fposmod(at.x * 0.013 + at.y * 0.007, TAU)
	collect_count = 0


func is_available() -> bool:
	return state == "idle" or state == "tractor"


func to_dict() -> Dictionary:
	return {
		"kind": kind,
		"position": [position.x, position.y],
		"state": state,
		"module": module_id,
	}
