extends "res://scripts/menu/menu_core_tests.gd"


func _touch_drag_inventory_to_sell(viewport_size: Vector2, safe: Rect2) -> Dictionary:
	## Monte une boutique dans un SubViewport avec encoche simulée, vérifie que
	## son HUD cadré est actif (large en 20:9, compact en 16:9), puis glisse le
	## premier module de l'inventaire vers VENDRE avec de vrais événements
	## tactiles routés par le viewport (hit-testing GUI, transformation repliée
	## de l'overlay).
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return {"ok": false, "detail": "arbre de scène indisponible"}
	var viewport := SubViewport.new()
	viewport.size = Vector2i(int(viewport_size.x), int(viewport_size.y))
	viewport.gui_disable_input = false
	tree.root.add_child(viewport)
	var host := Control.new()
	host.size = viewport_size
	viewport.add_child(host)
	var packed := load(str(SCENES["shop"])) as PackedScene
	var screen := packed.instantiate() as Control
	host.add_child(screen)
	screen.set_anchors_preset(Control.PRESET_TOP_LEFT)
	screen.size = viewport_size
	screen.position = Vector2.ZERO
	screen.set("_forced_safe_local", safe)
	screen.call("_layout_stage")
	var state := ShipState.create_default()
	screen.call("setup", {"renderMode": true, "state": state})
	var overlay: Control = screen.get("overlay")
	var stage: Control = screen.get("_stage")
	var base_view: Control = screen.get("_base_view")
	var result := {"ok": false, "detail": "overlay ou scène absent"}
	if overlay != null and stage != null:
		var hidden: PackedStringArray = base_view.get("hidden_names") \
			if base_view != null else PackedStringArray()
		var overlay_logical: Vector2 = screen.get("_overlay_logical_size")
		var panel: Rect2 = overlay.get("inventory_panel_rect")
		var inventory: Rect2 = ShopOverlay.INVENTORY_RECT
		var wide := SHOP_GEOMETRY.is_wide_layout(overlay_logical.x)
		var expected_inventory := SHOP_GEOMETRY.wide_inventory_rect(overlay_logical.x) \
			if wide else SHOP_GEOMETRY.INVENTORY_COMPACT_RECT
		var card_size: Vector2 = overlay.get("card_size")
		var wide_ok: bool = wide \
			and overlay.scale.is_equal_approx(Vector2.ONE) \
			and int(overlay.get("columns")) == SHOP_GEOMETRY.SHOP_WIDE_COLUMNS
		var compact_ok: bool = not wide \
			and is_equal_approx(overlay_logical.x, App.STAGE_SIZE.x) \
			and overlay.scale.x < 0.999 \
			and is_equal_approx(overlay.scale.x, overlay.scale.y) \
			and int(overlay.get("columns")) == SHOP_GEOMETRY.COLUMNS \
			and is_equal_approx(float(overlay.get("column_step")),
				SHOP_GEOMETRY.COLUMN_STEP) \
			and is_equal_approx(card_size.x, SHOP_GEOMETRY.card_size().x)
		var overlay_frame := Rect2(
			stage.position + overlay.position * stage.scale,
			overlay.size * overlay.scale * stage.scale)
		var panel_frame := Rect2(
			stage.position + (overlay.position + panel.position * overlay.scale) * stage.scale,
			panel.size * overlay.scale * stage.scale)
		var frame_ok: bool = safe.grow(0.5).encloses(overlay_frame) \
			and safe.grow(0.5).encloses(panel_frame) \
			and absf((overlay_frame.position.x - safe.position.x)
				- (safe.end.x - overlay_frame.end.x)) <= 1.0 \
			and absf((overlay_frame.position.y - safe.position.y)
				- (safe.end.y - overlay_frame.end.y)) <= 1.0
		var framed_ok: bool = overlay.is_inside_tree() and overlay.visible \
			and overlay.mouse_filter == Control.MOUSE_FILTER_STOP \
			and hidden.has("defaultAcceptor") \
			and panel.is_equal_approx(expected_inventory) \
			and inventory.is_equal_approx(expected_inventory) \
			and (wide_ok or compact_ok) and frame_ok
		var visible: Array = overlay.call("_inventory_visible_modules")
		if visible.is_empty():
			result = {"ok": false, "detail": "inventaire vide"}
		else:
			var module: ShipModule = visible[0]
			var refund := ProgressRules.sell_price(module.price)
			var total_before := state.modules.size()
			var crystals_before := state.crystals
			var slot_local: Vector2 = overlay.call("_inventory_slot_center", 0)
			var trash_local: Vector2 = ShopOverlay.TRASH_RECT.get_center()
			var slot_screen := stage.position \
				+ (overlay.position + slot_local * overlay.scale) * stage.scale
			var trash_screen := stage.position \
				+ (overlay.position + trash_local * overlay.scale) * stage.scale
			var down := InputEventScreenTouch.new()
			down.index = 0
			down.pressed = true
			down.position = slot_screen
			viewport.push_input(down, true)
			var drag := InputEventScreenDrag.new()
			drag.index = 0
			drag.position = trash_screen
			drag.relative = trash_screen - slot_screen
			viewport.push_input(drag, true)
			var drag_active := str(overlay.get("_inventory_drag_id")) == module.id
			var up := InputEventScreenTouch.new()
			up.index = 0
			up.pressed = false
			up.position = trash_screen
			viewport.push_input(up, true)
			# La vente valide demande confirmation : le doigt valide YES.
			var confirm_open: bool = bool(overlay.call("confirm_open"))
			var yes_local: Vector2 = (overlay.call("confirm_yes_rect") as Rect2).get_center()
			var yes_screen := stage.position \
				+ (overlay.position + yes_local * overlay.scale) * stage.scale
			var yes_down := InputEventScreenTouch.new()
			yes_down.index = 0
			yes_down.pressed = true
			yes_down.position = yes_screen
			viewport.push_input(yes_down, true)
			var yes_up := InputEventScreenTouch.new()
			yes_up.index = 0
			yes_up.pressed = false
			yes_up.position = yes_screen
			viewport.push_input(yes_up, true)
			var sold_text := str(DataStore.get_text("UI_SHOP_SOLD", "default")) % refund
			var ok: bool = framed_ok and frame_ok \
				and safe.has_point(slot_screen) and safe.has_point(trash_screen) \
				and confirm_open \
				and ShopOverlay.INVENTORY_RECT.has_point(slot_local) \
				and ShopOverlay.TRASH_RECT.has_point(trash_local) \
				and drag_active \
				and state.modules.size() == total_before - 1 \
				and state.crystals == crystals_before + refund \
				and state.get_module(module.id) == null \
				and str(overlay.get("_inventory_drag_id")).is_empty() \
				and not bool(overlay.get("_touch_active")) \
				and str(overlay.get("status")) == sold_text
			result = {"ok": ok, "detail": "HUD cadré=%s (large=%s, compact=%s, cadre=%s, échelle %s) / case %s -> VENDRE %s / écran %s -> %s / glissement=%s / modules %d -> %d / cristaux %d -> %d / statut %s" % [
				str(framed_ok), str(wide_ok), str(compact_ok), str(frame_ok),
				str(overlay.scale), slot_local, trash_local, slot_screen, trash_screen,
				str(drag_active), total_before, state.modules.size(), crystals_before,
				state.crystals, str(overlay.get("status"))]}
	tree.root.remove_child(viewport)
	viewport.free()
	return result


