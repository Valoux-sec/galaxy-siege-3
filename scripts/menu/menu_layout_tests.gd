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


func _test_wide_screens() -> void:
	## Mobile 20:9 : tous les écrans hors partie étendent leur largeur logique
	## sans étirement, et leurs commandes restent dans le cadre.
	_start("écrans 20:9")
	STAGE_LAYOUT.force_fill_width = true
	var state := ShipState.create_default()
	var expected := Vector2(2400.0 / 2.25, 480.0)
	var extra := expected.x - App.STAGE_SIZE.x
	var gutter := extra * 0.5
	for route in ["main_menu", "winroom", "settings", "shop", "map", "craft",
			"trophies", "records", "details"]:
		var screen := _instantiate(route, state)
		if screen == null:
			_check("écran 20:9 construit : %s" % route, false)
			continue
		screen.set_anchors_preset(Control.PRESET_TOP_LEFT)
		screen.size = Vector2(2400, 1080)
		screen.call("_layout_stage")
		var stage: Control = screen.get("_stage")
		var logical: Vector2 = screen.get("_stage_logical_size")
		var overlay: Control = screen.get("overlay")
		_check("%s 20:9 : stage étendu sans étirement" % route,
			stage != null and is_equal_approx(logical.x, expected.x)
			and is_equal_approx(logical.y, 480.0)
			and stage.scale.is_equal_approx(Vector2.ONE * 2.25)
			and is_equal_approx(stage.size.x, expected.x),
			"%s / %s / %s" % [logical,
				stage.scale if stage != null else Vector2.ZERO,
				stage.size if stage != null else Vector2.ZERO])
		_check("%s 20:9 : overlay à la largeur logique" % route,
			overlay != null and is_equal_approx(overlay.size.x, expected.x)
			and overlay.scale.is_equal_approx(Vector2.ONE),
			"%s / %s" % [overlay.size if overlay != null else Vector2.ZERO,
				overlay.scale if overlay != null else Vector2.ZERO])
		var base_view: Control = screen.get("_base_view")
		if base_view != null:
			var base_stage: Vector2 = base_view.get("stage_size")
			_check("%s 20:9 : décor étendu" % route,
				base_stage.is_equal_approx(logical), str(base_stage))
		match route:
			"main_menu":
				var cont: Rect2 = overlay.call("_rect_for", "continue")
				var records: Rect2 = overlay.call("_rect_for", "records")
				_check("menu 20:9 : commandes regroupées sous le titre",
					cont.end.x < logical.x * 0.45 and cont.position.x >= 48.0
					and is_equal_approx(records.end.x, cont.end.x) and records.position.y > cont.end.y
					and str(overlay.call("_key_at", cont.get_center())) == "continue"
					and str(overlay.call("_key_at", records.get_center())) == "records",
					"%s / %s" % [cont, records])
			"winroom":
				var close: Rect2 = WinRoomOverlay.CLOSE_RECT
				_check("victoire 20:9 : croix au bord droit, textes sur le décor",
					close.end.x <= logical.x - 4.0 and close.position.x > 820.0
						and is_equal_approx(float(overlay.get("text_x")), extra * 0.5),
					"%s / %s" % [close, overlay.get("text_x")])
			"settings":
				var cont: Rect2 = SettingsOverlay.CONT_RECT
				var lang: Rect2 = SettingsOverlay.LANG_RECT
				var base_lang: Rect2 = overlay.get("_base_lang_rect")
				_check("réglages 20:9 : Continuer à droite, rangée décalée",
					cont.end.x <= logical.x - 4.0 and cont.position.x > 820.0
					and is_equal_approx(lang.position.x, base_lang.position.x + gutter)
					and str(overlay.call("_key_at", cont.get_center())) == "continue"
					and str(overlay.call("_key_at", lang.get_center())) == "lang",
					"%s / %s" % [cont, lang])
			"shop":
				var close: Rect2 = ShopOverlay.CLOSE_RECT
				var view: Rect2 = ShopOverlay.SHOP_VIEW_RECT
				var trash: Rect2 = ShopOverlay.TRASH_RECT
				var inventory: Rect2 = ShopOverlay.INVENTORY_RECT
				var base_view_rect: Rect2 = overlay.get("_base_shop_view_rect")
				var base_trash: Rect2 = overlay.get("_base_trash_rect")
				var item_rect: Rect2 = overlay.call("_item_rect", 0)
				var slot_rect: Rect2 = overlay.call("_inventory_slot_rect", 0)
				var shifts: Dictionary = base_view.get("node_shifts") if base_view != null else {}
				var hidden_names: PackedStringArray = base_view.get("hidden_names") \
					if base_view != null else PackedStringArray()
				var bottom := SHOP_GEOMETRY.bottom_offset(logical.x)
				var wide_inventory := SHOP_GEOMETRY.wide_inventory_rect(logical.x)
				var shop_offset_x := float(overlay.get("shop_offset").x)
				var panel_left := SHOP_GEOMETRY.MODULE_PANEL_RECT.position.x + bottom
				var sell_right := SHOP_GEOMETRY.SELL_FRAME_LEFT + SHOP_GEOMETRY.SELL_SHIFT \
					+ SHOP_GEOMETRY.SELL_FRAME_WIDTH + bottom
				var card_size: Vector2 = overlay.get("card_size")
				var column_step := float(overlay.get("column_step"))
				var grid_left := float(overlay.get("grid_left"))
				var columns := int(overlay.get("columns"))
				var track: Rect2 = ShopOverlay.SCROLL_TRACK_RECT
				var cards_right := grid_left \
					+ float(columns - 1) * column_step + card_size.x
				var first_premium: Rect2 = overlay.call("_item_rect", 4)
				var sixth_premium: Rect2 = overlay.call("_item_rect", 9)
				var seventh_premium: Rect2 = overlay.call("_item_rect", 10)
				_check("boutique 20:9 : panneau cadré, grille et rangée centrées",
					close.end.x <= logical.x - 4.0 and close.position.x > 820.0
					and inventory.is_equal_approx(wide_inventory)
					and is_equal_approx(inventory.position.x, SHOP_GEOMETRY.SAFE_MARGIN)
					and is_equal_approx(inventory.position.y, SHOP_GEOMETRY.SAFE_MARGIN)
					and inventory.end.x > SHOP_GEOMETRY.inventory_rect().end.x
					and inventory.end.y <= logical.y - SHOP_GEOMETRY.SAFE_MARGIN + 0.01
					and hidden_names.has("defaultAcceptor")
					and is_equal_approx(view.position.x, base_view_rect.position.x + shop_offset_x)
					and is_equal_approx(view.position.x, panel_left)
					and is_equal_approx(view.end.x, sell_right)
					and is_equal_approx(view.size.x, sell_right - panel_left)
					and is_equal_approx(view.position.x - inventory.end.x,
						close.position.x - view.end.x)
					and is_equal_approx(trash.position.x, base_trash.position.x + bottom)
					and is_equal_approx(float(shifts.get("trash", 0.0)),
						SHOP_GEOMETRY.SELL_SHIFT + bottom)
					and not shifts.has("defaultAcceptor")
					and is_equal_approx(float(shifts.get("anim:4", 0.0)), extra)
					and is_equal_approx(float(shifts.get("anim:131", 0.0)), extra)
					and is_equal_approx(float(shifts.get("anim:203", 0.0)), extra)
					and is_equal_approx(card_size.x, SHOP_GEOMETRY.SHOP_WIDE_CARD_WIDTH)
					and is_equal_approx(card_size.y, SHOP_GEOMETRY.card_size().y)
					and is_equal_approx(grid_left, view.position.x)
					and columns == SHOP_GEOMETRY.SHOP_WIDE_COLUMNS
					and is_equal_approx(column_step, (view.size.x
						- SHOP_GEOMETRY.SHOP_WIDE_TRACK_STRIP - card_size.x)
						/ float(SHOP_GEOMETRY.SHOP_WIDE_COLUMNS - 1))
					and is_equal_approx(cards_right,
						view.end.x - SHOP_GEOMETRY.SHOP_WIDE_TRACK_STRIP)
					and is_equal_approx(sixth_premium.position.y,
						first_premium.position.y)
					and is_equal_approx(sixth_premium.position.x,
						grid_left + 5.0 * column_step)
					and sixth_premium.end.x <= view.end.x
						- SHOP_GEOMETRY.SHOP_WIDE_TRACK_STRIP + 0.01
					and seventh_premium.position.y > first_premium.position.y
					and is_equal_approx(track.position.x,
						view.end.x - SHOP_GEOMETRY.SHOP_WIDE_TRACK_OFFSET)
					and is_equal_approx(item_rect.position.x, view.position.x)
					and is_equal_approx(item_rect.size.x, SHOP_GEOMETRY.SHOP_WIDE_CARD_WIDTH)
					and int(overlay.call("_item_at", item_rect.get_center())) == 0
					and is_equal_approx(slot_rect.position.x, 26.0)
					and is_equal_approx(slot_rect.size.x, 54.0)
					and is_equal_approx(float(overlay.get("bottom_offset").x), bottom)
					and SHOP_GEOMETRY.MODULE_PANEL_RECT.end.x + 12.0
						<= SHOP_GEOMETRY.SELL_FRAME_LEFT + SHOP_GEOMETRY.SELL_SHIFT
					and is_equal_approx(panel_left - inventory.end.x, close.position.x - sell_right),
					"%s / %s / %s / %s / %s / %d col. / 6e %s / bas %.2f" % [close, view,
						trash, inventory, item_rect, columns, sixth_premium, bottom])
			"map":
				var cancel: Rect2 = MapOverlay.cancel_rect()
				var info: Rect2 = MapOverlay.info_rect()
				var nodes: Array = (overlay.get("model") as Dictionary).get("nodes", [])
				var node_hit := false
				if not nodes.is_empty():
					var node: Dictionary = nodes[0]
					var node_center := (Vector2(float(node["x"]), float(node["y"]))
						+ (overlay.get("view_offset") as Vector2)
						+ (overlay.get("center_offset") as Vector2))
					var hit: Dictionary = overlay.call("_node_at_point", node_center)
					node_hit = not hit.is_empty() \
						and int(hit.get("level", -1)) == int(node.get("level", -2))
				_check("carte 20:9 : Annuler à droite, Info centré",
					cancel.end.x <= logical.x - 4.0 and cancel.position.x > 820.0
					and is_equal_approx(info.get_center().x, logical.x * 0.5)
					and is_equal_approx((overlay.get("center_offset") as Vector2).x, gutter)
					and node_hit,
					"%s / %s" % [cancel, info])
			"craft":
				var back: Rect2 = CraftOverlay.back_rect()
				var preview: Vector2 = CraftOverlay.preview_position()
				var add: Rect2 = (CraftOverlay.add_rects() as Dictionary)["R"]
				var base_preview: Vector2 = overlay.get("_base_preview_position")
				var base_add: Rect2 = (overlay.get("_base_add_rects") as Dictionary)["R"]
				_check("atelier 20:9 : retour à droite, aperçu décalé",
					back.end.x <= logical.x - 4.0 and back.position.x > 820.0
					and is_equal_approx(preview.x, base_preview.x + gutter)
					and is_equal_approx(add.position.x, base_add.position.x + extra)
					and str(overlay.call("_hit_key", add.get_center())) == "add:R"
					and str(overlay.call("_hit_key", back.get_center())) == "back",
					"%s / %s / %s" % [back, preview, add])
			"trophies":
				var close: Rect2 = TrophyOverlay.CLOSE_RECT
				var right: Rect2 = TrophyOverlay.RIGHT_RECT
				var left: Rect2 = TrophyOverlay.LEFT_RECT
				var trophy_geometry := preload("res://scripts/menu/trophy_geometry.gd")
				var row_ok := true
				for entry in trophy_geometry.TROPHIES:
					var center: Vector2 = overlay.call("card_center", entry)
					if center.x - trophy_geometry.FRAME_HALF.x < 0.0 \
							or center.x + trophy_geometry.FRAME_HALF.x > logical.x:
						row_ok = false
				overlay.call("set_scroll", 218.0)
				row_ok = row_ok and is_equal_approx(float(overlay.get("scroll_x")), 0.0)
				var hidden: PackedStringArray = base_view.get("hidden_names") if base_view != null \
					else PackedStringArray()
				_check("trophées 20:9 : cinq cartes centrées, flèches masquées, croix ancrée",
					row_ok and hidden.has("scrollLeft") and hidden.has("scrollRight")
					and close.end.x <= logical.x - 4.0 and close.position.x > 820.0
					and right.end.x <= logical.x - 4.0 and right.position.x > 820.0
					and is_equal_approx(left.position.x, (overlay.get("_base_left_rect") as Rect2).position.x)
					and str(overlay.call("_key_at", close.get_center())) == "close"
					and str(overlay.call("_key_at", right.get_center())).is_empty()
					and str(overlay.call("_key_at", left.get_center())).is_empty(),
					"%s / %s / %s / %s" % [close, left, right, hidden])
			"records":
				var back: Rect2 = RecordsOverlay.BACK_RECT
				var close: Rect2 = RecordsOverlay.CLOSE_RECT
				var shifts: Dictionary = base_view.get("node_shifts") if base_view != null else {}
				var hidden_anims: PackedInt32Array = base_view.get("hidden_animations") \
					if base_view != null else PackedInt32Array()
				var records_geometry := preload("res://scripts/menu/records_geometry.gd")
				var recorder := DrawRecorder.new()
				var records_skin := preload("res://scripts/menu/records_skin.gd")
				records_skin.draw(recorder, state, "", logical)
				_check("records 20:9 : retour à gauche, croix décalée, boutons inertes masqués",
					back.position.x < 100.0 and back.end.x < 820.0
					and str(overlay.call("_key_at", back.get_center())) == "back"
					and is_equal_approx(float(shifts.get("close", 0.0)), extra)
					and is_equal_approx(close.position.x,
						records_geometry.close_rect().position.x + extra)
					and str(overlay.call("_key_at", close.get_center())) == "close"
					and hidden_anims.has(records_geometry.GPLAY_ANIMATION)
					and recorder.draws.is_empty(),
					"%s / %s / %s / %s" % [back, close, shifts, hidden_anims])
			"details":
				var icon: Rect2 = overlay.get("icon_rect")
				var back: Rect2 = overlay.get("back_rect")
				_check("détails 20:9 : icône à droite, libellé à gauche",
					icon.end.x <= logical.x - 4.0 and icon.position.x > 820.0
					and back.position.x < 100.0
					and str(overlay.call("_key_at", icon.get_center())) == "back"
					and str(overlay.call("_key_at", back.get_center())) == "back",
					"%s / %s" % [icon, back])
		_release(screen)
	_reset_wide_static_layouts()
	STAGE_LAYOUT.force_fill_width = false
	_end()


