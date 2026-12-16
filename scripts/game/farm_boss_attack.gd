extends RefCounted
## Attaque télégraphiée du boss de palier de la Faille.
##
## La frappe est une donnée pure : FarmRun avance le compte à rebours, applique
## les dégâts et crée les explosions. GameView lit les mêmes champs pour
## dessiner le cercle d'avertissement, sans texture ni effet supplémentaire.
##
## Une attaque reste vivante pendant `telegraph_frames`, puis conserve une
## courte phase d'impact pour afficher l'onde au sol. Le boss ne peut pas avoir
## plus de `FarmRun.BOSS_VFX_BUDGET` explosions texturées actives à la fois.

const KIND_NOVA := "nova"
const KIND_BARRAGE := "barrage"
const IMPACT_FRAMES := 16

var kind := KIND_NOVA
var center := Vector2.ZERO
var source := Vector2.ZERO
var radius := 0.0
var telegraph_frames := 1
var timer := 0
var damage := 1
var index := 0
var struck := false
var finished := false
var impact_frames := IMPACT_FRAMES
var impact_timer := 0


func setup(kind_value: String, center_value: Vector2, radius_value: float,
		telegraph: int, damage_value: int, source_value: Vector2,
		index_value: int = 0) -> void:
	kind = KIND_NOVA if kind_value == KIND_NOVA else KIND_BARRAGE
	center = center_value
	source = source_value
	radius = maxf(radius_value, 8.0)
	telegraph_frames = maxi(1, telegraph)
	timer = telegraph_frames
	damage = maxi(1, damage_value)
	index = index_value
	struck = false
	finished = false
	impact_frames = IMPACT_FRAMES
	impact_timer = 0


func advance() -> bool:
	## Retourne true le seul frame où les dégâts doivent être appliqués.
	if finished:
		return false
	if impact_timer > 0:
		impact_timer -= 1
		if impact_timer <= 0:
			finished = true
		return false
	timer -= 1
	if timer <= 0 and not struck:
		struck = true
		impact_timer = impact_frames
		return true
	return false


func progress() -> float:
	return clampf(1.0 - float(timer) / float(maxi(1, telegraph_frames)),
		0.0, 1.0)


func impact_progress() -> float:
	if impact_frames <= 0:
		return 0.0
	return clampf(1.0 - float(impact_timer) / float(impact_frames), 0.0, 1.0)


func label() -> String:
	if kind == KIND_NOVA:
		return DataStore.get_text("UI_FARM_ATTACK_NOVA", "default")
	return DataStore.get_text("UI_FARM_ATTACK_BARRAGE", "default")


func is_telegraphing() -> bool:
	return not struck and not finished
