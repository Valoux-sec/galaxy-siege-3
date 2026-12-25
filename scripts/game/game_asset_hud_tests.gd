extends "res://scripts/game/game_combat_tests.gd"
## Ressources graphiques de partie : HUD, modules, effets et helpers d'image.
## Découpé de l'ancien `_test_assets` ; chaque appel `_check` reste dans le
## même cas, dans le même ordre.


func _check_game_hud_assets() -> void:
	var required := [26, 32, 50, 82, 84, 100, 117, 118]
	for texture_id in required:
		var texture := HangarAssets.texture(int(texture_id))
		_check("texture %d" % texture_id, texture != null)
	# Les quatre éléments du HUD passent par leurs vraies fonctions de dessin
	# (contrôleur réel), enregistrées sans rendu : rectangles et polygones à
	# coins vifs, aucune texture de HUD, aucun cercle ni arc.
	var hud_controller := _controller(ShipState.create_demo(catalog))
	var crystal_recorder := HudDrawRecorder.new()
	GAME_HUD_SKIN._draw_crystals(crystal_recorder, hud_controller)
	var crystal_rect := HUD_GEOMETRY.CRYSTAL_PANEL_RECT
	_check("compteur de cristaux à coins vifs",
		crystal_recorder.textures == 0 and crystal_recorder.circles == 0
		and crystal_recorder.arcs == 0 and crystal_recorder.polygons.size() >= 4
		and crystal_recorder.rects.size() >= 5
		and (crystal_recorder.rects[0]["rect"] as Rect2) == crystal_rect,
		"rects %d / polygones %d / textures %d" % [crystal_recorder.rects.size(),
			crystal_recorder.polygons.size(), crystal_recorder.textures])
	var crystal_expected := str(hud_controller.crystals_display())
	_check("compteur de cristaux : texte inchangé",
		crystal_recorder.strings.size() == 1
		and str(crystal_recorder.strings[0]["text"]) == crystal_expected
		and (crystal_recorder.strings[0]["position"] as Vector2).is_equal_approx(
			HUD_GEOMETRY.CRYSTAL_TEXT_POSITION)
		and is_equal_approx(float(crystal_recorder.strings[0]["width"]),
			HUD_GEOMETRY.CRYSTAL_TEXT_WIDTH)
		and int(crystal_recorder.strings[0]["alignment"]) == HORIZONTAL_ALIGNMENT_RIGHT
		and int(crystal_recorder.strings[0]["font_size"]) == HUD_GEOMETRY.CRYSTAL_TEXT_SIZE
		and (crystal_recorder.strings[0]["color"] as Color) == HUD_GEOMETRY.CRYSTAL_TEXT_COLOR,
		str(crystal_recorder.strings))
	_check("compteur de cristaux dans le coin droit",
		crystal_rect.position.x > 600.0 and crystal_rect.end.x <= App.STAGE_SIZE.x
		and crystal_rect.position.y >= 0.0 and crystal_rect.end.y <= 48.0
		and crystal_rect.has_point(HUD_GEOMETRY.CRYSTAL_ICON_POSITION)
		and crystal_rect.has_point(HUD_GEOMETRY.CRYSTAL_TEXT_POSITION),
		"%s" % crystal_rect)
	# La jauge de carburant passe aussi par `_draw_fuel` (ratio du vaisseau).
	var fuel_recorder := HudDrawRecorder.new()
	GAME_HUD_SKIN._draw_fuel(fuel_recorder, hud_controller, 0.0)
	_check("jauge de carburant à coins vifs",
		fuel_recorder.textures == 0 and fuel_recorder.circles == 0
		and fuel_recorder.arcs == 0 and fuel_recorder.rects.size() >= 12
		and fuel_recorder.polygons.is_empty(),
		"rects %d / textures %d" % [fuel_recorder.rects.size(), fuel_recorder.textures])
	var fuel_letters := ""
	for entry in fuel_recorder.strings:
		fuel_letters += str(entry["text"])
	_check("jauge de carburant : valeur initiale exacte et localisée",
		fuel_recorder.strings.size() == 2 and fuel_letters == DataStore.get_text(
			"UI_HANGAR_FUEL", "default") + "100%"
		and GAME_HUD_SKIN.shows_fuel_gauge(hud_controller), fuel_letters)
	var fuel_rect := HUD_GEOMETRY.fuel_reserve_rect()
	var fuel_window := HUD_GEOMETRY.fuel_reserve_window()
	var fuel_half := HUD_GEOMETRY.fuel_reserve_fill_rect(0.5)
	var fuel_full := HUD_GEOMETRY.fuel_reserve_fill_rect(1.0)
	var fuel_window_inset := HUD_GEOMETRY.fuel_reserve_inner_window()
	_check("carburant sous le solde, en dehors du champ central",
		fuel_rect.position.x == crystal_rect.position.x and fuel_rect.end.x == crystal_rect.end.x
		and fuel_rect.position.y > crystal_rect.end.y and fuel_rect.end.y <= 80
		and fuel_rect.size.y >= 32 and fuel_rect.size.x >= 120,
		str(fuel_rect))
	_check("fenêtre de carburant et affichage dans le cadre",
		fuel_rect.encloses(fuel_window) and fuel_rect.encloses(fuel_window_inset),
		"%s / %s" % [fuel_window, fuel_rect])
	_check("remplissage horizontal à mi-jauge, vide et plein avec saturation",
		is_equal_approx(fuel_half.size.x, fuel_window_inset.size.x * 0.5)
		and fuel_half.position == fuel_window_inset.position
		and fuel_full == fuel_window_inset
		and HUD_GEOMETRY.fuel_reserve_fill_rect(-0.2).size.x == 0
		and HUD_GEOMETRY.fuel_reserve_fill_rect(1.2) == fuel_full, str(fuel_half))
	var fuel_low_color := GAME_HUD_SKIN.fuel_reserve_fill_color(0.1, 0.0)
	var fuel_normal_color := GAME_HUD_SKIN.fuel_reserve_fill_color(0.5, 0.0)
	_check("carburant bas rouge, carburant normal ambre",
		fuel_low_color.r > 0.9 and fuel_low_color.g < 0.4
		and fuel_normal_color == HUD_GEOMETRY.FUEL_RESERVE_FILL_COLOR,
		"%s / %s" % [fuel_low_color, fuel_normal_color])
	# Bouton rouge d'extraction : icône de sortie vectorielle, sans cercle.
	var back_rect := HUD_GEOMETRY.back_rect()
	var back_recorder := HudDrawRecorder.new()
	GAME_HUD_SKIN._draw_back_button(back_recorder, Vector2(8, 8), false)
	var hover_recorder := HudDrawRecorder.new()
	GAME_HUD_SKIN._draw_back_button(hover_recorder, back_rect.get_center(), false)
	var press_recorder := HudDrawRecorder.new()
	GAME_HUD_SKIN._draw_back_button(press_recorder, back_rect.get_center(), true)
	var press_rect := GAME_HUD_SKIN.back_button_rect(back_rect, true)
	var back_icon := GAME_HUD_SKIN.back_icon_rect(back_rect)
	_check("bouton retour à coins vifs",
		back_recorder.textures == 0 and back_recorder.circles == 0
		and back_recorder.arcs == 0 and back_recorder.rects.size() >= 6
		and back_recorder.polygons.size() >= 1 and back_recorder.strings.is_empty()
		and hover_recorder.textures == 0 and hover_recorder.circles == 0
		and hover_recorder.rects.size() > back_recorder.rects.size()
		and press_recorder.textures == 0 and press_recorder.circles == 0
		and press_recorder.polygons.size() >= 1
		and back_rect.encloses(back_icon)
		and back_icon.get_center().is_equal_approx(back_rect.get_center())
		and back_rect.encloses(press_rect) and press_rect.encloses(back_icon)
		and press_rect.size.x < back_rect.size.x and press_rect.size.y < back_rect.size.y
		and press_rect.get_center().is_equal_approx(back_rect.get_center()),
		"rects %d / appui %s / icône %s" % [back_recorder.rects.size(),
			press_rect, back_icon])
	# Panneau de fin sans récompense : cadre, titre, stats et bouton OK réels.
	var win_controller := _controller(ShipState.create_demo(catalog))
	win_controller.state.level_number = 3
	win_controller.state.time_frames = 7540
	win_controller.state.reward_crystals = 25
	if not win_controller.state.win():
		win_controller.state.phase = GameState.Phase.WON
	if win_controller.ship.source_state != null:
		win_controller.ship.source_state.pending_reward = {"grabber": 2}
	var panel_geom = WIN_PANEL.defaults()
	var panel_frame: Rect2 = GAME_HUD_SKIN.end_panel_frame_rect(panel_geom)
	var end_ok_recorder := HudDrawRecorder.new()
	GAME_HUD_SKIN._draw_end_panel(end_ok_recorder, end_ok_recorder, win_controller,
		Vector2(8, 8), 0.0, [], "", null)
	var panel_border_ok := false
	for entry in end_ok_recorder.rects:
		if (entry["rect"] as Rect2) == panel_frame and not bool(entry["filled"]):
			panel_border_ok = true
	var cards_inside_frame: bool = panel_geom.slots.size() >= 2 \
		and panel_frame.encloses(panel_geom.slots[0]["button"] as Rect2) \
		and panel_frame.encloses(panel_geom.slots[1]["button"] as Rect2) \
		and panel_frame.encloses(panel_geom.ok) \
		and panel_frame == panel_geom.panel
	_check("bouton OK et panneau de fin à coins vifs",
		end_ok_recorder.textures == 0 and end_ok_recorder.circles == 0
		and end_ok_recorder.arcs == 0 and end_ok_recorder.polygons.size() >= 1
		and end_ok_recorder.strings.size() >= 5
		and end_ok_recorder.rects.size() >= 12
		and panel_border_ok and cards_inside_frame
		and HUD_GEOMETRY.WIN_END_FOOTER_HEIGHT <= panel_frame.size.y,
		"rects %d / polygones %d / cadre %s" % [end_ok_recorder.rects.size(),
			end_ok_recorder.polygons.size(), panel_frame])
	# Deux cartes d'amélioration : coches et icônes restent vectorielles, les
	# seules textures sont les aperçus de modules, dessinés sous transformation.
	var end_rewards_recorder := HudDrawRecorder.new()
	GAME_HUD_SKIN._draw_end_panel(end_rewards_recorder, end_rewards_recorder,
		win_controller, Vector2(8, 8), 0.0,
		[{"type": 10, "level": 2}, {"type": 30, "level": 1}], "", null,
		Vector2.ZERO, 0)
	_check("panneau de fin à deux récompenses à coins vifs",
		end_rewards_recorder.ui_textures == 0
		and end_rewards_recorder.circles == 0 and end_rewards_recorder.arcs == 0
		and end_rewards_recorder.polygons.size() >= 2
		and end_rewards_recorder.strings.size() >= 8
		and end_rewards_recorder.textures > 0,
		"rects %d / polygones %d / textures UI %d / modules %d" % [
			end_rewards_recorder.rects.size(), end_rewards_recorder.polygons.size(),
			end_rewards_recorder.ui_textures, end_rewards_recorder.textures])
	var layers := HangarAssets.module_layers(_catalog_state().get_ship_modules()[0], _catalog_state().get_ship_modules()[0].level)
	_check("couches de module", not layers.is_empty())