func _test_ultrawide_screens() -> void:
	## Mobile 21:9 (2520 x 1080) : même cadrage étendu sans étirement que 20:9,
	## largeur logique 1120, commandes ancrées aux bords réels du stage.
	_start("écrans 21:9")
	STAGE_LAYOUT.force_fill_width = true
	var state := ShipState.create_default()
	var expected := Vector2(2520.0 / 2.25, 480.0)
	var extra := expected.x - App.STAGE_SIZE.x
	var gutter := extra * 0.5
	for route in ["main_menu", "winroom", "settings", "shop", "map", "craft",
			"trophies", "records", "details"]:
		var screen := _instantiate(route, state)
		if screen == null:
			_check("écran 21:9 construit : %s" % route, false)
			continue
		screen.set_anchors_preset(Control.PRESET_TOP_LEFT)
		screen.size = Vector2(2520, 1080)
		screen.call("_layout_stage")
		var stage: Control = screen.get("_stage")
		var logical: Vector2 = screen.get("_stage_logical_size")
		var overlay: Control = screen.get("overlay")
		_check("%s 21:9 : stage étendu sans étirement" % route,
			stage != null and is_equal_approx(logical.x, expected.x)
			and is_equal_approx(logical.y, 480.0)
			and stage.scale.is_equal_approx(Vector2.ONE * 2.25)
			and is_equal_approx(stage.size.x, expected.x),
			"%s / %s / %s" % [logical,
				stage.scale if stage != null else Vector2.ZERO,
				stage.size if stage != null else Vector2.ZERO])
		_check("%s 21:9 : overlay à la largeur logique" % route,
			overlay != null and is_equal_approx(overlay.size.x, expected.x)
			and overlay.size.y <= 480.0 + 0.01
			and is_equal_approx(overlay.scale.x, overlay.scale.y),
			"%s / %s" % [overlay.size if overlay != null else Vector2.ZERO,
				overlay.scale if overlay != null else Vector2.ZERO])
		var base_view: Control = screen.get("_base_view")
		if base_view != null:
			var base_stage: Vector2 = base_view.get("stage_size")
			_check("%s 21:9 : décor étendu" % route,
				base_stage.is_equal_approx(logical), str(base_stage))
		if overlay == null:
			_release(screen)
			continue
		match route:
			"main_menu":
				var cont: Rect2 = overlay.call("_rect_for", "continue")
				var records: Rect2 = overlay.call("_rect_for", "records")
				_check("menu 21:9 : commandes regroupées sous le titre",
					cont.end.x < logical.x * 0.45 and cont.position.x >= 48.0
					and is_equal_approx(records.end.x, cont.end.x) and records.position.y > cont.end.y
					and str(overlay.call("_key_at", cont.get_center())) == "continue"
					and str(overlay.call("_key_at", records.get_center())) == "records",
					"%s / %s" % [cont, records])
			"settings":
				var cont: Rect2 = SettingsOverlay.CONT_RECT
				var export_rect: Rect2 = SettingsOverlay.EXPORT_RECT
				var import_rect: Rect2 = SettingsOverlay.IMPORT_RECT
				var base_export: Rect2 = overlay.get("_base_export_rect")
				var base_import: Rect2 = overlay.get("_base_import_rect")
				_check("réglages 21:9 : Continuer et échange de sauvegarde accessibles",
					cont.end.x <= logical.x - 4.0 and cont.position.x > 820.0
					and is_equal_approx(export_rect.position.x, base_export.position.x + gutter)
					and is_equal_approx(import_rect.position.x, base_import.position.x + gutter)
					and str(overlay.call("_key_at", cont.get_center())) == "continue"
					and str(overlay.call("_key_at", export_rect.get_center())) == "export"
					and str(overlay.call("_key_at", import_rect.get_center())) == "import",
					"%s / %s / %s" % [cont, export_rect, import_rect])
			"winroom":
				var close: Rect2 = WinRoomOverlay.CLOSE_RECT
				_check("victoire 21:9 : croix au bord droit, textes sur le décor",
					close.end.x <= logical.x - 4.0 and close.position.x > 820.0
						and is_equal_approx(float(overlay.get("text_x")), extra * 0.5),
					"%s / %s" % [close, overlay.get("text_x")])
			"shop":
				var close: Rect2 = ShopOverlay.CLOSE_RECT
				_check("boutique 21:9 : fermer ancré au bord droit",
					close.end.x <= logical.x - 4.0 and close.position.x > 820.0,
					str(close))
			"trophies":
				var close: Rect2 = TrophyOverlay.CLOSE_RECT
				_check("trophées 21:9 : croix ancrée au bord droit",
					close.end.x <= logical.x - 4.0 and close.position.x > 820.0
					and str(overlay.call("_key_at", close.get_center())) == "close",
					str(close))
			"records":
				var close: Rect2 = RecordsOverlay.CLOSE_RECT
				_check("records 21:9 : croix décalée et cliquable",
					is_equal_approx(close.position.x,
						preload("res://scripts/menu/records_geometry.gd").close_rect().position.x + extra)
					and str(overlay.call("_key_at", close.get_center())) == "close",
					str(close))
			"details":
				var icon: Rect2 = overlay.get("icon_rect")
				_check("détails 21:9 : icône au bord droit",
					icon.end.x <= logical.x - 4.0 and icon.position.x > 820.0
					and str(overlay.call("_key_at", icon.get_center())) == "back",
					str(icon))
		_release(screen)
	_reset_wide_static_layouts()
	STAGE_LAYOUT.force_fill_width = false
	_end()


