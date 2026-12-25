@tool
extends Control
## Socle commun des écrans à zone sûre Android (tout sauf le hangar, qui a
## son propre repli historique).
##
## Le fond de l'écran et le cadre restent plein écran ; l'overlay interactif
## (HUD, boutons, contenu) et la vue de scène de base suivent la même
## transformation dans la zone sûre, appliquée par
## `_layout_overlay_in_safe_area` puis recopiée par `_layout_base_view` : les
## boutons et icônes dessinés par la base restent alignés sur les zones
## cliquables de l'overlay. Hors Android, ou si la zone sûre est vide, la zone
## locale couvre tout l'écran : le cadrage est inchangé.
##
## La zone sûre est relue toutes les 0,5 s sur Android (rotation, barres
## système) ; bureau et headless ne lancent pas ce sondage.

const STAGE_LAYOUT := preload("res://scripts/ui/stage_layout.gd")
const SAFE_AREA := preload("res://scripts/ui/android_safe_area.gd")
const SCENE_VIEW := preload("res://scripts/viewer/scene_view.gd")
const SAFE_AREA_POLL_INTERVAL := 0.5
## Lueur d'ambiance des fonds statiques (couche séparée entre le décor de base
## et l'interface) : voir `scripts/menu/background_glow.gd`.
const BACKDROP_GLOW := preload("res://scripts/menu/background_glow.gd")

var _safe_area_poll := 0.0
var _last_safe_area := Rect2i()
var _stage_logical_size := Vector2(App.STAGE_SIZE)
var _overlay_logical_size := Vector2(App.STAGE_SIZE)
var _folded_overlay: Control = null
## Fond plein stage des bandes latérales : quand l'overlay et la scène de base
## sont repliés dans la zone sûre Android, cette copie ne dessine que le fond
## (couleur et calques plein écran) sur toute la largeur logique du stage.
var _background_view: Control = null
## Rectangle local forcé par les tests de repli Android (vide en jeu).
var _forced_safe_local := Rect2()
## Lueur des fonds statiques : couche au-dessus de la vue de base, halos
## exprimés en fractions de la scène 820×480 (recalés sur le décor à chaque
## `_layout_base_view`).
var _backdrop_glow: Control = null
var _backdrop_glow_specs: Array = []


func _layout_stage() -> void:
	## À surcharger par l'écran : cadrage du stage puis repli de l'overlay.
	pass


func _build() -> void:
	## À surcharger par l'écran : construction des nœuds.
	pass


func _setup_screen() -> void:
	## Mise en place commune : ancrage plein cadre, construction, cadrage et
	## sondage de la zone sûre, dans le même ordre que les écrans historiques.
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	resized.connect(_layout_stage)
	_layout_stage()
	_enable_safe_area_poll()


func _create_background(color: Color) -> ColorRect:
	var background := ColorRect.new()
	background.color = color
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	return background


func _create_stage() -> Control:
	var stage := Control.new()
	stage.custom_minimum_size = Vector2(App.STAGE_SIZE)
	stage.size = Vector2(App.STAGE_SIZE)
	stage.clip_contents = true
	add_child(stage)
	return stage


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
	if _forced_safe_local.size.x > 0.0 and _forced_safe_local.size.y > 0.0:
		return _forced_safe_local
	var raw_safe := _read_safe_area()
	_last_safe_area = raw_safe
	var protect_corners := SAFE_AREA.stage_full_height(self, stage, stage_logical)
	return SAFE_AREA.stage_safe_pixels(self, stage, stage_logical, raw_safe,
		protect_corners)


func _layout_overlay_in_safe_area(overlay_control: Control, stage: Control,
		stage_logical: Vector2, safe_local: Rect2, extended: bool = false) -> Vector2:
	## Replie l'overlay dans la zone sûre du stage ; la vue de base recopie
	## ensuite cette transformation. Retourne la taille logique de l'overlay.
	if overlay_control == null or stage == null:
		return Vector2(App.STAGE_SIZE)
	return SAFE_AREA.layout_overlay(overlay_control, stage, stage_logical,
		safe_local, extended)


func _layout_extended_stage(stage: Control, overlay_control: Control,
		frame: Control = null) -> Vector2:
	## Cadrage commun des écrans hors partie : largeur logique étendue sans
	## étirement (mobile 20:9), overlay replié dans la zone sûre et prévenu de
	## sa largeur logique pour adapter ses rectangles.
	if stage == null:
		return Vector2(App.STAGE_SIZE)
	var logical := STAGE_LAYOUT.fit_extended(stage, Rect2(Vector2.ZERO, size))
	_stage_logical_size = logical
	if frame != null:
		frame.position = Vector2(-2, -2)
		frame.size = logical + Vector2(4, 4)
	_folded_overlay = overlay_control
	var overlay_logical := _layout_overlay_in_safe_area(overlay_control, stage,
		logical, _safe_stage_local(stage, logical), true)
	_overlay_logical_size = overlay_logical
	if overlay_control != null and overlay_control.has_method("apply_stage_layout"):
		overlay_control.call("apply_stage_layout", overlay_logical)
	return logical


func _install_backdrop_glow(specs: Array, base_view: Control) -> void:
	## Installe la couche de lueurs juste au-dessus du décor de base (sous
	## l'interface) et mémorise ses halos, exprimés en fractions de la scène
	## 820×480. Ne fait rien dans l'éditeur (`craft` est `@tool`).
	if Engine.is_editor_hint() or base_view == null:
		return
	var host := base_view.get_parent()
	if host == null:
		return
	_backdrop_glow_specs = specs.duplicate(true)
	_backdrop_glow = BACKDROP_GLOW.new()
	_backdrop_glow.name = "BackdropGlow"
	_backdrop_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_backdrop_glow.size = Vector2(App.STAGE_SIZE)
	host.add_child(_backdrop_glow)
	host.move_child(_backdrop_glow, base_view.get_index() + 1)
	## Couche dimensionnée explicitement (pas d'ancrage plein cadre) : sa taille
	## et sa position suivent celles de la vue de base.
	_backdrop_glow.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_backdrop_glow.size = Vector2(App.STAGE_SIZE)
	_backdrop_glow.call("set_glows", _backdrop_glow_specs)