func _reset_wide_static_layouts() -> void:
	## Les overlays réexposent leur géométrie en `static var` : remettre le
	## cadrage 820 après le test 20:9 pour ne pas polluer un test suivant.
	for script in [SettingsOverlay, MapOverlay, TrophyOverlay, ShopOverlay,
			CraftOverlay, WinRoomOverlay, RecordsOverlay]:
		var overlay = script.new()
		overlay.call("apply_stage_layout", Vector2(App.STAGE_SIZE))
		overlay.free()


func _records_has_text(skin, state: ShipState, expected: String) -> bool:
	var recorder := DrawRecorder.new()
	skin.draw(recorder, state, "", Vector2(820, 480))
	for entry in recorder.strings:
		if str((entry as Dictionary).get("text", "")) == expected:
			return true
	return false


func _clear_test_directory(directory: String) -> void:
	if not DirAccess.dir_exists_absolute(directory):
		return
	var dir := DirAccess.open(directory)
	if dir == null:
		return
	dir.list_dir_begin()
	var entry := dir.get_next()
	while not entry.is_empty():
		if not dir.current_is_dir():
			DirAccess.remove_absolute(directory.path_join(entry))
		entry = dir.get_next()
	dir.list_dir_end()
	DirAccess.remove_absolute(directory)