func _test_android_safe_area_screens() -> void:
	## Repli Android : la scène de base (boutons, icônes, panneaux) doit suivre
	## exactement la transformation de l'overlay dans la zone sûre, sinon les
	## visuels restent sous l'encoche et ne correspondent plus aux clics.
	## Deux cadrages : 20:9 étendu (overlay à l'échelle 1) et 16:9 avec encoche
	## (overlay réduit et recentré dans la hauteur sûre).
	_start("écrans zone sûre Android")
	var state := ShipState.create_default()
	var configs := [
		{"label": "20:9", "viewport": Vector2(1600, 720),
			"safe": ANDROID_SAFE_AREA.control_rect(Vector2(1600, 720),
				Vector2(1600, 720), Rect2i(60, 0, 1480, 720), true)},
		{"label": "16:9", "viewport": Vector2(1920, 1080),
			"safe": ANDROID_SAFE_AREA.control_rect(Vector2(1920, 1080),
				Vector2(1920, 1080), Rect2i(80, 0, 1840, 1080), true)},
		{"label": "21:9", "viewport": Vector2(2520, 1080),
			"safe": ANDROID_SAFE_AREA.control_rect(Vector2(2520, 1080),
				Vector2(2520, 1080), Rect2i(120, 0, 2280, 1080), true)},
	]
	for config_value in configs:
		var config: Dictionary = config_value
		var format_label := str(config["label"])
		var viewport: Vector2 = config["viewport"]
		var safe: Rect2 = config["safe"]
		for route in ["main_menu", "winroom", "settings", "shop", "map", "craft",
				"trophies", "records", "details"]:
			var screen := _instantiate(route, state)
			if screen == null:
				_check("écran zone sûre construit : %s" % route, false)
				continue
			screen.set_anchors_preset(Control.PRESET_TOP_LEFT)
			screen.size = viewport
			screen.set("_forced_safe_local", safe)
			screen.call("_layout_stage")
			var stage: Control = screen.get("_stage")
			var logical: Vector2 = screen.get("_stage_logical_size")
			var overlay: Control = screen.get("overlay")
			var overlay_frame := Rect2(overlay.position,
				overlay.size * overlay.scale)
			var screen_frame := Rect2(
				stage.position + overlay.position * stage.scale,
				overlay.size * overlay.scale * stage.scale)
			var safe_ok: bool = safe.grow(0.5).encloses(screen_frame) \
				and overlay_frame.end.x <= logical.x + 0.01
			var safe_detail := ""
			if route == "shop":
				var base_early: Control = screen.get("_base_view")
				var hidden_early: PackedStringArray = base_early.get("hidden_names") \
					if base_early != null else PackedStringArray()
				var overlay_logical: Vector2 = screen.get("_overlay_logical_size")
				var inventory: Rect2 = ShopOverlay.INVENTORY_RECT
				var wide := SHOP_GEOMETRY.is_wide_layout(overlay_logical.x)
				# Sur mobile, le HUD cadré remplace le panneau du décor dans les
				# deux formats : large en 20:9, compact en 16:9 ou grande encoche.
				var framed_margin := SHOP_GEOMETRY.SAFE_MARGIN \
					if wide else SHOP_GEOMETRY.INVENTORY_COMPACT_RECT.position.x
				var expected_inventory := SHOP_GEOMETRY.wide_inventory_rect(overlay_logical.x) \
					if wide else SHOP_GEOMETRY.INVENTORY_COMPACT_RECT
				safe_ok = safe_ok \
					and inventory.is_equal_approx(expected_inventory) \
					and inventory.position.x >= framed_margin - 0.01 \
					and inventory.position.y >= framed_margin - 0.01 \
					and inventory.end.x <= overlay_logical.x - framed_margin + 0.01 \
					and inventory.end.y <= overlay_logical.y - framed_margin + 0.01 \
					and hidden_early.has("defaultAcceptor")
				safe_detail = " / inventaire %s / large=%s" % [inventory, str(wide)]
			_check("%s %s zone sûre : overlay replié dans la zone sûre" % [route, format_label],
				safe_ok,
				"%s / %s / %s%s" % [safe, screen_frame, overlay_frame, safe_detail])
			if format_label == "16:9":
				var folded_frame := Rect2(
					stage.position + overlay.position * stage.scale,
					overlay.size * overlay.scale * stage.scale)
				var centered := safe.grow(0.5).encloses(folded_frame) \
					and absf((folded_frame.position.x - safe.position.x)
						- (safe.end.x - folded_frame.end.x)) <= 1.0 \
					and absf((folded_frame.position.y - safe.position.y)
						- (safe.end.y - folded_frame.end.y)) <= 1.0
				_check("16:9 encoche : overlay réduit et centré",
					overlay.scale.x < 0.999
						and is_equal_approx(overlay.scale.x, overlay.scale.y)
						and centered,
					"%s / %s / %s" % [overlay.scale, folded_frame, safe])
			var base_view: Control = screen.get("_base_view")
			if base_view != null:
				var base_frame := Rect2(base_view.position,
					(base_view.get("stage_size") as Vector2) * base_view.scale)
				_check("%s %s zone sûre : base et overlay même transformation" % [route, format_label],
					base_frame.is_equal_approx(overlay_frame)
						and base_view.position.is_equal_approx(overlay.position)
						and base_view.scale.is_equal_approx(overlay.scale),
					"%s / %s / %s / %s" % [base_frame, overlay_frame,
						base_view.position, base_view.scale])
				var backdrop: Control = screen.get("_background_view")
				_check("%s %s zone sûre : fond plein stage derrière la base" % [route, format_label],
					backdrop != null and backdrop.position.is_zero_approx()
						and backdrop.scale.is_equal_approx(Vector2.ONE)
						and (backdrop.get("stage_size") as Vector2).is_equal_approx(logical)
						and backdrop.get_index() < base_view.get_index(),
					"%s / %s / %s" % [backdrop.position if backdrop != null else Vector2.INF,
						backdrop.scale if backdrop != null else Vector2.INF,
						backdrop.get("stage_size") if backdrop != null else Vector2.ZERO])
				_check("%s %s zone sûre : fond seul et décalages de remplissage copiés" % [route, format_label],
					backdrop != null and bool(backdrop.get("background_only"))
						and backdrop.get("fill_shifts") == base_view.get("fill_shifts"),
					"%s / %s" % [backdrop.get("background_only") if backdrop != null else false,
						backdrop.get("fill_shifts") if backdrop != null else {}])
				if route == "map" and backdrop != null:
					screen.call("_on_grid_shift_changed", Vector2(0.25, 0.5))
					var base_shifts: Dictionary = base_view.get("fill_shifts")
					var backdrop_shifts: Dictionary = backdrop.get("fill_shifts")
					_check("carte %s zone sûre : grille du fond décalée comme la base" % format_label,
						base_shifts.has(MAP_GEOMETRY.GRID_NODE)
							and backdrop_shifts.has(MAP_GEOMETRY.GRID_NODE)
							and (base_shifts[MAP_GEOMETRY.GRID_NODE] as Vector2).is_equal_approx(
								backdrop_shifts[MAP_GEOMETRY.GRID_NODE]),
						"%s / %s" % [base_shifts, backdrop_shifts])
				if route == "main_menu":
					var cont: Rect2 = overlay.call("_rect_for", "continue")
					var origin := MAIN_MENU_GEOMETRY.continue_rect().get_center()
					origin.x += maxf(0, (overlay.get("stage_size") as Vector2).x - App.STAGE_SIZE.x) * 0.14
					var icon_stage := overlay.position + origin * overlay.scale
					var icon_screen := stage.position + icon_stage * stage.scale
					var click_stage := overlay.position + cont.get_center() * overlay.scale
					var click_screen := stage.position + click_stage * stage.scale
					_check("menu %s zone sûre : icône Continuer alignée sur le clic" % format_label,
						icon_screen.distance_to(click_screen) < 0.05
							and str(overlay.call("_key_at", cont.get_center())) == "continue",
						"%s / %s / %s" % [icon_screen, click_screen, cont])
			else:
				var backdrop: Control = screen.get("_backdrop")
				_check("%s %s zone sûre : décor de fond plein stage" % [route, format_label],
					backdrop != null
						and (backdrop.get("stage_size") as Vector2).is_equal_approx(logical),
					"%s / %s" % [logical,
						backdrop.get("stage_size") if backdrop != null else Vector2.ZERO])
			screen.set("_forced_safe_local", Rect2())
			screen.call("_layout_stage")
			var restored_base := base_view == null or (base_view.position.is_zero_approx()
				and base_view.scale.is_equal_approx(Vector2.ONE)
				and (base_view.get("stage_size") as Vector2).is_equal_approx(logical))
			_check("%s %s sans encoche : base et overlay restaurés" % [route, format_label],
				restored_base and overlay.position.is_zero_approx()
					and overlay.scale.is_equal_approx(Vector2.ONE)
					and overlay.size.is_equal_approx(logical)
					and screen.get("_background_view") == null,
				"%s / %s / %s / %s" % [overlay.position, overlay.scale, overlay.size,
					screen.get("_background_view")])
			_release(screen)
	# Glissement tactile réel dans la boutique avec encoche : le doigt part
	# d'une case du HUD cadré et se pose sur VENDRE, via le routage GUI d'un
	# SubViewport (coordonnées écran, hit-testing compris). En 20:9 le HUD est
	# large ; en 16:9 l'overlay est réduit et centré, donc le HUD est compact.
	for config_value in configs:
		var config: Dictionary = config_value
		var format_label := str(config["label"])
		var touch_result := _touch_drag_inventory_to_sell(
			config["viewport"], config["safe"])
		var touch_label := "boutique %s encoche : glissement tactile inventaire → VENDRE" % format_label
		if format_label == "16:9":
			touch_label += " (HUD compact)"
		_check(touch_label, bool(touch_result.get("ok", false)),
			str(touch_result.get("detail", "")))
	_reset_wide_static_layouts()
	_end()


