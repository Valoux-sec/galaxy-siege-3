@tool
extends Control
## Socle commun des écrans à zone sûre Android (tout sauf le hangar, qui a
## son propre repli historique).
##
## Le décor (`_stage`, son fond et son cadre) reste plein écran ; l'overlay
## interactif (HUD, boutons, contenu) est cadré dans la zone sûre par
## `_layout_overlay_in_safe_area`. Hors Android, ou si la zone sûre est vide,
## la zone locale couvre tout l'écran : le cadrage est inchangé.
##
## La zone sûre est relue toutes les 0,5 s sur Android (rotation, barres
## système) ; bureau et headless ne lancent pas ce sondage.

const STAGE_LAYOUT := preload("res://scripts/ui/stage_layout.gd")
const SAFE_AREA := preload("res://scripts/ui/android_safe_area.gd")
const SAFE_AREA_POLL_INTERVAL := 0.5

var _safe_area_poll := 0.0
var _last_safe_area := Rect2i()


func _layout_stage() -> void:
	## À surcharger par l'écran : cadrage du stage puis repli de l'overlay.
	pass


func _enable_safe_area_poll() -> void:
	set_process(SAFE_AREA.is_supported())


func _process(delta: float) -> void:
	_poll_safe_area(delta)


func _poll_safe_area(delta: float) -> void:
	if not SAFE_AREA.is_supported():
		return
	_safe_area_poll += delta
	if _safe_area_poll < SAFE_AREA_POLL_INTERVAL:
		return
	_safe_area_poll = 0.0
	if _read_safe_area() != _last_safe_area:
		_layout_stage()


func _read_safe_area() -> Rect2i:
	return SAFE_AREA.read_safe_area()


func _safe_area_local(raw_safe: Rect2i, protect_corners: bool) -> Rect2:
	return SAFE_AREA.control_rect_for(self, raw_safe, protect_corners)


func _safe_stage_local(stage: Control, stage_logical: Vector2) -> Rect2:
	## Relit la zone sûre (mémorisée pour le sondage) et la rend en pixels
	## locaux, avec la garde des coins arrondis si le stage touche haut et bas.
	## Hors Android, le stage entier est couvert : aucun repli.
	var raw_safe := _read_safe_area()
	_last_safe_area = raw_safe
	var protect_corners := SAFE_AREA.stage_full_height(self, stage, stage_logical)
	return SAFE_AREA.stage_safe_pixels(self, stage, stage_logical, raw_safe,
		protect_corners)


func _layout_overlay_in_safe_area(overlay_control: Control, stage: Control,
		stage_logical: Vector2, safe_local: Rect2, extended: bool = false) -> Vector2:
	## Replie l'overlay dans la zone sûre du stage ; le décor reste plein
	## écran. Retourne la taille logique de l'overlay.
	if overlay_control == null or stage == null:
		return Vector2(App.STAGE_SIZE)
	return SAFE_AREA.layout_overlay(overlay_control, stage, stage_logical,
		safe_local, extended)