func _drawn_bounds(draw: Dictionary) -> Rect2:
	## Emprise réellement peinte par un dessin de `_draw_alien_body` : pour le
	## corps, `opaque_rect` dans le canevas logique (décalé, pas centré) ; pour
	## les pièces 42/40 sans méta opaque, leur canevas logique entier, tourné
	## et mis à l'échelle signée.
	var texture := draw.get("texture", null) as Texture2D
	if texture == null:
		return Rect2()
	var natural := HangarAssets.display_size(texture)
	if natural.x <= 0.0 or natural.y <= 0.0:
		return Rect2()
	var opaque_rect := Rect2(Vector2.ZERO, natural)
	if texture.has_meta("opaque_rect"):
		opaque_rect = texture.get_meta("opaque_rect")
	elif texture.has_meta("opaque_size"):
		var opaque: Vector2 = texture.get_meta("opaque_size")
		if opaque.x > 0.0 and opaque.y > 0.0:
			opaque_rect = Rect2((natural - opaque) * 0.5, opaque)
	var draw_scale: Vector2 = draw.get("scale", Vector2.ONE)
	var rotation := float(draw.get("rotation", 0.0))
	var position_value: Vector2 = draw.get("position", Vector2.ZERO)
	var cos_r := cos(rotation)
	var sin_r := sin(rotation)
	var min_point := Vector2(INF, INF)
	var max_point := Vector2(-INF, -INF)
	var corners := [
		opaque_rect.position,
		Vector2(opaque_rect.end.x, opaque_rect.position.y),
		opaque_rect.end,
		Vector2(opaque_rect.position.x, opaque_rect.end.y),
	]
	for corner_value in corners:
		var local: Vector2 = (corner_value - natural * 0.5) * draw_scale
		var point := position_value + Vector2(
			cos_r * local.x - sin_r * local.y,
			sin_r * local.x + cos_r * local.y)
		min_point = Vector2(minf(min_point.x, point.x), minf(min_point.y, point.y))
		max_point = Vector2(maxf(max_point.x, point.x), maxf(max_point.y, point.y))
	return Rect2(min_point, max_point - min_point)


func _draw_record_bounds(draw: Dictionary) -> Rect2:
	var rect: Rect2 = draw["rect"]
	var scale_value: Vector2 = draw["scale"]
	var rotation := float(draw["rotation"])
	var center: Vector2 = draw["position"]
	var minimum := Vector2(INF, INF)
	var maximum := Vector2(-INF, -INF)
	for corner in [rect.position, Vector2(rect.end.x, rect.position.y),
			rect.end, Vector2(rect.position.x, rect.end.y)]:
		var point: Vector2 = center + ((corner as Vector2) * scale_value).rotated(rotation)
		minimum = minimum.min(point)
		maximum = maximum.max(point)
	return Rect2(minimum, maximum - minimum)