func _check_game_module_art() -> void:
	# `base.png` est la base personnalisée du dépôt ; elle doit remplacer le
	# sprite FFDec 52 x 50 sans changer la géométrie des modules.
	var base_texture := HangarAssets.texture(44)
	var base_image := base_texture.get_image() if base_texture != null else null
	var base_size := base_texture.get_size() if base_texture != null else Vector2.ZERO
	var original_base := Image.load_from_file(App.absolute_path(
		"res://assets/sprites/decompiled/DefineSprite_439_Module_base/1.png"))
	_check("base de module personnalisée", base_image != null
		and base_size.x > 52.0 and base_size.y > 50.0 and original_base != null
		and base_image.get_data() != original_base.get_data())
	_check("base dessinée à l'échelle du module",
		(base_size * HangarAssets.base_draw_scale()).is_equal_approx(Vector2(52, 50)),
		"%s × %s" % [base_size, HangarAssets.base_draw_scale()])
	# Le réservoir fourni garde son PNG source 1024 et une échelle de dessin ;
	# le SHIELD fourni est un PNG 1024 réduit à 50 px visibles ; le
	# PROTOSHIELD niveau 10 est généré et découpé à 52 x 50. Tous restent
	# cadrés sur la base, sans décalage.
	for kind in [VFX.SMALL_HIT, VFX.BIG_HIT,
			VFX.EXPLOSION_1, VFX.EXPLOSION_2]:
		var sheet := VFX.sheet(kind)
		var cell := VFX.cell_size(kind)
		_check("feuille VFX %s" % kind, sheet != null)
		_check("feuille VFX %s résidente" % kind,
			sheet != null and sheet == VFX.sheet(kind))
		if sheet != null:
			var rows := ceili(float(VFX.frame_count(kind))
				/ float(VFX.COLUMNS))
			_check("taille de la feuille VFX %s" % kind,
				sheet.get_size().is_equal_approx(
					Vector2(VFX.COLUMNS * cell.x, rows * cell.y)),
				"%s" % sheet.get_size())
			# Une cellule utile doit contenir des pixels opaques : une feuille
			# blanche ou vide ferait passer les contrôles de taille seuls.
			var image := sheet.get_image()
			var cell_image := image.get_region(
				Rect2i(VFX.frame_region(kind, 8)))
			_check("cellule VFX %s dessinée" % kind,
				cell_image.get_used_rect().size.x > 0
				and cell_image.get_used_rect().size.y > 0)
	for type_id in [5, 20, 40]:
		var high_module := catalog.make_module(type_id, 10)
		var high_layers := HangarAssets.module_layers(high_module, high_module.level)
		var content: Texture2D = null
		var content_offset := Vector2.ZERO
		var content_scale := Vector2.ONE
		var base: Texture2D = null
		var base_scale := Vector2.ONE
		if not high_layers.is_empty():
			base = (high_layers[0] as Dictionary).get("texture", null)
			base_scale = (high_layers[0] as Dictionary).get("scale", Vector2.ONE)
		if type_id == 5 and high_layers.size() > 3:
			# base, fond, liquide, art du réservoir, PV : l'art est la 4e couche.
			var fuel_layer := high_layers[3] as Dictionary
			content = fuel_layer.get("texture", null)
			content_offset = fuel_layer.get("offset", Vector2.ZERO)
			content_scale = fuel_layer.get("scale", Vector2.ONE)
		elif high_layers.size() > 1:
			var content_layer := high_layers[1] as Dictionary
			content = content_layer.get("texture", null)
			content_offset = content_layer.get("offset", Vector2.ZERO)
			content_scale = content_layer.get("scale", Vector2.ONE)
		var content_framed := false
		if content != null:
			if type_id == 5:
				var drawn := content.get_size() * content_scale
				# Échelle uniforme : l'art garde ses proportions et tient dans la
				# case, sans être étiré (les PNG fournis sont hauts et étroits).
				content_framed = maxi(content.get_width(), content.get_height()) > 256 \
					and drawn.x <= HangarAssets.FUEL_TANK_DRAW_SIZE.x + 0.01 \
					and drawn.y <= HangarAssets.FUEL_TANK_DRAW_SIZE.y + 0.01 \
					and is_equal_approx(content_scale.x, content_scale.y) \
					and content_scale.is_equal_approx(
						HangarAssets.fuel_tank_draw_scale(10))
			elif type_id == 20:
				content_framed = (content.get_size() * content_scale).is_equal_approx(
					Vector2.ONE * HangarAssets.SHIELD_DRAW_SIZE)
			else:
				# Type 40 : les PNG fournis sont en haute résolution, comme le
				# bouclier ; c'est la taille DESSINÉE qui doit faire 50 px.
				content_framed = (content.get_size() * content_scale).is_equal_approx(
					Vector2.ONE * HangarAssets.PROTOSHIELD_DRAW_SIZE)
		_check("module %d niveau 10 cadré dans la base" % type_id,
			content_framed and content_offset == Vector2.ZERO
			and base != null
			and base.get_size().is_equal_approx(Vector2(156, 150))
			and (base.get_size() * base_scale).is_equal_approx(Vector2(52, 50)),
			"%s @ %s / base %s × %s" % [
				content.get_size() if content != null else "aucune",
				content_offset, base.get_size() if base != null else "aucune",
				base_scale])
	# Le PNG source reste en haute résolution ; l'échelle de dessin et les
	# masques 256 doivent produire le même cadrage à tous les niveaux.
	var fuel_hd_ok := true
	var fuel_hd_detail := ""
	for level in range(1, HangarAssets.FUEL_TANK_LEVEL_MAX + 1):
		var fuel := HangarAssets.fuel_tank_art(level)
		var fuel_art: Texture2D = fuel.get("art", null)
		var fuel_fill: Texture2D = fuel.get("fill", null)
		var fuel_backdrop: Texture2D = fuel.get("backdrop", null)
		var fuel_scale: Vector2 = fuel.get("scale", Vector2.ONE)
		var fuel_mask_scale: Vector2 = fuel.get("mask_scale", fuel_scale)
		var fuel_drawn := fuel_art.get_size() * fuel_scale \
			if fuel_art != null else Vector2.ZERO
		var fuel_mask_drawn := fuel_fill.get_size() * fuel_mask_scale \
			if fuel_fill != null else Vector2.ZERO
		var level_ok := fuel_art != null and fuel_fill != null \
			and fuel_backdrop != null \
			and maxi(fuel_art.get_width(), fuel_art.get_height()) > 256 \
			and fuel_fill.get_size() == fuel_backdrop.get_size() \
			and maxi(fuel_fill.get_width(), fuel_fill.get_height()) \
				<= HangarAssets.FUEL_TANK_MASK_MAX_SIZE \
			and absf(fuel_mask_drawn.x - fuel_drawn.x) <= 0.05 \
			and absf(fuel_mask_drawn.y - fuel_drawn.y) <= 0.05 \
			and fuel_scale.x > 0.0 and fuel_scale.x < 1.0 \
			and is_equal_approx(fuel_scale.x, fuel_scale.y) \
			and fuel_drawn.x <= HangarAssets.FUEL_TANK_DRAW_SIZE.x + 0.01 \
			and fuel_drawn.y <= HangarAssets.FUEL_TANK_DRAW_SIZE.y + 0.01
		var fuel_module := catalog.make_module(5, level)
		var fuel_layers := HangarAssets.module_layers(fuel_module, level)
		var layers_ok := fuel_layers.size() == 5
		if layers_ok:
			layers_ok = ((fuel_layers[1] as Dictionary).get("scale", Vector2.ONE) \
				as Vector2).is_equal_approx(fuel_mask_scale) \
				and ((fuel_layers[2] as Dictionary).get("scale", Vector2.ONE) \
				as Vector2).is_equal_approx(fuel_mask_scale) \
				and ((fuel_layers[3] as Dictionary).get("scale", Vector2.ONE) \
				as Vector2).is_equal_approx(fuel_scale)
		level_ok = level_ok and layers_ok
		if level == HangarAssets.FUEL_TANK_LEVEL_MAX and fuel_fill != null:
			var fill_used := fuel_fill.get_image().get_used_rect()
			level_ok = level_ok and int(fuel.get("top", 0)) > 0 \
				and int(fuel.get("bottom", 0)) <= fuel_fill.get_height() \
				and fill_used.size.y > 0 \
				and fill_used.position.y >= int(fuel.get("top", 0)) \
				and fill_used.end.y <= int(fuel.get("bottom", 0))
		if not level_ok:
			fuel_hd_ok = false
			if fuel_hd_detail.is_empty():
				fuel_hd_detail = "niveau %d : %s × %s" % [level,
					fuel_art.get_size() if fuel_art != null else "aucun",
					fuel_scale]
	_check("réservoirs fournis : art HD et échelle de dessin", fuel_hd_ok,
		fuel_hd_detail)
	# Pince fournie du GRABBER : le PNG 886 x 1152 reste en haute résolution,
	# la couche de dessin le réduit à 50 px de haut et le câble suit.
	var grabber_closed := HangarAssets.grabber_art(true)
	var grabber_open := HangarAssets.grabber_art(false)
	var grabber_wire := HangarAssets.grabber_wire()
	var grabber_scale := HangarAssets.grabber_draw_scale()
	var grabber_drawn := Vector2.ZERO
	if grabber_closed != null:
		grabber_drawn = grabber_closed.get_size() * grabber_scale
	var grabber_ok := grabber_closed != null and grabber_open != null \
		and grabber_wire != null \
		and maxi(grabber_closed.get_width(), grabber_closed.get_height()) > 256 \
		and maxi(grabber_open.get_width(), grabber_open.get_height()) > 256 \
		and maxi(grabber_wire.get_width(), grabber_wire.get_height()) > 256 \
		and grabber_scale.x > 0.0 and grabber_scale.x < 1.0 \
		and grabber_drawn.x <= 52.0 and grabber_drawn.y <= 52.0 \
		and grabber_drawn.y >= 48.0
	if grabber_ok:
		var grabber_drone2 := HangarAssets.grabber_drone_art(2)
		var grabber_drone3 := HangarAssets.grabber_drone_art(3)
		var grabber_flame := HangarAssets.grabber_flame_art()
		var grabber_layers_ok := grabber_drone2 != null and grabber_drone3 != null \
			and grabber_flame != null \
			and grabber_drone2 != grabber_drone3 \
			and maxi(grabber_drone2.get_width(), grabber_drone2.get_height()) >= 256 \
			and maxi(grabber_drone3.get_width(), grabber_drone3.get_height()) >= 256 \
			and maxi(grabber_flame.get_width(), grabber_flame.get_height()) >= 256 \
			and HangarAssets.display_size(grabber_drone2).is_equal_approx(
				Vector2(HangarAssets.GRABBER_DRONE_TEXTURE_SIZE)) \
			and HangarAssets.display_size(grabber_drone3).is_equal_approx(
				Vector2(HangarAssets.GRABBER_DRONE_TEXTURE_SIZE)) \
			and HangarAssets.grabber_claw_scale(2).is_equal_approx(Vector2.ONE) \
			and HangarAssets.grabber_claw_scale(3).is_equal_approx(Vector2.ONE) \
			and HangarAssets.grabber_claw_scale(1).is_equal_approx(grabber_scale * 0.5) \
			and HangarAssets.display_size(grabber_drone2).x \
				* HangarAssets.grabber_claw_scale(2).x >= 30.0 \
			and not is_equal_approx(HangarAssets.grabber_flame_scale_x(0.0),
				HangarAssets.grabber_flame_scale_x(4.0)) \
			and not is_equal_approx(HangarAssets.grabber_flame_scale_x(0.0, 0.0),
				HangarAssets.grabber_flame_scale_x(0.0, 0.37))
		for level in range(1, 11):
			var grabber_layers := HangarAssets.module_layers(
				catalog.make_module(25, level), level)
			var expected_grabbers := 2 if level == 3 else 1
			var grabber_count := 0
			var flame_count := 0
			var offsets := HangarAssets.grabber_claw_offsets(level)
			for layer_index in range(grabber_layers.size()):
				var value: Variant = grabber_layers[layer_index]
				if typeof(value) != TYPE_DICTIONARY:
					continue
				var layer := value as Dictionary
				if bool(layer.get("grabber_flame", false)) \
						or (layer.get("texture", null) as Texture2D) == grabber_flame:
					# Aucune flamme statique : un drone au repos n'a pas de
					# flamme dans le hangar, la boutique, l'atelier ni le lab.
					flame_count += 1
					continue
				if not bool(layer.get("grabber", false)):
					continue
				grabber_count += 1
				# Seul le niveau 1 porte la pince fournie, réduite de moitié.
				# Les niveaux 2-3 portent leurs drones HD (un au niveau 2, deux
				# au niveau 3), les niveaux 4-10 leur aimant fourni.
				var level_art: Texture2D = grabber_closed
				var level_scale: Vector2 = grabber_scale
				var level_rotation := 0.0
				if level == 1:
					level_scale = grabber_scale * 0.5
				elif level == 2 or level == 3:
					level_art = HangarAssets.grabber_drone_art(level)
					level_scale = Vector2.ONE
					level_rotation = 0.0
				else:
					level_art = HangarAssets.magnet_art(level)
					level_scale = HangarAssets.magnet_draw_scale(level)
					level_rotation = 0.0
				var slot_offset := Vector2.ZERO
				var slot_value := int(layer.get("grabber_slot", -1))
				if slot_value >= 0 and slot_value < offsets.size():
					slot_offset = offsets[slot_value] as Vector2
				grabber_layers_ok = grabber_layers_ok \
					and (layer.get("texture", null) as Texture2D) == level_art \
					and (layer.get("scale", Vector2.ONE) as Vector2).is_equal_approx(
						level_scale) \
					and (layer.get("offset", Vector2.ZERO) as Vector2).is_equal_approx(
						slot_offset) \
					and is_equal_approx(float(layer.get("rotation", 0.0)),
						level_rotation)
			grabber_layers_ok = grabber_layers_ok \
				and grabber_count == expected_grabbers \
				and flame_count == 0 \
				and offsets.size() == expected_grabbers \
				and HangarAssets.grabber_uses_wire(level) == (level == 1) \
				and HangarAssets.grabber_extends(level) == (level <= 3) \
				and HangarAssets.grabber_uses_drone(level) == (level == 2 or level == 3)
			# Hangar, boutique, atelier et lab : `draw_layers` ne dessine
			# aucune flamme, même pour les drones 2-3 au repos.
			var rest_recorder := HudDrawRecorder.new()
			HangarAssets.draw_layers(rest_recorder, Vector2.ZERO, grabber_layers)
			var rest_flames := 0
			for placement in rest_recorder.placements:
				if (placement["texture"] as Texture2D) == grabber_flame:
					rest_flames += 1
			grabber_layers_ok = grabber_layers_ok and rest_flames == 0
		grabber_ok = grabber_ok and grabber_layers_ok
		var grabber_view: GameView = GameView.new()
		var closed_choice: Texture2D = grabber_view.call("_grabber_claw_texture",
			1, true)
		var open_choice: Texture2D = grabber_view.call("_grabber_claw_texture",
			1, false)
		var level2_choice: Texture2D = grabber_view.call("_grabber_claw_texture",
			2, false)
		var level3_choice: Texture2D = grabber_view.call("_grabber_claw_texture",
			3, true)
		var magnet_choice: Texture2D = grabber_view.call("_grabber_claw_texture",
			4, true)
		# La pince fournie n'appartient qu'au niveau 1 ; les niveaux 2-3 volent
		# avec leurs drones HD, et l'aimant (niveau 4+) reste fixe sur le
		# vaisseau : une seule couche statique, jamais redessinée au bout d'une tige.
		var grabber_mapping_ok := closed_choice == grabber_closed \
			and open_choice == grabber_open \
			and level2_choice == grabber_drone2 \
			and level3_choice == grabber_drone3 \
			and level2_choice != level3_choice \
			and magnet_choice == null \
			and HangarAssets.uses_magnet(4) \
			and HangarAssets.uses_magnet(20) \
			and not HangarAssets.grabber_extends(4)
		grabber_view.free()
		_check("grappins fournis : sélection ouverte/fermée en jeu",
			grabber_mapping_ok, "")
		grabber_ok = grabber_ok and grabber_mapping_ok
	var grabber_detail := ""
	if not grabber_ok:
		grabber_detail = "closed=%s open=%s wire=%s scale=%s" % [
			grabber_closed.get_size() if grabber_closed != null else "aucun",
			grabber_open.get_size() if grabber_open != null else "aucun",
			grabber_wire.get_size() if grabber_wire != null else "aucun",
			grabber_scale]
	_check("grappins fournis : pince HD, fil et rotation", grabber_ok,
		grabber_detail)
	# La ressource tenue est posée à la pointe visible des mâchoires : le PNG
	# fourni du niveau 1 place ses pointes à 9,08 px de son centre, alors que
	# Taker.as visait 15 px devant la pince. À 15 px le cristal restait devant
	# les mâchoires ; la capture `grabber-hold` mesure l'alignement au pixel.
	var hold_offset: float = HangarAssets.grabber_hold_offset(1)
	_check("grappin niveau 1 : le cristal tenu reste entre les mâchoires",
		absf(hold_offset - 9.08) < 0.05,
		"décalage de tenue %.2f px" % hold_offset)
	# Chaque châssis 1 à 10 doit être la source de son niveau, réduite à 3×
	# l'empreinte FFDec avec mipmaps ; le niveau 1 garde base.png.
	var chassis_ok := (HangarAssets.BASE_LEVEL_MIN == 2
		and HangarAssets.BASE_LEVEL_MAX == 10
		and HangarAssets.BASE_LEVEL_MAX - HangarAssets.BASE_LEVEL_MIN + 1 == 9
		and HangarAssets.BASE_LEVEL_TEXTURE_SIZE == HangarAssets.BASE_TEXTURE_SIZE * 3
		and HangarAssets._level_base_texture(1) == HangarAssets.texture(44))
	var chassis_detail := ""
	var level1_texture := HangarAssets._base_override_texture()
	var level1_expected := Image.load_from_file(App.absolute_path(
		HangarAssets.BASE_OVERRIDE_PATH))
	if level1_expected != null:
		level1_expected.resize(156, 150, Image.INTERPOLATE_LANCZOS)
	var level1_loaded := level1_texture.get_image() if level1_texture != null else null
	if not (level1_texture != null and level1_expected != null
			and level1_texture.get_size().is_equal_approx(Vector2(156, 150))
			and level1_loaded != null and level1_loaded.has_mipmaps()
			and _image_pixels(level1_loaded, HangarAssets.BASE_LEVEL_TEXTURE_SIZE) == _image_pixels(level1_expected, HangarAssets.BASE_LEVEL_TEXTURE_SIZE)):
		chassis_ok = false
		chassis_detail = "niveau 1"
	for level in range(HangarAssets.BASE_LEVEL_MIN, HangarAssets.BASE_LEVEL_MAX + 1):
		var chassis_path := HangarAssets.BASE_LEVEL_PATH % level
		var chassis := HangarAssets._level_base_texture(level)
		var expected := Image.load_from_file(App.absolute_path(chassis_path))
		if expected != null:
			expected.resize(156, 150, Image.INTERPOLATE_LANCZOS)
		var loaded := chassis.get_image() if chassis != null else null
		var matches := (chassis != null and expected != null
			and chassis.get_size().is_equal_approx(Vector2(156, 150))
			and loaded != null and loaded.has_mipmaps()
			and _image_pixels(loaded, HangarAssets.BASE_LEVEL_TEXTURE_SIZE) == _image_pixels(expected, HangarAssets.BASE_LEVEL_TEXTURE_SIZE))
		if not matches and chassis_detail.is_empty():
			chassis_detail = "niveau %d" % level
		chassis_ok = chassis_ok and matches
	_check("châssis niveaux 1 à 10 conformes à leur source (156×150)",
		chassis_ok, chassis_detail)
	var crafted := catalog.make_module(50, 37, "store", Vector2i(-1, -1), 0,
		{"damage": 1, "range": 1, "bulletsCount": 1})
	var crafted_layers := HangarAssets.module_layers(crafted, crafted.level)
	var crafted_base: Dictionary = (crafted_layers[0] as Dictionary) if not crafted_layers.is_empty() else {}
	var crafted_texture: Texture2D = crafted_base.get("texture", null)
	var crafted_scale: Vector2 = crafted_base.get("scale", Vector2.ONE)
	_check("module type 50 niveau 37 : châssis du niveau 10",
		crafted_texture != null and crafted_texture == HangarAssets._level_base_texture(10)
		and (crafted_texture.get_size() * crafted_scale).is_equal_approx(Vector2(52, 50)))
	# `cockpit.png` remplace la cabine 182 : PNG droit (la rotation du sprite
	# APK est compensée), réduit à la zone utile 54 x 53 du sprite.
	var cabin_texture := HangarAssets.texture(182)
	var cabin_size := cabin_texture.get_size() if cabin_texture != null else Vector2.ZERO
	var original_cabin := Image.load_from_file(App.absolute_path(
		"res://assets/sprites/decompiled/DefineSprite_1090_Ship_cab1/1.png"))
	_check("cabine personnalisée", cabin_texture != null
		and cabin_size.x > 63.0 and cabin_size.y > 61.0 and original_cabin != null)
	_check("cabine dessinée à l'échelle du sprite",
		(cabin_size * HangarAssets.cabin_draw_scale()).is_equal_approx(Vector2(54, 53)),
		"%s × %s" % [cabin_size, HangarAssets.cabin_draw_scale()])
	var cabin_layers := HangarAssets.module_layers(catalog.make_module(0, 1), 1)
	var cabin_layer: Dictionary = cabin_layers[0] as Dictionary if not cabin_layers.is_empty() else {}
	_check("cabine droite dans le hangar", not cabin_layer.is_empty()
		and cabin_layer.get("texture", null) == cabin_texture
		and is_zero_approx(HangarAssets.MODULE_ART_ROTATION
			+ float(cabin_layer.get("rotation", 0.0))))
	# `dead.png` remplace de la même façon le sprite du module détruit ; il est
	# appliqué à toutes les images de la séquence Module_dead.
	var dead_texture := HangarAssets.texture(81)
	var dead_source := Image.load_from_file(App.absolute_path(
		HangarAssets.DEAD_OVERRIDE_PATH))
	var dead_size := dead_texture.get_size() if dead_texture != null else Vector2.ZERO
	var original_dead := Image.load_from_file(App.absolute_path(
		"res://assets/sprites/decompiled/DefineSprite_486_Module_dead/1.png"))
	_check("module détruit chargé depuis dead.png", dead_texture != null
		and dead_source != null
		and dead_size == Vector2(dead_source.get_size()))
	_check("module détruit personnalisé", dead_texture != null
		and dead_size.x > 53.0 and dead_size.y > 50.0 and original_dead != null
		and dead_texture.get_image().get_data() != original_dead.get_data())
	_check("module détruit dessiné à l'échelle du sprite",
		(dead_size * HangarAssets.dead_draw_scale()).is_equal_approx(Vector2(53, 50)),
		"%s × %s" % [dead_size, HangarAssets.dead_draw_scale()])
	var dead_frames_ok := true
	for frame in range(4):
		if HangarAssets.texture(81, frame) != dead_texture:
			dead_frames_ok = false
	_check("module détruit sur les quatre frames", dead_frames_ok)
	# La tourelle est une couche distincte : le châssis ne vise pas avec elle.
	var shooter_layers := HangarAssets.module_layers(catalog.make_module(10, 1), 1)
	var base_layer_scale: Vector2 = (shooter_layers[0] as Dictionary).get("scale", Vector2.ONE)
	_check("échelle de base dans les couches",
		base_layer_scale.is_equal_approx(HangarAssets.base_draw_scale()))
	var weapon_layers := 0
	var chassis_layers := 0
	for value in shooter_layers:
		if bool((value as Dictionary).get("weapon", false)):
			weapon_layers += 1
		else:
			chassis_layers += 1
	_check("tourelle séparée du châssis", weapon_layers == 1 and chassis_layers >= 2,
		"%d arme / %d châssis" % [weapon_layers, chassis_layers])
	var horizontal_gun := false
	for value in shooter_layers:
		var layer := value as Dictionary
		if bool(layer.get("weapon", false)):
			horizontal_gun = is_zero_approx(float(layer.get("rotation", 0.0)))
	_check("canon horizontal dans le hangar", horizontal_gun)
	# Gun.update centre la texture sur `module + midX` : un canon généré doit
	# conserver ce pivot au lieu d'être dessiné exactement au centre du module.
	# Le niveau 6 du Riffle garde l'art généré ; les niveaux 1 à 5 passent par
	# les PNG HD et leur propre `layerOffset`.
	var generated_rifle := catalog.make_module(10, 6)
	var weapon_offset := Vector2.ZERO
	for value in HangarAssets.module_layers(generated_rifle, generated_rifle.level):
		var layer := value as Dictionary
		if bool(layer.get("weapon", false)):
			weapon_offset = layer.get("offset", Vector2.ZERO)
	var rifle_metrics := HangarAssets.gun_metrics(generated_rifle)
	var rifle_mid := float(rifle_metrics.get("midPoint", 0.0))
	_check("pivot du canon", rifle_mid > 0.0
		and weapon_offset.is_equal_approx(Vector2(rifle_mid, 0.0)),
		"%s / %s" % [weapon_offset, rifle_metrics])
	# Module.getNew tourne chaque module de -90° : le hangar applique la même
	# rotation que la vue en vol.
	_check("rotation des modules du hangar",
		is_equal_approx(HangarAssets.MODULE_ART_ROTATION, -PI / 2.0)
		and is_equal_approx(HangarAssets.MODULE_ART_ROTATION, GameView.MODULE_ART_ROTATION))
	var pose := HangarAssets.layer_pose(Vector2(0, 10), 0.5)
	_check("couche tournée avec le module",
		(pose["offset"] as Vector2).is_equal_approx(Vector2(10, 0))
		and is_equal_approx(float(pose["rotation"]), -PI / 2.0 + 0.5))
	# Réacteurs : Ship.addEngine pose la plaque 79 à midX -27 et la flamme
	# 119 à midX -43, enfants du module ; le port remonte les deux de 3 px.
	var plate_texture := HangarAssets.texture(79)
	_check("plaque de réacteur", plate_texture != null
		and is_equal_approx(HangarAssets.display_size(plate_texture).x / 2.0,
			HangarAssets.FLAME_PLATE_HALF))
	# La flamme 119 est dessinée centrée sur sa texture : son bord visible côté
	# buse tombe à 11,5 px de son centre, et la plaque fait 4 px le long de
	# l'axe. Le port cale ce bord sur celui de la plaque, ce que l'original
	# compensait avec `midX` (-43 -> -38).
	_check("offsets du réacteur",
		HangarAssets.ENGINE_PLATE_OFFSET.is_equal_approx(Vector2(-24, 0))
		and is_equal_approx(HangarAssets.flame_center_x(0.99), -39.385)
		and is_equal_approx(HangarAssets.flame_center_x(0.58), -34.67),
		"%s / %.3f / %.3f" % [HangarAssets.ENGINE_PLATE_OFFSET,
			HangarAssets.flame_center_x(0.99),
			HangarAssets.flame_center_x(0.58)])
	# Vérifie la mesure de l'art plutôt que de répéter la constante : la
	# texture 25 x 29 a une dernière colonne presque transparente (alpha 2/255).
	# Avec le seuil 0,05, le bord visible est le bord droit de la colonne 23,
	# soit 11,5 px du centre (25 / 2 - 1).
	var flame_texture := HangarAssets.texture(119)
	var flame_image: Image = null
	if flame_texture != null:
		flame_image = flame_texture.get_image()
	var flame_edge := -1
	var measured_half := 0.0
	if flame_image != null and flame_image.get_width() > 0:
		for x in range(flame_image.get_width()):
			for y in range(flame_image.get_height()):
				if flame_image.get_pixel(x, y).a > 0.05:
					flame_edge = x
		# La texture 119 est en HD : on ramène la mesure à l'empreinte
		# logique (25 px) avant de la comparer à la constante de dessin.
		var logical_width := HangarAssets.display_size(flame_texture).x
		measured_half = (float(flame_edge + 1) - flame_image.get_width() / 2.0) \
			* logical_width / float(flame_image.get_width())
	_check("demi-largeur visible de la flamme",
		flame_image != null and flame_edge >= 0 \
			and absf(measured_half - HangarAssets.FLAME_ART_HALF) <= 1.0,
		"bord %d / %.3f px / constante %.3f" % [flame_edge, measured_half,
			HangarAssets.FLAME_ART_HALF])
	# Timeline `engine.f.tl` : pulsation asymétrique (creux à 0,8 puis 0,58).
	_check("flamme au repos", is_equal_approx(HangarAssets.flame_scale_x(0.0), 0.99))
	_check("flamme à mi-pulsation",
		is_equal_approx(HangarAssets.flame_scale_x(10.0), 0.8)
		and is_equal_approx(HangarAssets.flame_scale_x(5.0), 0.895))
	_check("flamme rétractée", is_equal_approx(HangarAssets.flame_scale_x(29.0), 0.58))
	_check("flamme bouclée",
		is_equal_approx(HangarAssets.flame_scale_x(59.0), HangarAssets.flame_scale_x(0.0))
		and is_equal_approx(HangarAssets.flame_scale_x(118.0), HangarAssets.flame_scale_x(0.0)))
	_check("pulsation asymétrique", HangarAssets.flame_scale_x(20.0) > 0.9
		and HangarAssets.flame_scale_x(38.0) > 0.95)
	# Tous les modules sans voisin en dessous reçoivent un réacteur : la
	# configuration complète ne doit pas se limiter aux deux extrémités.
	var engine_controller := _controller(_catalog_state())
	var expected_engine_ids: Array = []
	for value in engine_controller.ship.modules:
		var engine_module := value as GameShipModule
		var has_below := false
		for other in engine_controller.ship.modules:
			var candidate := other as GameShipModule
			if candidate.cell == engine_module.cell + Vector2i.DOWN:
				has_below = true
				break
		if not has_below:
			expected_engine_ids.append(engine_module.id)
	var engine_ids: Array = []
	for value in GameView.engine_modules(engine_controller.ship.modules):
		engine_ids.append((value as GameShipModule).id)
	engine_ids.sort()
	expected_engine_ids.sort()
	_check("réacteurs sur tous les modules du bas en vol",
		engine_ids == expected_engine_ids and expected_engine_ids.size() > 2,
		"%s / %s" % [engine_ids, expected_engine_ids])
	# Module.updateView : le type 35 utilise la coque 55, pas la base 44.
	var alien_gun := catalog.make_module(35, 1)
	var alien_layers := HangarAssets.module_layers(alien_gun, alien_gun.level)
	var alien_base: Texture2D = null
	var alien_base_scale := Vector2.ZERO
	for value in alien_layers:
		var layer := value as Dictionary
		if not bool(layer.get("weapon", false)) and not bool(layer.get("grabber", false)):
			alien_base = layer.get("texture", null)
			alien_base_scale = layer.get("scale", Vector2.ONE)
			break
	var hull_texture := HangarAssets.texture(55)
	# Même chargeur que le rendu : dans un export, il retombe sur la texture
	# importée du PCK au lieu de chercher le PNG sur le disque.
	var alien_source := HangarAssets._override_image(
		HangarAssets.ALIEN_BASE_OVERRIDE_PATH, false, false)
	var alien_source_size := alien_source.get_size() if alien_source != null else Vector2i.ZERO
	if alien_source != null:
		alien_source.resize(HangarAssets.ALIEN_BASE_CACHE_SIZE.x,
			HangarAssets.ALIEN_BASE_CACHE_SIZE.y, Image.INTERPOLATE_LANCZOS)
	var alien_image := hull_texture.get_image() if hull_texture != null else null
	_check("coque ALIENGUN 55 dédiée",
		alien_base != null and hull_texture != null and alien_image != null
		and alien_base.get_image().get_data() == alien_image.get_data()
		and hull_texture.get_size().is_equal_approx(
			Vector2(HangarAssets.ALIEN_BASE_CACHE_SIZE))
		and HangarAssets.ALIEN_BASE_TEXTURE_SIZE == Vector2i(53, 53)
		and HangarAssets.ALIEN_BASE_CACHE_SIZE == Vector2i(159, 159)
		and alien_source_size == Vector2i(1024, 1024)
		and alien_image.has_mipmaps()
		and _image_pixels(alien_image, HangarAssets.ALIEN_BASE_CACHE_SIZE)
			== _image_pixels(alien_source, HangarAssets.ALIEN_BASE_CACHE_SIZE),
		"%s × %s / source %s" % [
			hull_texture.get_size() if hull_texture != null else "aucune",
			alien_base_scale, alien_source_size])
	_check("coque ALIENGUN dessinée à 53×53",
		alien_base != null
		and (alien_base.get_size() * alien_base_scale).is_equal_approx(
			Vector2(HangarAssets.ALIEN_BASE_TEXTURE_SIZE)))
	# Type 30 : le module porte la roquette chargée à l'échelle du module ; le
	# projectile garde l'image HD complète du niveau (20 roquettes distinctes).