func _test_secondary_screens() -> void:
	## Réglages, boutique, carte, détails et records : chacun doit se
	## construire et exposer sa couche interactive. Ces écrans n'étaient pas
	## couverts, ce qui a laissé l'écran trophées disparaître sans alerte.
	_start("écrans secondaires")
	var state := ShipState.create_default()
	for route in ["settings", "shop", "map", "details", "records"]:
		var screen := _instantiate(route, state)
		_check("écran construit : %s" % route, screen != null)
		if screen == null:
			continue
		_check("couche interactive : %s" % route, screen.get("overlay") != null)
		_release(screen)
	# La langue se change dans les réglages (et dans le tutoriel).
	var settings_screen := _instantiate("settings", state)
	if settings_screen != null:
		var settings_overlay = settings_screen.get("overlay")
		if settings_overlay != null:
			var previous_language := Localizer.language
			var lang_center := SettingsOverlay.LANG_RECT.get_center()
			settings_overlay.call("_begin_press", lang_center)
			settings_overlay.call("_end_press", lang_center)
			_check("réglages : le bouton langue change la langue",
				Localizer.language != previous_language,
				"%s -> %s" % [previous_language, Localizer.language])
			Localizer._apply(previous_language, false)
		_release(settings_screen)
	# La flèche de retour a bougé de la scène d'origine vers le dessin HD :
	# vérifier que la flèche et le libellé restent tous deux cliquables.
	var details := _instantiate("details", state)
	if details != null:
		var overlay = details.get("overlay")
		if overlay != null:
			var fired := {"value": false}
			overlay.back_requested.connect(func() -> void: fired["value"] = true)
			var icon_hit: bool = overlay.call("_key_at",
				(overlay.get("icon_rect") as Rect2).get_center()) == "back"
			var label_hit: bool = overlay.call("_key_at",
				(overlay.get("label_rect") as Rect2).get_center()) == "back"
			overlay.set("_pressed_key", "back")
			overlay.call("_end_press",
				(overlay.get("label_rect") as Rect2).get_center())
			_check("details : flèche retour cliquable",
				icon_hit and label_hit and bool(fired["value"]))
			# L'aperçu éditeur doit ignorer la souris APRÈS son _ready : on le
			# construit par le vrai cycle add_child -> _ready -> filtre.
			var tree := Engine.get_main_loop() as SceneTree
			var preview_ignores_mouse := false
			if tree != null:
				var preview_host := Control.new()
				tree.root.add_child(preview_host)
				var preview_layout = DETAILS_HUD_LAYOUT.new()
				preview_host.add_child(preview_layout)
				preview_layout.call("_ensure_preview")
				var preview = preview_layout.get("_preview")
				preview_ignores_mouse = preview != null \
					and preview.mouse_filter == Control.MOUSE_FILTER_IGNORE
				preview_host.free()
			_check("details : aperçu éditeur ignore la souris après _ready",
				preview_ignores_mouse)
			# Le layout est éditable : le libellé doit suivre la flèche quand on
			# la déplace, pas rester à la position du JSON.
			var layout := details.get_node_or_null("detailsLayout")
			var back_node := layout.get_node_or_null("BACK_RECT") if layout != null else null
			var icon_node := layout.get_node_or_null("ICON_RECT") if layout != null else null
			var label_follows := false
			var skin_follows := false
			var reset_ok := false
			if back_node is Control and icon_node is Control:
				var back_control := back_node as Control
				var icon_control := icon_node as Control
				var original_back_position := back_control.position
				var original_icon_position := icon_control.position
				back_control.position += Vector2(40, -20)
				icon_control.position += Vector2(18, 12)
				overlay.call("sync_details_layout", layout)
				var moved_back: Rect2 = overlay.get("back_rect")
				var moved_icon: Rect2 = overlay.get("icon_rect")
				var moved_label: Rect2 = overlay.get("label_rect")
				var back_moved := moved_back != DETAILS_GEOMETRY.back_rect()
				var icon_moved := moved_icon != DETAILS_GEOMETRY.icon_rect()
				label_follows = moved_label \
					== DETAILS_GEOMETRY.back_label_rect(moved_back) \
					and moved_label != DETAILS_GEOMETRY.back_label_rect()
				# Le vrai _draw doit dessiner avec les rectangles synchronisés,
				# pas avec ceux du JSON.
				var recorder := DrawRecorder.new()
				var saved_details: Dictionary = overlay.get("details")
				var saved_hover = overlay.get("_hover_key")
				var saved_target = overlay.get("draw_target")
				overlay.set("details", {})
				overlay.set("_hover_key", "back")
				overlay.set("draw_target", recorder)
				overlay.call("_draw")
				overlay.set("draw_target", saved_target)
				overlay.set("details", saved_details)
				overlay.set("_hover_key", saved_hover)
				var icon_draw: Dictionary = recorder.draws[0] \
					if not recorder.draws.is_empty() else {}
				var halo: Dictionary = recorder.circles[0] \
					if not recorder.circles.is_empty() else {}
				var label_draw: Dictionary = recorder.strings[0] \
					if not recorder.strings.is_empty() else {}
				var single_button := recorder.draws.size() == 1 \
					and recorder.circles.size() == 1 \
					and recorder.strings.size() == 1
				var expected_label := Vector2(
					moved_back.position.x + DETAILS_GEOMETRY.LABEL_MARGIN_X,
					moved_back.position.y + DETAILS_GEOMETRY.LABEL_MARGIN_Y)
				skin_follows = back_moved and icon_moved and label_follows \
					and single_button \
					and icon_draw.get("position", Vector2.ZERO) == moved_icon.get_center() \
					and halo.get("center", Vector2.ZERO) == moved_icon.get_center() \
					and label_draw.get("position", Vector2.ZERO) == expected_label
				back_control.position = original_back_position
				icon_control.position = original_icon_position
				overlay.call("sync_details_layout", layout)
				overlay.call("sync_details_layout", null)
				reset_ok = overlay.get("back_rect") == DETAILS_GEOMETRY.back_rect() \
					and overlay.get("icon_rect") == DETAILS_GEOMETRY.icon_rect() \
					and overlay.get("label_rect") == DETAILS_GEOMETRY.back_label_rect()
				overlay.call("sync_details_layout", layout)
			_check("details : libellé et dessin suivent la flèche",
				label_follows and skin_follows)
			_check("details : zones réinitialisées sans layout", reset_ok)
		_release(details)
	# Fiche de planète : la carte doit ouvrir les données de PlanetDetails.as
	# pour la planète demandée, et non un panneau local.
	var fiche_state := ShipState.create_default()
	var fiche := _instantiate("details", fiche_state, {"levelX": 9, "levelY": 2})
	_check("details : fiche construite", fiche != null)
	if fiche != null:
		var data: Dictionary = fiche.get("details")
		var seed_value := 9 * 17 + 2 * 1825 + 266226
		_check("details : nom généré",
			str(data.get("name", "")) == MapModel.generate_name(seed_value),
			str(data.get("name", "")))
		_check("details : danger = niveau", int(data.get("danger", -1)) == 9)
		_check("details : vidéo du seed",
			str(data.get("video", "")) == "mov_%x.avi" % (seed_value & 0xFFFFFFFF),
			str(data.get("video", "")))
		_check("details : planète générée", int(data.get("planetFrame", -1)) >= 0
			and int(data.get("planetFrame", -1)) <= 7, str(data.get("planetFrame", -1)))
		var map := MapModel.build(fiche_state)
		var map_frame := -1
		for value in map.get("nodes", []):
			var node: Dictionary = value
			if int(node.get("level", -1)) == 9 and int(node.get("yLevel", -1)) == 2:
				map_frame = int(node.get("planetFrame", -1))
				break
		_check("details : frame = carte",
			int(data.get("planetFrame", -1)) == map_frame,
			"%d / %d" % [int(data.get("planetFrame", -1)), map_frame])
		var enemies: Array = data.get("enemies", [])
		var present := 0
		for key in ["small", "middle", "big"]:
			if bool((data.get("presence", {}) as Dictionary).get(key, false)):
				present += 1
		_check("details : un type par alien présent", enemies.size() == present,
			"%d / %d" % [enemies.size(), present])
		for value in enemies:
			var row: Dictionary = value
			_check("details : PV et dégâts de %s" % str(row.get("labelKey", "?")),
				int(row.get("hp", 0)) >= 1 and int(row.get("damage", 0)) >= 1,
				"PV %d, dégâts %d" % [int(row.get("hp", 0)), int(row.get("damage", 0))])
		var bodies_ok := not enemies.is_empty()
		var body_sizes: Array = []
		for value in enemies:
			var row: Dictionary = value
			var appearance: Dictionary = row.get("appearance", {})
			var texture := appearance.get("texture", null) as Texture2D
			if texture == null or texture.get_width() <= 0:
				bodies_ok = false
			else:
				body_sizes.append(int(appearance.get("size", 0)))
		_check("details : corps d'aliens générés", bodies_ok,
			str(body_sizes))
		var pilots_value := int(data.get("pilots", -1))
		var engineers_value := int(data.get("engineers", -1))
		_check("details : équipage réel",
			pilots_value == 1 and engineers_value == 0,
			"%d / %d" % [pilots_value, engineers_value])
		var empty_crew := DrawRecorder.new()
		DETAILS_SKIN._draw_crew(empty_crew, HangarAssets.font(),
			{"pilots": 0, "engineers": 0})
		var one_crew := DrawRecorder.new()
		DETAILS_SKIN._draw_crew(one_crew, HangarAssets.font(),
			{"pilots": 1, "engineers": 0})
		_check("details : équipage à zéro masqué",
			empty_crew.draws.is_empty() and one_crew.draws.size() == 1
			and one_crew.strings.size() == 1)
		var fiche_overlay = fiche.get("overlay")
		_check("details : fiche transmise au dessin",
			fiche_overlay != null
			and str(fiche_overlay.get("details").get("name", "")) == str(data.get("name", "")))
		# PlanetDetails.onShow appelle bg.seed(SEED) : la nébuleuse doit suivre
		# la graine du niveau, et non un numéro d'image fixe. On vérifie la
		# texture réellement chargée, pas seulement un index recalculé : revenir
		# à `nebula_art(8)` dans `_make_nebula_texture` doit faire échouer.
		var backdrop = fiche.get("_backdrop")
		var expected_nebula := HangarAssets.nebula_index(seed_value)
		var got_seed := -1
		var got_nebula := -1
		var first_texture: Texture2D = null
		if backdrop != null:
			got_seed = int(backdrop.get("seed_value"))
			got_nebula = int(backdrop.call("current_nebula_index"))
			first_texture = backdrop.get("_nebula_texture") as Texture2D
		_check("details : nébuleuse liée à la graine",
			got_seed == seed_value and got_nebula == expected_nebula
			and first_texture != null,
			"%d / %d" % [got_seed, got_nebula])
		var same := _instantiate("details", fiche_state, {"levelX": 9, "levelY": 2})
		var same_backdrop = same.get("_backdrop") if same != null else null
		var same_texture: Texture2D = null
		var same_seed := -1
		var same_nebula := -1
		if same_backdrop != null:
			same_texture = same_backdrop.get("_nebula_texture") as Texture2D
			same_seed = int(same_backdrop.get("seed_value"))
			same_nebula = int(same_backdrop.call("current_nebula_index"))
		var same_bytes := first_texture != null and same_texture != null \
			and first_texture.get_image().get_data() == same_texture.get_image().get_data()
		_check("details : même graine, même nébuleuse",
			same_backdrop != null and same_seed == seed_value
			and same_nebula == got_nebula and same_bytes,
			"%d / %d" % [same_seed, same_nebula])
		_release(same)
		_release(fiche)
		var other := _instantiate("details", fiche_state, {"levelX": 0, "levelY": 0})
		var other_nebula := -1
		var other_seed := MapModel.level_seed(0, 0)
		var expected_other := HangarAssets.nebula_index(other_seed)
		var other_backdrop = other.get("_backdrop") if other != null else null
		var other_texture: Texture2D = null
		if other_backdrop != null:
			other_nebula = int(other_backdrop.call("current_nebula_index"))
			other_texture = other_backdrop.get("_nebula_texture") as Texture2D
		var other_bytes := first_texture != null and other_texture != null \
			and first_texture.get_image().get_data() != other_texture.get_image().get_data()
		_check("details : nébuleuse varie avec la graine",
			other_backdrop != null and expected_other != expected_nebula
			and other_nebula == expected_other and other_bytes,
			"%d / %d" % [expected_nebula, other_nebula])
		_release(other)
	# Niveau 30 : les trois tailles, la palette d'archive et toutes les paires
	# de bras du grand alien sont exercées.
	var full := _instantiate("details", fiche_state, {"levelX": 30, "levelY": 0})
	_check("details : fiche niveau 30 construite", full != null)
	if full != null:
		var full_data: Dictionary = full.get("details")
		var full_sizes: Array = []
		var full_archive := true
		var big_arms := 0
		for value in full_data.get("enemies", []):
			var row30: Dictionary = value
			var app30: Dictionary = row30.get("appearance", {})
			full_sizes.append(int(app30.get("size", 0)))
			if not bool(app30.get("archive", false)):
				full_archive = false
			if int(app30.get("size", 0)) == 4:
				big_arms = (app30.get("arms", []) as Array).size()
		_check("details : tailles 2/3/4 au niveau 30", full_sizes == [2, 3, 4],
			str(full_sizes))
		_check("details : archive et bras du grand", full_archive
			and big_arms >= 1 and big_arms <= 4, str(big_arms))
		var archive_textures := {}
		for value in full_data.get("enemies", []):
			var row30: Dictionary = value
			var app30: Dictionary = row30.get("appearance", {})
			archive_textures[str(row30.get("size", ""))] = app30.get("texture", null)
		var levels := LevelManager.new()
		var normal := EnemyLevelConfig.new()
		var normal_ready := normal.configure(levels.load_level(30), EnemyDatabase.new())
		var archive_ok := normal_ready
		for key in ["small", "middle", "big"]:
			var archive_tex := archive_textures.get(key, null) as Texture2D
			var normal_tex := normal.appearance_for(key).get("texture", null) \
				as Texture2D if normal_ready else null
			if archive_tex == null or normal_tex == null \
					or archive_tex.get_image().get_data() \
						== normal_tex.get_image().get_data():
				archive_ok = false
		_check("details : palette d'archive", archive_ok,
			str(archive_textures.keys()))
		# Dessine réellement les trois lignes dans un enregistreur : l'échelle
		# du corps suit la taille de l'apparence (small 2, middle 3, big 4),
		# l'emprise réelle (corps + chaîne complète des bras) tient dans la
		# ligne sans chevaucher la suivante, et chaque pièce des bras reproduit
		# la chaîne enemyHand_* de Data/objects.json avec les transformations
		# AS3 (orbite 20, reflet, pièces 42/40, frame de main, ordre de rendu).
		var scale_expected := {
			"small": 2, "middle": 3, "big": 4,
		}
		var body_scales := {2: 1.0, 3: 0.7, 4: 0.9}
		var scales_ok := true
		var scales_detail: Array = []
		var big_draws := 0
		var big_arms_drawn := false
		var big_arms_detail := ""
		var previous_bottom := -INF
		for index in range((full_data.get("enemies", []) as Array).size()):
			var row30: Dictionary = (full_data.get("enemies", []) as Array)[index]
			var app30: Dictionary = row30.get("appearance", {})
			var size_key := str(row30.get("size", ""))
			var app_size := int(app30.get("size", 0))
			var recorder := DrawRecorder.new()
			DETAILS_SKIN._draw_alien_body(recorder, row30,
				DETAILS_GEOMETRY.ROW_FIRST_Y
				+ float(index) * DETAILS_GEOMETRY.ROW_STEP)
			# Le corps est le seul dessin pour petit/moyen ; pour le grand, il
			# est dessiné en dernier, après les bras (ordre d'alien_B).
			var body_draw: Dictionary = recorder.draws[recorder.draws.size() - 1] \
				if not recorder.draws.is_empty() else {}
			var body_scale := 0.0
			if not body_draw.is_empty():
				body_scale = (body_draw.get("scale", Vector2.ZERO) as Vector2).x
			var texture30 := app30.get("texture", null) as Texture2D
			var base_scale := float(body_scales.get(app_size, -1.0))
			# Emprise réelle de chaque dessin (emprise opaque du corps, pièces
			# des bras tournées) : elle doit tenir dans la ligne, sans empiéter
			# sur la précédente ni sortir de la marge droite du panneau.
			var row_top := INF
			var row_bottom := -INF
			var row_left := INF
			var row_right := -INF
			for draw_value in recorder.draws:
				var bounds := _drawn_bounds(draw_value as Dictionary)
				if bounds.size.x <= 0.0 or bounds.size.y <= 0.0:
					continue
				row_top = minf(row_top, bounds.position.y)
				row_bottom = maxf(row_bottom, bounds.end.y)
				row_left = minf(row_left, bounds.position.x)
				row_right = maxf(row_right, bounds.end.x)
			var fits_row := row_top > previous_bottom \
				and row_bottom - row_top \
					<= DETAILS_GEOMETRY.ROW_BODY_MAX_HEIGHT + 0.05 \
				and row_left >= DETAILS_GEOMETRY.PANEL_RECT.position.x \
				and row_right <= DETAILS_GEOMETRY.PANEL_RECT.end.x \
					- DETAILS_GEOMETRY.ROW_BODY_RIGHT_MARGIN + 0.05
			previous_bottom = row_bottom
			if app_size != int(scale_expected.get(size_key, -1)) \
					or body_scale <= 0.0 \
					or body_scale > base_scale + 0.001 \
					or body_draw.get("texture", null) != texture30 or not fits_row:
				scales_ok = false
			scales_detail.append("%s:%d/%.2f" % [size_key, app_size, body_scale])
			if size_key == "big":
				big_draws = recorder.draws.size()
				big_arms_drawn = _details_big_arms_ok(app30, recorder, body_draw)
				big_arms_detail = _big_arms_reason
		_check("details : échelle des corps par ligne", scales_ok,
			str(scales_detail))
		_check("details : bras du grand dessinés", big_arms_drawn,
			"%d dessins%s" % [big_draws,
				"" if big_arms_detail.is_empty() else " (%s)" % big_arms_detail])
		_release(full)
	# Les deux boutons verts du classement Google Play (anim 3) et le lecteur
	# `waiter` sont inertes dans la reconstruction : ils doivent être masqués
	# au lieu de rester cliquables sans effet.
	var records := preload("res://scripts/menu/records_geometry.gd")
	var records_screen := _instantiate("records", state)
	var backdrop: SceneView = null
	if records_screen != null:
		var views := records_screen.find_children("*", "SceneView", true, false)
		if not views.is_empty():
			backdrop = views[0] as SceneView
	var hidden_anims := PackedInt32Array()
	var hidden_names := PackedStringArray()
	if backdrop != null:
		hidden_anims = backdrop.get("hidden_animations")
		hidden_names = backdrop.get("hidden_names")
	_check("records : boutons verts et lecteur inertes masqués",
		hidden_anims.has(records.GPLAY_ANIMATION) and hidden_names.has("waiter"),
		"%s / %s" % [hidden_anims, hidden_names])
	if records_screen != null:
		_release(records_screen)
	_end()