func _arm_draws_match(appearance: Dictionary, recorder: DrawRecorder,
		body_draw: Dictionary) -> bool:
	## Confronte les dessins de `_draw_alien_body` au gabarit brut : chaque
	## bras porte sa chaîne complète Data/objects.json (racine orbitale 20,
	## reflet, pièces 42/40, frame de main), les paires sont dessinées en ordre
	## inverse (reflet puis original) et le corps, dernier enfant d'alien_B,
	## arrive en dernier.
	var arms: Array = appearance.get("arms", [])
	if arms.is_empty() or recorder.draws.is_empty():
		return false
	var body_texture: Variant = appearance.get("texture", null)
	if body_draw.is_empty() or body_draw.get("texture", null) != body_texture:
		return false
	if recorder.draws[recorder.draws.size() - 1].get("texture", null) != body_texture:
		return false
	var templates: Array = []
	for arm_value in arms:
		var arm: Dictionary = arm_value
		var variant := str(arm.get("variant", ""))
		var template := DataStore.get_object(variant)
		if template.is_empty() or not _chain_matches_object(
				arm.get("chain", {}) as Dictionary, template, true, arm):
			return false
		var hand_frame := int(arm.get("handFrame", -1))
		if hand_frame < 0 or hand_frame > 1:
			return false
		templates.append(template)
	var expected: Array = []
	var expected_frame := -1
	for arm_index in range(arms.size() - 1, -1, -1):
		var arm: Dictionary = arms[arm_index]
		var template: Dictionary = templates[arm_index]
		var hand_frame := int(arm.get("handFrame", 0))
		if expected_frame < 0:
			expected_frame = hand_frame
		elif expected_frame != hand_frame:
			return false
		for mirrored in [true, false]:
			_expected_arm_draws(template, mirrored, Vector2.ZERO, 0.0, 1.0,
				true, arm, hand_frame, expected)
	if expected.is_empty() or recorder.draws.size() - 1 != expected.size():
		return false
	# Les dessins attendus sont dans le repère local du clip corps (origine
	# au centre de son canevas logique, comme MDisplayObject) : les ramener à
	# l'écran avec l'échelle de la ligne et le centre du dessin du corps.
	var body_scale_vec: Vector2 = body_draw.get("scale", Vector2.ZERO)
	if body_scale_vec.x <= 0.0 \
			or not is_equal_approx(body_scale_vec.x, body_scale_vec.y) \
			or not is_equal_approx(float(body_draw.get("rotation", 0.0)), 0.0):
		return false
	var body_scale := body_scale_vec.x
	var arm_origin: Vector2 = body_draw.get("position", Vector2.ZERO) as Vector2
	var seen_animations := {}
	for draw_index in range(expected.size()):
		var actual: Dictionary = recorder.draws[draw_index]
		var wanted: Dictionary = expected[draw_index]
		seen_animations[int(wanted.get("animation", 0))] = true
		if actual.get("texture", null) != wanted.get("texture", null):
			return false
		var wanted_position: Vector2 = arm_origin \
			+ (wanted.get("position", Vector2.ZERO) as Vector2) * body_scale
		if (actual.get("position", Vector2.ZERO) as Vector2).distance_to(
				wanted_position) > 0.02:
			return false
		if absf(float(actual.get("rotation", 0.0))
				- float(wanted.get("rotation", 0.0))) > 0.001:
			return false
		var wanted_scale: Vector2 = (wanted.get("scale", Vector2.ZERO) as Vector2) \
			* body_scale
		if ((actual.get("scale", Vector2.ZERO) as Vector2) - wanted_scale).length() > 0.002:
			return false
	# Les pièces réellement dessinées couvrent le cou 42 et la main 40.
	return seen_animations.size() == 2 \
		and seen_animations.has(DETAILS_GEOMETRY.ROW_ARM_HAND_TEXTURE)


