extends RefCounted
## Zone sûre Android du hangar en paysage.
##
## `DisplayServer.get_display_safe_area()` rapporte la zone non masquée par
## l'encoche et les découpes d'affichage, en pixels de fenêtre. Godot 4.7 ne
## rapporte pas les coins arrondis de l'écran : en paysage, une garde latérale
## de 6 % du petit côté écarte le HUD et la grille des quatre coins. Cette
## garde n'est appliquée que si le stage touche le haut et le bas de l'écran
## (téléphones 16:9 et plus larges) ; un stage 4:3 déjà en bandes garde son
## cadrage. Bureau et headless ne passent jamais par ce helper.
##
## Sans `class_name` : une classe globale est enregistrée dans
## `.godot/global_script_class_cache.cfg`, absent d'un export PCK, donc
## introuvable au chargement. Les appelants font `const ... := preload(...)`.

const CORNER_GUARD_RATIO := 0.06


static func is_supported() -> bool:
	return OS.has_feature("android")


static func control_rect(viewport_size: Vector2, window_size: Vector2,
		safe_area: Rect2i, protect_corners: bool) -> Rect2:
	## Convertit la zone sûre de la fenêtre (pixels) vers les pixels locaux du
	## contrôle. Une zone vide ou transitoire (rotation) laisse tout l'écran.
	var full := Rect2(Vector2.ZERO, viewport_size)
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0 \
			or window_size.x <= 0.0 or window_size.y <= 0.0:
		return full
	var window := Rect2(Vector2.ZERO, window_size)
	var safe := Rect2(Vector2(safe_area.position), Vector2(safe_area.size))
	if safe.size.x <= 0.0 or safe.size.y <= 0.0:
		return full
	var clipped := safe.intersection(window)
	if clipped.size.x < 1.0 or clipped.size.y < 1.0:
		return full
	var left := clipped.position.x
	var top := clipped.position.y
	var right := clipped.end.x
	var bottom := clipped.end.y
	if protect_corners:
		var guard := roundf(minf(window_size.x, window_size.y) * CORNER_GUARD_RATIO)
		left = maxf(left, guard)
		right = minf(right, window_size.x - guard)
	if right - left < 1.0 or bottom - top < 1.0:
		return full
	var factor := viewport_size / window_size
	return Rect2(left * factor.x, top * factor.y,
		(right - left) * factor.x, (bottom - top) * factor.y)


static func stage_rect(safe_local: Rect2, stage_position: Vector2,
		stage_scale: Vector2, stage_size: Vector2) -> Rect2:
	## Convertit la zone sûre locale en repère logique du stage, bornée au
	## stage. Retourne le stage entier si la conversion est vide ou invalide.
	var full_stage := Rect2(Vector2.ZERO, stage_size)
	if stage_scale.x <= 0.0 or stage_scale.y <= 0.0 \
			or safe_local.size.x <= 0.0 or safe_local.size.y <= 0.0:
		return full_stage
	var origin := Vector2(
		(safe_local.position.x - stage_position.x) / stage_scale.x,
		(safe_local.position.y - stage_position.y) / stage_scale.y)
	var stage_safe := Rect2(origin, Vector2(
		safe_local.size.x / stage_scale.x,
		safe_local.size.y / stage_scale.y))
	var clipped := stage_safe.intersection(full_stage)
	if clipped.size.x < 1.0 or clipped.size.y < 1.0:
		return full_stage
	return clipped
