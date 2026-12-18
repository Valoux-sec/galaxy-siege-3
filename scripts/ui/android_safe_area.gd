extends RefCounted
## Zone sûre Android en paysage (hangar et tous les autres écrans).
##
## `DisplayServer.get_display_safe_area()` rapporte la zone non masquée par
## l'encoche et les découpes d'affichage, en pixels de fenêtre. Godot 4.7 ne
## rapporte pas les coins arrondis de l'écran : en paysage, une garde latérale
## de 6 % du petit côté écarte le HUD, les boutons et la grille des quatre
## coins. Cette garde n'est appliquée que si le stage touche le haut et le bas
## de l'écran (téléphones 16:9 et plus larges) ; un stage 4:3 déjà en bandes
## garde son cadrage. Bureau et headless ne passent jamais par ce helper.
##
## Le fond de l'écran reste plein écran. L'overlay interactif (HUD, boutons,
## contenu) est replié dans le stage sûr par `layout_overlay` ; les écrans à
## scène de base recopient la même transformation sur celle-ci pour que ses
## boutons et icônes restent alignés sur les zones cliquables.
##
## Sans `class_name` : une classe globale est enregistrée dans
## `.godot/global_script_class_cache.cfg`, absent d'un export PCK, donc
## introuvable au chargement. Les appelants font `const ... := preload(...)`.

const STAGE_LAYOUT := preload("res://scripts/ui/stage_layout.gd")
const CORNER_GUARD_RATIO := 0.06


static func is_supported() -> bool:
	return OS.has_feature("android")


static func read_safe_area() -> Rect2i:
	## Zone sûre système brute ; vide hors Android (repli plein écran).
	if not is_supported():
		return Rect2i()
	return DisplayServer.get_display_safe_area()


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


static func control_rect_for(control: Control, raw_safe: Rect2i,
		protect_corners: bool) -> Rect2:
	## Zone sûre en pixels locaux du contrôle. Hors Android, ou si la zone est
	## vide, le contrôle entier reste utilisable.
	if control == null:
		return Rect2()
	var full := Rect2(Vector2.ZERO, control.size)
	if not is_supported():
		return full
	var window_size := Vector2(DisplayServer.window_get_size())
	return control_rect(control.size, window_size, raw_safe, protect_corners)


static func stage_safe_pixels(owner: Control, stage: Control,
		stage_logical: Vector2, raw_safe: Rect2i, protect_corners: bool) -> Rect2:
	## Zone sûre en pixels locaux prête pour `stage_rect`. Hors Android, le
	## stage entier (un pixel de marge pour un cadrage exact) est couvert :
	## aucun repli, même si la fenêtre est plus petite que le stage.
	if stage == null or owner == null:
		return Rect2()
	if not is_supported():
		return Rect2(stage.position - Vector2.ONE,
			Vector2(stage_logical.x * stage.scale.x, stage_logical.y * stage.scale.y)
				+ Vector2(2.0, 2.0))
	return control_rect_for(owner, raw_safe, protect_corners)


static func stage_full_height(owner: Control, stage: Control,
		stage_logical: Vector2) -> bool:
	## Vrai si le stage touche le haut et le bas du contrôle : la garde des
	## coins arrondis ne s'applique qu'à ce cas, comme pour le hangar.
	if owner == null or stage == null:
		return false
	return stage.position.y <= 0.5 \
		and stage.position.y + stage_logical.y * stage.scale.y >= owner.size.y - 0.5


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


static func layout_overlay(overlay: Control, stage: Control,
		stage_logical: Vector2, safe_local: Rect2, extended: bool) -> Vector2:
	## Replie l'overlay (HUD, boutons, contenu interactif) dans la zone sûre du
	## stage, en repère logique du stage ; le fond de l'écran reste plein écran.
	## Cadrage commun (`extended` faux) ou à largeur logique étendue
	## (`extended` vrai). Retourne la taille logique de l'overlay.
	var base_size := Vector2(App.STAGE_SIZE)
	if overlay == null or stage == null:
		return base_size
	var safe_stage := stage_rect(safe_local, stage.position, stage.scale,
		stage_logical)
	if not extended:
		overlay.custom_minimum_size = base_size
		overlay.size = base_size
		STAGE_LAYOUT.apply_in_rect(overlay, safe_stage)
		return base_size
	return STAGE_LAYOUT.fit_extended(overlay, safe_stage)