func _chain_matches_object(node: Dictionary, template: Dictionary,
		is_root: bool, arm: Dictionary) -> bool:
	## La chaîne normalisée de l'apparence doit être le gabarit Data/objects.json
	## aux attributs par défaut près, seule la racine recevant l'orbite (rayon
	## 20), l'angle et l'échelle de la paire comme dans Galaxy.recreateTextures.
	var attrs: Dictionary = template.get("attrs", {})
	if int(node.get("animation", -1)) != int(attrs.get("animation", -2)):
		return false
	if is_root:
		var angle := float(arm.get("angle", 0.0))
		if not is_equal_approx(float(node.get("x", 0.0)), cos(angle) * 20.0) \
				or not is_equal_approx(float(node.get("y", 0.0)), sin(angle) * 20.0) \
				or not is_equal_approx(float(node.get("r", 0.0)), angle) \
				or not is_equal_approx(float(node.get("scale", 0.0)),
					float(arm.get("scale", 0.0))):
			return false
	else:
		for key in ["x", "y", "r"]:
			if not is_equal_approx(float(node.get(key, 0.0)),
					float(attrs.get(key, 0.0))):
				return false
		if not is_equal_approx(float(node.get("scale", 0.0)),
				float(attrs.get("scale", 1.0))):
			return false
	for key in ["scaleX", "scaleY"]:
		if not is_equal_approx(float(node.get(key, 0.0)),
				float(attrs.get(key, 1.0))):
			return false
	for key in ["midX", "midY"]:
		if not is_equal_approx(float(node.get(key, 0.0)),
				float(attrs.get(key, 0.0))):
			return false
	var node_children: Array = node.get("children", [])
	var template_children: Array = template.get("children", [])
	if node_children.size() != template_children.size():
		return false
	for index in range(template_children.size()):
		if not _chain_matches_object(node_children[index] as Dictionary,
				template_children[index] as Dictionary, false, arm):
			return false
	return true


func _expected_arm_draws(template: Dictionary, mirrored: bool, parent_pos: Vector2,
		parent_rot: float, parent_scale: float, is_root: bool, arm: Dictionary,
		hand_frame: int, out: Array) -> void:
	## Calcul de référence des dessins d'un bras depuis le gabarit brut :
	## MDisplayObject.recalcGlobals, AlienPart.reflect et texture 40 remplacée
	## par la frame de main tirée (42 n'a qu'une frame).
	var attrs: Dictionary = template.get("attrs", {})
	var x := float(attrs.get("x", 0.0))
	var y := float(attrs.get("y", 0.0))
	var r := float(attrs.get("r", 0.0))
	var scale_value := float(attrs.get("scale", 1.0))
	var sx := float(attrs.get("scaleX", 1.0))
	var sy := float(attrs.get("scaleY", 1.0))
	var mx := float(attrs.get("midX", 0.0))
	var my := float(attrs.get("midY", 0.0))
	if is_root:
		var angle := float(arm.get("angle", 0.0))
		x = cos(angle) * 20.0
		y = sin(angle) * 20.0
		r = angle
		scale_value = float(arm.get("scale", 1.0))
	if mirrored:
		y = -y
		r = -r
		sy = -sy
		my = -my
	var parent_cos := cos(parent_rot)
	var parent_sin := sin(parent_rot)
	var g_pos := parent_pos + Vector2(
		parent_cos * x - parent_sin * y,
		parent_sin * x + parent_cos * y) * parent_scale
	var g_rot := parent_rot + r
	var g_scale := parent_scale * scale_value
	var anim := int(attrs.get("animation", 0))
	var frame := hand_frame if anim == 40 else 0
	var piece := HangarAssets.texture(anim, frame)
	if piece != null:
		var natural := HangarAssets.display_size(piece)
		if natural.x > 0.0 and natural.y > 0.0:
			# MDisplayObject : canevas power-of-two centré à (midX, midY), PNG
			# HD calé en haut à gauche dedans (rect de Data/textures.json) ;
			# scaleX/scaleY n'étirent que la texture, pas les enfants.
			var canvas_rect: Dictionary = DataStore.get_texture(anim).get("rect", {})
			var canvas := Vector2(float(canvas_rect.get("w", 0.0)),
				float(canvas_rect.get("h", 0.0)))
			if canvas.x <= 0.0 or canvas.y <= 0.0:
				canvas = natural
			var local_center := Vector2(
				mx + sx * (natural.x - canvas.x) * 0.5,
				my + sy * (natural.y - canvas.y) * 0.5)
			var cos_r := cos(g_rot)
			var sin_r := sin(g_rot)
			out.append({
				"texture": piece,
				"animation": anim,
				"position": g_pos + Vector2(
					cos_r * local_center.x - sin_r * local_center.y,
					sin_r * local_center.x + cos_r * local_center.y) * g_scale,
				"rotation": g_rot,
				"scale": Vector2(g_scale * sx, g_scale * sy),
			})
	for child in template.get("children", []):
		if typeof(child) == TYPE_DICTIONARY:
			_expected_arm_draws(child as Dictionary, mirrored, g_pos, g_rot,
				g_scale, false, arm, hand_frame, out)