func _test_records_history() -> void:
	_start("records : historique économique")
	var state := _audit_history_state()
	var screen := _instantiate("records", state)
	_check("records historique : écran construit", screen != null)
	if screen == null:
		_end()
		return
	var overlay = screen.get("overlay")
	var skin := preload("res://scripts/menu/records_skin.gd")
	var geometry := preload("res://scripts/menu/records_geometry.gd")
	var back_count := {"count": 0}
	overlay.back_requested.connect(func() -> void:
		back_count["count"] = int(back_count["count"]) + 1)
	var button_rect: Rect2 = overlay.call("_rect_for", "history")
	_check("records historique : bouton présent sans chevaucher Retour",
		button_rect.size == Vector2(144, 52)
		and not button_rect.intersects(RecordsOverlay.BACK_RECT)
		and str(overlay.call("_key_at", button_rect.get_center())) == "history")
	var history_label := DataStore.get_text("UI_HISTORY_BUTTON")
	_check("records historique : bouton encadré dessiné avec historique",
		_records_has_text(skin, state, history_label))
	var empty_screen := _instantiate("records", ShipState.create_default())
	var empty_overlay = empty_screen.get("overlay") if empty_screen != null else null
	_check("records historique : bouton masqué sans historique",
		empty_overlay != null
		and not _records_has_text(skin, ShipState.create_default(), history_label)
		and str(empty_overlay.call("_key_at",
			(empty_overlay.call("_rect_for", "history") as Rect2).get_center())).is_empty())
	_release(empty_screen)
	var totals: Dictionary = skin.history_crystal_totals(state)
	var page_zero: Array = skin.history_page_entries(state, 0)
	_check("records historique : résumé des gains et dépenses",
		int(totals.get("gained", 0)) == 55 and int(totals.get("spent", 0)) == 90
		and int(skin.history_page_count(state)) == 2 and page_zero.size() == 7
		and int((page_zero[0] as Dictionary).get("seq", 0)) == 11
		and str((page_zero[0] as Dictionary).get("kind", "")) == "loot",
		"%s / %d" % [str(totals), page_zero.size()])
	_check("records historique : libellés et montants formatés",
		skin.history_entry_text({"kind": "buy", "detail": {"type": 10, "level": 1}})
			== DataStore.get_text("UI_HISTORY_KIND_BUY") % ProgressRules.module_name(10, 1)
		and skin.history_entry_text({"kind": "gather", "detail": {}})
			== DataStore.get_text("UI_HISTORY_KIND_GATHER")
		and skin.history_amount_text({"currency": "crystal", "amount": -5}) == "-5"
		and skin.history_amount_text({"currency": "G", "amount": 2}) == "+2 G"
		and skin.history_balance_text({"currency": "B", "balance": 7})
			== DataStore.get_text("UI_HISTORY_COLOR_BALANCE") % ["B", 7])
	overlay.call("_begin_press", button_rect.get_center())
	overlay.call("_end_press", button_rect.get_center())
	_check("records historique : clic sur le bouton ouvre le panneau",
		bool(overlay.get("_history_open")) and int(overlay.get("_history_page")) == 0
		and int(back_count["count"]) == 0)
	var panel_rect: Rect2 = overlay.call("_rect_for", "history_panel")
	var history_close_rect: Rect2 = overlay.call("_rect_for", "history_close")
	var totals_top := panel_rect.position.y + geometry.HISTORY_TOTALS_OFFSET \
		- HangarAssets.font().get_ascent(geometry.HISTORY_ROW_SIZE)
	_check("records historique : panneau centré et solde sous CLOSE",
		panel_rect.size == Vector2(600, 344)
		and is_equal_approx(panel_rect.get_center().x, 410.0)
		and Rect2(0, 0, 820, 480).encloses(panel_rect)
		and totals_top >= history_close_rect.end.y + 4.0,
		"panneau %s, CLOSE %s, solde haut %.1f" % [panel_rect, history_close_rect, totals_top])
	var prev_rect: Rect2 = overlay.call("_rect_for", "history_prev")
	var next_rect: Rect2 = overlay.call("_rect_for", "history_next")
	_check("records historique : précédent inactif en première page",
		str(overlay.call("_key_at", prev_rect.get_center())).is_empty()
		and str(overlay.call("_key_at", next_rect.get_center())) == "history_next")
	overlay.call("_begin_press", next_rect.get_center())
	overlay.call("_end_press", next_rect.get_center())
	_check("records historique : clic suivant passe à la page 2",
		int(overlay.get("_history_page")) == 1
		and str(overlay.call("_key_at", next_rect.get_center())).is_empty()
		and str(overlay.call("_key_at", prev_rect.get_center())) == "history_prev")
	overlay.call("_begin_press", prev_rect.get_center())
	overlay.call("_end_press", prev_rect.get_center())
	_check("records historique : clic précédent revient en page 1",
		int(overlay.get("_history_page")) == 0)
	# Tactile : toucher Suivant puis fermer.
	var touch := InputEventScreenTouch.new()
	touch.index = 0
	touch.position = next_rect.get_center()
	touch.pressed = true
	overlay.call("_gui_input", touch)
	var touch_up := InputEventScreenTouch.new()
	touch_up.index = 0
	touch_up.position = next_rect.get_center()
	touch_up.pressed = false
	overlay.call("_gui_input", touch_up)
	_check("records historique : tactile suivant passe en page 2",
		int(overlay.get("_history_page")) == 1)
	var close_rect: Rect2 = overlay.call("_rect_for", "history_close")
	overlay.call("_begin_press", close_rect.get_center())
	overlay.call("_end_press", close_rect.get_center())
	_check("records historique : fermeture par le bouton sans quitter records",
		not bool(overlay.get("_history_open"))
		and int(back_count["count"]) == 0
		and str(overlay.get("_focus_key")) == "history")
	# Clavier : Tab vers Historique, Entrée ouvre, flèches et Entrée tournent.
	overlay.set("_focus_key", "back")
	overlay.set("_focus_visible", false)
	_check("records historique : Tab atteint le bouton Historique",
		overlay.call("_handle_key", _nav_key(KEY_TAB))
		and str(overlay.get("_focus_key")) == "history")
	_check("records historique : Entrée ouvre le panneau",
		overlay.call("_handle_key", _nav_key(KEY_ENTER))
		and bool(overlay.get("_history_open"))
		and str(overlay.get("_focus_key")) == "history_close")
	overlay.call("_handle_key", _nav_key(KEY_RIGHT))
	_check("records historique : flèche droite atteint Suivant",
		str(overlay.get("_focus_key")) == "history_next")
	overlay.call("_handle_key", _nav_key(KEY_ENTER))
	_check("records historique : Entrée sur Suivant change de page",
		int(overlay.get("_history_page")) == 1
		and str(overlay.get("_focus_key")) == "history_prev")
	overlay.call("_handle_key", _nav_key(KEY_PAGEUP))
	_check("records historique : Page précédente revient en page 1",
		int(overlay.get("_history_page")) == 0)
	_check("records historique : Échap ferme le panneau sans quitter",
		overlay.call("_handle_key", _nav_key(KEY_ESCAPE))
		and not bool(overlay.get("_history_open"))
		and int(back_count["count"]) == 0)
	# Manette : A ouvre, A sur Suivant tourne, B ferme le panneau.
	overlay.set("_focus_key", "history")
	overlay.set("_focus_visible", false)
	_check("records historique : manette A ouvre le panneau",
		overlay.call("_handle_joypad_button", JOY_BUTTON_A)
		and bool(overlay.get("_history_open")))
	overlay.call("_handle_joypad_button", JOY_BUTTON_DPAD_RIGHT)
	overlay.call("_handle_joypad_button", JOY_BUTTON_A)
	_check("records historique : manette A sur Suivant tourne la page",
		int(overlay.get("_history_page")) == 1)
	_check("records historique : manette B ferme le panneau",
		overlay.call("_handle_joypad_button", JOY_BUTTON_B)
		and not bool(overlay.get("_history_open"))
		and int(back_count["count"]) == 0)
	# Retour système : ferme d'abord le panneau, reste sur records.
	overlay.set("_focus_key", "history")
	overlay.call("_handle_key", _nav_key(KEY_ENTER))
	# Le mode rendu désactive handle_back : on repasse en mode jeu le temps
	# de vérifier que le retour système consomme d'abord le panneau.
	screen.set("_render_mode", false)
	var dismissed := bool(screen.call("handle_back"))
	screen.set("_render_mode", true)
	_check("records historique : retour système ferme le panneau d'abord",
		dismissed and not bool(overlay.get("_history_open"))
		and int(back_count["count"]) == 0)
	# Grand écran : panneau centré, bouton ancré à droite.
	var logical := Vector2(1120.0, 480.0)
	overlay.apply_stage_layout(logical)
	var wide_button: Rect2 = overlay.call("_rect_for", "history")
	var wide_panel: Rect2 = overlay.call("_rect_for", "history_panel")
	_check("records historique 21:9 : bouton à droite et panneau centré",
		is_equal_approx(wide_button.end.x, logical.x - 40.0)
		and is_equal_approx(wide_panel.get_center().x, logical.x * 0.5)
		and Rect2(Vector2.ZERO, logical).encloses(wide_panel))
	overlay.apply_stage_layout(Vector2(App.STAGE_SIZE))
	# Rendu du panneau : aucun texte hors cadre ni collision.
	overlay.call("_open_history")
	var canvas = _audit_new("records/historique-test")
	overlay.set("draw_target", canvas)
	overlay.call("_draw")
	overlay.set("draw_target", null)
	canvas.finalize()
	_check("records historique : panneau dessiné sans erreur de cadre",
		canvas.errors.is_empty() and not canvas.texts.is_empty(),
		_audit_detail(canvas.errors))
	_check("records historique : géométrie du panneau cohérente",
		geometry.history_button_rect() == geometry.history_button_rect(Vector2(820, 480))
		and geometry.history_panel_rect() == geometry.history_panel_rect(Vector2(820, 480)))
	_release(screen)
	_end()