func _rocket_hd_palette_counts(image: Image, region: Rect2i, step: int) -> Dictionary:


	## Compte les pixels des palettes du kit lance-roquettes dans une région.


	## Orange et or sont disjoints (écart rouge-vert < 0,25 pour l'or) : l'or


	## n'est jamais compté comme orange, et inversement.


	var counts := {"total": 0, "orange": 0, "cyan": 0, "gold": 0, "steel": 0}


	for y in range(region.position.y, region.end.y, step):


		for x in range(region.position.x, region.end.x, step):


			var c := image.get_pixel(x, y)


			if c.a <= 0.5:


				continue


			counts["total"] = int(counts["total"]) + 1


			if c.r > 0.70 and c.g > 0.30 and c.g < 0.78 and c.b < 0.45 and c.r - c.g >= 0.25:


				counts["orange"] = int(counts["orange"]) + 1


			if c.g > c.r + 0.22 and c.b > c.r + 0.25 and c.b > 0.55:


				counts["cyan"] = int(counts["cyan"]) + 1


			if c.r > 0.55 and c.g > 0.38 and c.b < 0.58 and c.r - c.g >= 0.08 and c.r - c.g < 0.25:


				counts["gold"] = int(counts["gold"]) + 1


			if c.b > c.r + 0.08 and c.b > c.g + 0.02 and c.b > 0.15 and c.b < 0.80:


				counts["steel"] = int(counts["steel"]) + 1


	return counts








func _opaque_bounds(image: Image) -> Rect2:


	var min_x := image.get_width()


	var min_y := image.get_height()


	var max_x := -1


	var max_y := -1


	for x in range(image.get_width()):


		for y in range(image.get_height()):


			if image.get_pixel(x, y).a > 0.0:


				min_x = mini(min_x, x)


				max_x = maxi(max_x, x)


				min_y = mini(min_y, y)


				max_y = maxi(max_y, y)


	if max_x < 0:


		return Rect2()


	return Rect2(Vector2(min_x, min_y), Vector2(max_x - min_x + 1, max_y - min_y + 1))








func _image_pixels(image: Image, size: Vector2i) -> PackedByteArray:


	## Pixels du niveau 0 d'une texture RGBA8, sans ses mipmaps.


	if image == null:


		return PackedByteArray()


	var byte_count := size.x * size.y * 4


	var data := image.get_data()


	return data.slice(0, mini(byte_count, data.size()))