func _details_big_arms_ok(appearance: Dictionary, recorder: DrawRecorder,
		body_draw: Dictionary) -> bool:
	## Vérifie la chaîne complète du grand alien : dessins du niveau 30, tirage
	## RNG de _build_big_arms, puis un rendu synthétique des quatre variantes
	## (plusieurs paires, profondeur 3 d'enemyHand_1, ordre reflet/original) et
	## de son emprise dans la ligne.
	_big_arms_reason = "niveau 30 : chaîne, gabarit ou ordre"
	if not _arm_draws_match(appearance, recorder, body_draw):
		return false
	_big_arms_reason = "tirage RNG AS3"
	# Tirage AS3 de _build_big_arms : frame de main, variante rndElement dans
	# l'ordre de Data/objects.json, 1 à 4 paires, échelles et angles.
	var names := DataStore.object_names("alien_arm_")
	if names != ["alien_arm_3", "alien_arm_4", "alien_arm_1", "alien_arm_2"]:
		return false
	var probe := AS3Random.new(1234567)
	var build_rng := AS3Random.new(1234567)
	var expected_hand_frame := probe.g() % 2
	var expected_variant := str(names[int(float(probe.g()) / 117.0) % names.size()])
	var roll := probe.g() % 30
	var expected_count := int(1.4 + float(roll * roll) / 290.0)
	var expected_scale := 0.7 + (float(probe.g() % 200) / 199.0) * 0.3
	var expected_angle := -2.741592653589793 \
		+ (float(probe.g() % 200) / 199.0) * 1.9
	var expected_step := -expected_angle * (0.3 + (float(probe.g() % 200) / 199.0) * 0.5) \
		/ float(expected_count)
	probe.g()  # AlienPart.phaseShift
	var built: Array = EnemyLevelConfig._build_big_arms(build_rng)
	if built.size() != expected_count:
		return false
	for arm_value in built:
		var arm: Dictionary = arm_value
		if str(arm.get("variant", "")) != expected_variant \
				or int(arm.get("handFrame", -1)) != expected_hand_frame \
				or not is_equal_approx(float(arm.get("angle", 0.0)), expected_angle) \
				or not is_equal_approx(float(arm.get("scale", 0.0)), expected_scale):
			return false
		expected_scale *= 0.79
		expected_angle += expected_step
	# Rendu synthétique : les quatre gabarits réels, quatre paires, profondeur 3.
	_big_arms_reason = "rendu synthétique 4 variantes (dont enemyHand_1)"
	var synthetic: Dictionary = appearance.duplicate()
	var synthetic_arms: Array = []
	var variants := ["alien_arm_1", "alien_arm_3", "alien_arm_4", "alien_arm_2"]
	var synthetic_angle := -2.6
	var synthetic_scale := 0.95
	for variant_value in variants:
		var variant := str(variant_value)
		var chain: Dictionary = EnemyLevelConfig._hand_chain(DataStore.get_object(variant))
		if chain.is_empty():
			return false
		chain["x"] = cos(synthetic_angle) * 20.0
		chain["y"] = sin(synthetic_angle) * 20.0
		chain["r"] = synthetic_angle
		chain["scale"] = synthetic_scale
		synthetic_arms.append({"angle": synthetic_angle, "scale": synthetic_scale,
			"variant": variant, "handFrame": 0, "chain": chain})
		synthetic_scale *= 0.79
		synthetic_angle += 0.25
	synthetic["arms"] = synthetic_arms
	var synthetic_recorder := DrawRecorder.new()
	var row_y := DETAILS_GEOMETRY.ROW_FIRST_Y + 2.0 * DETAILS_GEOMETRY.ROW_STEP
	DETAILS_SKIN._draw_alien_body(synthetic_recorder, {"appearance": synthetic}, row_y)
	if synthetic_recorder.draws.is_empty():
		return false
	var synthetic_body: Dictionary = synthetic_recorder.draws[
		synthetic_recorder.draws.size() - 1]
	if not _arm_draws_match(synthetic, synthetic_recorder, synthetic_body):
		return false
	_big_arms_reason = "emprise du rendu synthétique"
	var top := INF
	var bottom := -INF
	var left := INF
	var right := -INF
	for draw_value in synthetic_recorder.draws:
		var bounds := _drawn_bounds(draw_value as Dictionary)
		if bounds.size.x <= 0.0 or bounds.size.y <= 0.0:
			continue
		top = minf(top, bounds.position.y)
		bottom = maxf(bottom, bounds.end.y)
		left = minf(left, bounds.position.x)
		right = maxf(right, bounds.end.x)
	if bottom - top > DETAILS_GEOMETRY.ROW_BODY_MAX_HEIGHT + 0.05 \
			or left < DETAILS_GEOMETRY.PANEL_RECT.position.x \
			or right > DETAILS_GEOMETRY.PANEL_RECT.end.x \
				- DETAILS_GEOMETRY.ROW_BODY_RIGHT_MARGIN + 0.05:
		return false
	_big_arms_reason = ""
	return true