func _test_legacy_user_data_migration() -> void:
	## Le renommage du projet change `user://` : les fichiers de l'ancien
	## dossier « Galaxy Siege 3 » doivent être copiés sans écraser l'existant.
	_start("migration du dossier utilisateur")
	var legacy_dir := ProjectSettings.globalize_path("user://reborn_migration_legacy_test")
	var target_dir := ProjectSettings.globalize_path("user://reborn_migration_target_test")
	for directory in [legacy_dir, target_dir]:
		_clear_test_directory(directory)
	DirAccess.make_dir_recursive_absolute(legacy_dir)
	DirAccess.make_dir_recursive_absolute(target_dir)
	var ship_text := "{\"saveVersion\":6,\"crystals\":42}\n"
	for file_name in ["galaxy_siege_ship.json", "galaxy_siege_ship.json.bak"]:
		var handle := FileAccess.open(legacy_dir.path_join(file_name), FileAccess.WRITE)
		if handle != null:
			handle.store_string(ship_text if file_name.ends_with(".json") else "ancien backup")
			handle.close()
	var locale_handle := FileAccess.open(target_dir.path_join("galaxy_siege_locale.json"),
		FileAccess.WRITE)
	if locale_handle != null:
		locale_handle.store_string("{\"language\":\"fr\"}\n")
		locale_handle.close()
	var summary: Dictionary = App.migrate_legacy_user_data(legacy_dir, target_dir)
	var ship_copy := target_dir.path_join("galaxy_siege_ship.json")
	var backup_copy := ship_copy + ".bak"
	var copied_ok := int(summary.get("copied", 0)) == 2 \
		and int(summary.get("skipped", 0)) == 0 and int(summary.get("failed", 0)) == 0 \
		and FileAccess.file_exists(ship_copy) \
		and FileAccess.get_file_as_string(ship_copy) == ship_text \
		and FileAccess.file_exists(backup_copy)
	var kept_ok := FileAccess.file_exists(target_dir.path_join("galaxy_siege_locale.json")) \
		and FileAccess.get_file_as_string(target_dir.path_join("galaxy_siege_locale.json")) \
			== "{\"language\":\"fr\"}\n"
	_check("migration : sauvegardes et .bak copiés sans écraser la langue existante",
		copied_ok and kept_ok, str(summary))
	var second: Dictionary = App.migrate_legacy_user_data(legacy_dir, target_dir)
	_check("migration : second lancement sans nouvelle copie",
		int(second.get("copied", 0)) == 0 and int(second.get("skipped", 0)) == 2
		and int(second.get("failed", 0)) == 0, str(second))
	var missing: Dictionary = App.migrate_legacy_user_data("", target_dir)
	_check("migration : dossier hérité absent sans erreur",
		int(missing.get("copied", 0)) == 0 and int(missing.get("failed", 0)) == 0,
		str(missing))
	_clear_test_directory(legacy_dir)
	_clear_test_directory(target_dir)
	_end()


