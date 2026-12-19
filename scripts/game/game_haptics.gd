extends RefCounted
## Vibrations tactiles facultatives, limitées aux événements importants.
##
## Chaque type de retour possède son propre délai minimal : plusieurs impacts
## dans la même frame ou pendant une salve ne produisent qu'une seule vibration.
## Sur un appareil sans moteur haptique exploitable, `Input.vibrate_handheld`
## n'est jamais appelé : le jeu reste silencieux et aucune erreur ne survient.

const DURATION_MS := {"light": 14, "medium": 26, "strong": 48}
const COOLDOWN_MS := {"light": 70, "medium": 110, "strong": 180}

static var _last_by_kind: Dictionary = {}


static func supported() -> bool:
	## Godot n'expose les vibrations que sur mobile (Android/iOS) et Web.
	return OS.has_feature("android") or OS.has_feature("ios") or OS.has_feature("mobile")


static func reset() -> void:
	_last_by_kind.clear()


static func allowed(enabled: bool, kind: String, now_ms: int) -> bool:
	if not enabled or not DURATION_MS.has(kind):
		return false
	if not _last_by_kind.has(kind):
		return true
	return now_ms - int(_last_by_kind[kind]) >= int(COOLDOWN_MS[kind])


static func pulse(enabled: bool, kind: String, now_ms: int = -1) -> bool:
	## Retourne vrai si la vibration est acceptée (option active, type connu et
	## délai écoulé). L'appel matériel n'a lieu que sur une plateforme compatible.
	var stamp := now_ms if now_ms >= 0 else Time.get_ticks_msec()
	if not allowed(enabled, kind, stamp):
		return false
	_last_by_kind[kind] = stamp
	if supported():
		Input.vibrate_handheld(int(DURATION_MS[kind]))
	return true