func _format_placeholders(value: String) -> String:
	var regex := RegEx.new()
	regex.compile("%(%|0?[0-9]*[dsf])")
	var parts: Array = []
	for result in regex.search_all(value):
		parts.append(result.get_string())
	return "|".join(parts)


func _audit_detail(errors: Array) -> String:
	var parts: Array = []
	for index in range(mini(errors.size(), 6)):
		parts.append(str(errors[index]))
	if errors.size() > 6:
		parts.append("… (+%d)" % (errors.size() - 6))
	return " | ".join(parts)


func _audit_new(label: String, clip_rect: Rect2 = AUDIT_SCREEN_RECT,
		check_bounds: bool = true):
	var canvas = LAYOUT_AUDIT.new(label)
	canvas.clip_rect = clip_rect
	canvas.check_bounds = check_bounds
	return canvas


func _audit_history_state() -> ShipState:
	## État d'audit des records avec un historique couvrant les neuf types
	## d'opérations et les quatre devises (deux pages de sept entrées).
	var state := _audit_state()
	state.crystals = 55
	state.crystals_r = 4
	state.crystals_g = 1
	state.crystals_b = 3
	state.economy_seq = 11
	state.economy_history = [
		{"seq": 1, "kind": "buy", "currency": "crystal", "amount": -10,
			"balance": 80, "detail": {"type": 10, "level": 1}},
		{"seq": 2, "kind": "sell", "currency": "crystal", "amount": 4,
			"balance": 84, "detail": {"type": 10, "level": 1}},
		{"seq": 3, "kind": "upgrade", "currency": "crystal", "amount": -80,
			"balance": 4, "detail": {"level": 2}},
		{"seq": 4, "kind": "craft", "currency": "R", "amount": -1,
			"balance": 2, "detail": {"level": 2}},
		{"seq": 5, "kind": "craft", "currency": "G", "amount": -2,
			"balance": 1, "detail": {"level": 2}},
		{"seq": 6, "kind": "craft", "currency": "B", "amount": -1,
			"balance": 3, "detail": {"level": 2}},
		{"seq": 7, "kind": "reward", "currency": "crystal", "amount": 25,
			"balance": 29, "detail": {"level": 3}},
		{"seq": 8, "kind": "farm", "currency": "crystal", "amount": 14,
			"balance": 43, "detail": {"wave": 4}},
		{"seq": 9, "kind": "daily", "currency": "crystal", "amount": 10,
			"balance": 53, "detail": {"wave": 2}},
		{"seq": 10, "kind": "gather", "currency": "R", "amount": 2,
			"balance": 4, "detail": {}},
		{"seq": 11, "kind": "loot", "currency": "crystal", "amount": 2,
			"balance": 55, "detail": {}},
	]
	return state


func _audit_state() -> ShipState:
	var state := ShipState.create_default()
	state.crystals = 1234
	state.score = 123456
	state.max_completed_level = 12
	state.tries = 345
	state.ship_level = 12
	state.farm_runs = 12
	state.farm_best_wave = 34
	state.farm_best_combo = 9
	state.farm_total_crystals = 56789
	return state