func _layout_backdrop_glow(base_view: Control, base_logical: Vector2,
		shift_x: float, stretch_backdrop: bool = false) -> void:
	## Aligne la couche de lueurs sur le contenu du décor : même transformation
	## que la vue de base (zone sûre Android repliée) et centres ramenés de la
	## scène 820×480 vers la largeur logique, décalage du décor compris
	## (gouttière 20:9 sur `winroom`, bords fixes ailleurs). En 16:9, rien ne
	## bouge.
	if _backdrop_glow == null or base_view == null or base_logical.x <= 0.0:
		return
	_backdrop_glow.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_backdrop_glow.position = base_view.position
	_backdrop_glow.scale = base_view.scale
	_backdrop_glow.size = base_logical
	var width := maxf(base_logical.x, 1.0)
	var specs: Array = []
	for raw in _backdrop_glow_specs:
		var spec: Dictionary = (raw as Dictionary).duplicate()
		var center: Vector2 = spec.get("center", Vector2.ZERO)
		if stretch_backdrop:
			## Décor étiré sur toute la largeur logique : les fractions restent
			## des fractions de la largeur étirée.
			spec["center"] = Vector2(center.x, center.y)
		else:
			spec["center"] = Vector2(
				(center.x * App.STAGE_SIZE.x + shift_x) / width, center.y)
		specs.append(spec)
	_backdrop_glow.call("set_glows", specs)


func _freeze_backdrop_glow(render_mode: bool) -> void:
	## Gèle (ou relance) la respiration des lueurs selon le mode rendu.
	if _backdrop_glow != null:
		_backdrop_glow.call("set_render_mode", render_mode)


func _layout_base_view(base_view: Control, logical: Vector2,
		shift_x: float = 0.0, shifts: Dictionary = {}, stretch_backdrop: bool = false) -> void:
	## Étend le décor de base à la largeur logique et applique ses décalages
	## ciblés (gouttière centrale, bord droit, colonnes). Quand l'overlay est
	## replié dans la zone sûre Android, la base reçoit exactement la même
	## transformation (position, échelle, largeur logique) : les boutons et
	## icônes de la scène restent alignés sur les rectangles cliquables. Un
	## fond plein stage, derrière la base repliée, couvre les bandes latérales
	## avec la couleur et les calques plein écran de la scène.
	if base_view == null:
		return
	var base_logical := logical
	var folded := _folded_overlay != null and (not _folded_overlay.position.is_zero_approx()
		or not _folded_overlay.scale.is_equal_approx(Vector2.ONE))
	if folded:
		base_view.position = _folded_overlay.position
		base_view.scale = _folded_overlay.scale
		base_logical = _overlay_logical_size
		_ensure_background_view(base_view, logical)
	else:
		base_view.position = Vector2.ZERO
		base_view.scale = Vector2.ONE
		_remove_background_view()
	if base_view.has_method("set_stage_layout"):
		base_view.call("set_stage_layout", base_logical, shift_x)
	if base_view.has_method("set_node_shifts"):
		base_view.call("set_node_shifts", shifts)
	_layout_backdrop_glow(base_view, base_logical, shift_x, stretch_backdrop)


func _ensure_background_view(base_view: Control, logical: Vector2) -> void:
	## Crée (ou met à jour) la copie de fond plein stage derrière `base_view`.
	## Elle ne dessine que la couleur de fond et les calques plein écran, sans
	## transformation de zone sûre, pour remplir les bandes latérales.
	if _background_view == null or not is_instance_valid(_background_view):
		_background_view = SCENE_VIEW.new()
		_background_view.name = "SafeAreaBackdrop"
		_background_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var parent := base_view.get_parent()
		if parent != null:
			parent.add_child(_background_view)
			parent.move_child(_background_view, base_view.get_index())
	var scene_name := str(base_view.get("scene_name"))
	if str(_background_view.get("scene_name")) != scene_name:
		_background_view.call("set_scene", scene_name)
	var shifts_value: Variant = base_view.get("fill_shifts")
	if shifts_value is Dictionary:
		_background_view.set("fill_shifts", (shifts_value as Dictionary).duplicate())
	_background_view.call("set_background_only", true)
	_background_view.set("draw_background_color",
		bool(base_view.get("draw_background_color")))
	_background_view.call("set_hidden_names", base_view.get("hidden_names"))
	_background_view.call("set_hidden_animations",
		base_view.get("hidden_animations"))
	_background_view.call("set_hidden_paths", base_view.get("hidden_paths"))
	_background_view.position = Vector2.ZERO
	_background_view.scale = Vector2.ONE
	_background_view.call("set_stage_layout", logical, 0.0)
	_background_view.call("set_node_shifts", {})


func _set_background_fill_shift(node_name: String, value: Vector2) -> void:
	## Propage un décalage de remplissage (parallaxe de grille) au fond plein
	## stage, pour qu'il reste aligné avec la vue de base repliée.
	if _background_view != null and is_instance_valid(_background_view):
		_background_view.call("set_fill_shift", node_name, value)


func _remove_background_view() -> void:
	if _background_view == null or not is_instance_valid(_background_view):
		_background_view = null
		return
	var parent := _background_view.get_parent()
	if parent != null:
		parent.remove_child(_background_view)
	_background_view.queue_free()
	_background_view = null