func _test_settings_save_transfer() -> void:
	_start("réglages : export et import de sauvegarde")
	var dir := OS.get_temp_dir().path_join("gs3_settings_transfer_%d" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(dir)
	var save_path := dir.path_join("profile.json")
	var state := ShipState.create_default()
	state.crystals = 456
	state.crystals_g = 9
	var screen := _instantiate("settings", state,
		{"renderMode": false, "savePath": save_path})
	_check("réglages : écran d'échange créé",
		screen != null and screen.get("overlay") != null)
	if screen != null and screen.get("overlay") != null:
		var overlay = screen.get("overlay")
		var export_center: Vector2 = SettingsOverlay.EXPORT_RECT.get_center()
		overlay.call("_begin_press", export_center)
		overlay.call("_end_press", export_center)
		var exported_code := str(screen.get("last_export_code"))
		_check("réglages : Exporter produit un code avec empreinte SHA-256 et un message",
			exported_code.begins_with(ShipState.EXPORT_PREFIX)
			and str(overlay.get("status_message"))
				== DataStore.get_text("UI_SETTINGS_EXPORT_OK")
			and bool(overlay.get("status_ok")))
		state.crystals = 1
		var imported: Dictionary = screen.call("_apply_import_code", exported_code)
		_check("réglages : import restaure le profil et affiche le succès",
			bool(imported.get("ok", false)) and state.crystals == 456
			and state.crystals_g == 9
			and str(overlay.get("status_message"))
				== DataStore.get_text("UI_SETTINGS_IMPORT_OK")
			and bool(overlay.get("status_ok")))
		var file_state := ShipState.new(ModuleCatalog.new())
		_check("réglages : import écrit la sauvegarde cible",
			file_state.load_from_file(save_path) and file_state.crystals == 456)
		var refused: Dictionary = screen.call("_apply_import_code", "code-invalide")
		_check("réglages : import invalide affiche l'erreur sans mutation",
			not bool(refused.get("ok", true)) and state.crystals == 456
			and str(overlay.get("status_message"))
				== DataStore.get_text("UI_SETTINGS_IMPORT_ERR")
			and not bool(overlay.get("status_ok")))
		overlay.call("clear_status")
		_check("réglages : message d'état effaçable",
			str(overlay.get("status_message")).is_empty())
		# Un import valide demande d'abord confirmation : la progression
		# courante reste intacte tant que l'utilisateur n'a pas répondu oui.
		state.crystals = 7
		screen.call("_offer_import_code", exported_code)
		_check("réglages : import valide demande confirmation sans mutation",
			state.crystals == 7 and bool(overlay.get("show_confirm"))
			and str(overlay.get("confirm_mode")) == "import")
		var no_center: Vector2 = SettingsOverlay.CONFIRM_NO_RECT.get_center()
		overlay.call("_begin_press", no_center)
		overlay.call("_end_press", no_center)
		_check("réglages : refus de confirmation laisse la progression",
			state.crystals == 7 and not bool(overlay.get("show_confirm")))
		screen.call("_offer_import_code", exported_code)
		var yes_center: Vector2 = SettingsOverlay.CONFIRM_YES_RECT.get_center()
		overlay.call("_begin_press", yes_center)
		overlay.call("_end_press", yes_center)
		_check("réglages : confirmation applique l'import",
			state.crystals == 456 and state.crystals_g == 9
			and not bool(overlay.get("show_confirm"))
			and str(overlay.get("status_message"))
				== DataStore.get_text("UI_SETTINGS_IMPORT_OK"))
		var import_clicks := [0]
		var export_clicks := [0]
		overlay.import_requested.connect(func() -> void:
			import_clicks[0] = int(import_clicks[0]) + 1)
		overlay.export_requested.connect(func() -> void:
			export_clicks[0] = int(export_clicks[0]) + 1)
		var import_center: Vector2 = SettingsOverlay.IMPORT_RECT.get_center()
		overlay.call("_begin_press", import_center)
		overlay.call("_end_press", import_center)
		_check("réglages : presse-papiers vide refusé sans mutation",
			state.crystals == 456 and not bool(overlay.get("status_ok"))
			and str(overlay.get("status_message"))
				== DataStore.get_text("UI_SETTINGS_IMPORT_ERR"))
		overlay.call("_begin_press", export_center)
		overlay.call("_end_press", export_center)
		_check("réglages : boutons tactiles Exporter/Importer actifs",
			int(import_clicks[0]) == 1 and int(export_clicks[0]) == 1)
		_check("réglages : zones tactiles Exporter/Importer distinctes",
			str(overlay.call("_key_at", export_center)) == "export"
			and str(overlay.call("_key_at", import_center)) == "import")
		_release(screen)
	var dir_access := DirAccess.open(dir)
	if dir_access != null:
		for file_name in dir_access.get_files():
			dir_access.remove(file_name)
	DirAccess.remove_absolute(dir)
	_end()


func _test_localization() -> void:
	## Les libellés codés en dur de la boutique, des records, du panneau de
	## victoire et de la Faille vivent dans Data/ui_texts.json. Le test vérifie
	## que l'overlay est aligné sur DataStore, que les marqueurs de format sont
	## identiques dans les trois langues, que chaque clé déclarée est utilisée
	## et que la bascule EN/FR/RU change réellement le texte affiché.
	_start("localisation")
	var previous_language := Localizer.language
	Localizer._apply("default", false)
	var parsed: Variant = JSON.parse_string(
		FileAccess.get_file_as_string("res://Data/ui_texts.json"))
	var overlay: Dictionary = {}
	if typeof(parsed) == TYPE_DICTIONARY:
		overlay = parsed as Dictionary
	var entries := {"default": {}, "fr": {}, "ru": {}}
	for language in ["default", "fr", "ru"]:
		var value: Variant = overlay.get(language, null)
		if typeof(value) == TYPE_DICTIONARY:
			entries[language] = value as Dictionary
	var keys := DataStore.ui_text_keys()
	var key_set := {}
	for key in keys:
		key_set[str(key)] = true
	var keys_aligned := DataStore.loaded and not keys.is_empty()
	for language in ["default", "fr", "ru"]:
		var language_entries: Dictionary = entries[language]
		if language_entries.size() != key_set.size():
			keys_aligned = false
		for key in language_entries.keys():
			if not key_set.has(str(key)):
				keys_aligned = false
		for key in key_set.keys():
			if not language_entries.has(key):
				keys_aligned = false
	var sizes: Array = []
	for language in ["default", "fr", "ru"]:
		var language_entries: Dictionary = entries[language]
		sizes.append(language_entries.size())
	_check("textes UI : clés alignées sur l'overlay", keys_aligned,
		"%d clés DataStore, overlay %s" % [keys.size(), str(sizes)])
	var complete := true
	var markers_ok := true
	var details: Array = []
	var default_entries: Dictionary = entries["default"]
	for key in key_set.keys():
		var expected_markers := _format_placeholders(str(default_entries.get(key, "")))
		for language in ["default", "fr", "ru"]:
			var language_entries: Dictionary = entries[language]
			var value: Variant = language_entries.get(key, null)
			if typeof(value) != TYPE_STRING or str(value).is_empty():
				complete = false
				details.append("%s:%s vide" % [language, key])
				continue
			if _format_placeholders(str(value)) != expected_markers:
				markers_ok = false
				details.append("%s:%s marqueurs" % [language, key])
	_check("textes UI : traductions complètes et marqueurs alignés",
		complete and markers_ok, ", ".join(details.slice(0, 5)))
	var sources := [
		"res://scripts/autoload/data_store.gd",
		"res://scripts/menu/language_select_screen.gd",
		"res://scripts/menu/main_menu_screen.gd",
		"res://scripts/menu/details_skin.gd",
		"res://scripts/game/game_win_panel_layout.gd",
		"res://scripts/hangar/hangar_overlay.gd",
		"res://scripts/hangar/hangar_overlay_core.gd",
		"res://scripts/hangar/hangar_overlay_paint.gd",
		"res://scripts/ship/ship_stats.gd",
		"res://scripts/craft/craft_overlay.gd",
		"res://scripts/craft/craft_skin.gd",
		"res://scripts/shop/shop_overlay.gd",
		"res://scripts/shop/shop_overlay_core.gd",
		"res://scripts/shop/shop_skin.gd",
		"res://scripts/menu/records_geometry.gd",
		"res://scripts/menu/records_skin.gd",
		"res://scripts/settings/settings_geometry.gd",
		"res://scripts/settings/settings_overlay.gd",
		"res://scripts/settings/settings_skin.gd",
		"res://scripts/settings/settings_screen.gd",
		"res://scripts/menu/main_menu_geometry.gd",
		"res://scripts/menu/trophy_geometry.gd",
		"res://scripts/game/game_ui.gd",
		"res://scripts/game/game_hud_skin.gd",
		"res://scripts/game/game_win_skin.gd",
		"res://scripts/game/win_panel_model.gd",
		"res://scripts/game/game_screen.gd",
		"res://scripts/game/game_screen_core.gd",
		"res://scripts/game/game_screen_state.gd",
		"res://scripts/game/farm_alerts.gd",
		"res://scripts/game/farm_run.gd",
		"res://scripts/game/game_view.gd",
		"res://scripts/game/level_environment.gd",
		"res://scripts/game/wave_manager.gd",
		"res://scripts/game/farm_boss_attack.gd",
		"res://scripts/farm/farm_screen.gd",
	]
	var regex := RegEx.new()
	regex.compile("\"UI_[A-Z0-9_]+\"")
	var referenced := {}
	for path in sources:
		var source := FileAccess.get_file_as_string(path)
		for result in regex.search_all(source):
			var found := result.get_string()
			referenced[found.substr(1, found.length() - 2)] = true
	var unknown: Array = []
	var unreferenced: Array = []
	for key in referenced.keys():
		if not key_set.has(str(key)):
			unknown.append(str(key))
	for key in key_set.keys():
		if not referenced.has(key):
			unreferenced.append(str(key))
	_check("textes UI : toutes les clés appelées existent",
		unknown.is_empty() and unreferenced.is_empty(),
		"%d clés, inconnues : %s, non référencées : %s" % [
			referenced.size(), str(unknown), str(unreferenced)])
	var default_ok := DataStore.get_text("UI_SHOP_TITLE") == "SHOP" \
		and DataStore.get_text("UI_WIN_PICK") == "Choose an upgrade:" \
		and DataStore.get_text("UI_FARM_EXTRACT") == "EXTRACT" \
		and DataStore.get_text("UI_HISTORY_BUTTON") == "HISTORY" \
		and DataStore.get_text("UI_FARM_CLICK_AGAIN") == "CONFIRM AGAIN" \
		and DataStore.get_text("UI_FARM_CLICK_AGAIN") != DataStore.get_text("UI_FARM_CONFIRM")
	Localizer._apply("fr", false)
	var fr_ok := DataStore.get_text("UI_SHOP_TITLE") == "BOUTIQUE" \
		and DataStore.get_text("UI_WIN_PICK") == "Choisissez une amélioration :" \
		and DataStore.get_text("UI_FARM_EXTRACT") == "EXTRAIRE" \
		and DataStore.get_text("UI_HISTORY_BUTTON") == "HISTORIQUE" \
		and DataStore.get_text("UI_FARM_CLICK_AGAIN") == "CONFIRMER À NOUVEAU" \
		and DataStore.get_text("UI_FARM_CLICK_AGAIN") != DataStore.get_text("UI_FARM_CONFIRM")
	Localizer._apply("ru", false)
	var ru_title := DataStore.get_text("UI_SHOP_TITLE")
	var ru_ok := ru_title != "SHOP" and ru_title != "" \
		and DataStore.get_text("UI_WIN_PICK") != "Choose an upgrade:" \
		and DataStore.get_text("UI_RECORDS_SCORE").contains("%d") \
		and DataStore.get_text("UI_HISTORY_BUTTON") == "ИСТОРИЯ" \
		and DataStore.get_text("UI_FARM_CLICK_AGAIN") == "ПОДТВЕРДИТЬ ЕЩЁ РАЗ" \
		and DataStore.get_text("UI_FARM_CLICK_AGAIN") != DataStore.get_text("UI_FARM_CONFIRM")
	Localizer._apply(previous_language, false)
	_check("localisation : textes par défaut en anglais", default_ok)
	_check("localisation : textes en français", fr_ok)
	_check("localisation : textes en russe", ru_ok)
	var restored_title := DataStore.get_text("UI_SHOP_TITLE")
	var expected_restored := DataStore.get_text("UI_SHOP_TITLE", previous_language) \
		if previous_language != "default" else "SHOP"
	_check("localisation : langue restaurée",
		Localizer.language == previous_language
		and restored_title == expected_restored)
	_end()
