extends "res://scripts/game/game_core_tests.gd"


func _test_weapon_differences() -> void:
	_start("différences entre armes")
	var controller := _controller(_catalog_state())
	controller.debug_activate_objective()
	var expected := {
		10: {"damage": 1, "speed": 5.0, "kind": "bullet", "stretch": 1.0},
		15: {"damage": 1, "speed": 10.0, "kind": "bullet", "stretch": 4.0},
		30: {"damage": 6, "speed": 2.5, "kind": "rocket", "stretch": 1.0},
		35: {"damage": 2, "speed": 5.0, "kind": "bullet", "stretch": 1.0},
		36: {"damage": 10, "speed": 5.0, "kind": "bullet", "stretch": 1.0},
		50: {"damage": 3, "speed": 5.0, "kind": "bullet", "stretch": 1.0},
		60: {"damage": 8, "speed": 18.0, "kind": "rail", "stretch": 1.0},
		61: {"damage": 3, "speed": 5.0, "kind": "bullet", "stretch": 1.0},
		62: {"damage": 4, "speed": 0.0, "kind": "arc", "stretch": 1.0},
	}
	for type_id in expected.keys():
		var module := _module_of_type(controller, int(type_id))
		_check("type %d présent" % type_id, module != null)
		if module == null:
			continue
		controller.projectiles.clear()
		var projectile := controller.projectiles.spawn_weapon_projectile(
			module, module.position, -PI / 2.0, controller.objective)
		_check("type %d projectile créé" % type_id, projectile != null)
		if projectile == null:
			continue
		var rule: Dictionary = expected[type_id]
		_check("type %d dégâts" % type_id, projectile.damage == int(rule["damage"]),
			"%d" % projectile.damage)
		_check("type %d type de projectile" % type_id, projectile.kind == str(rule["kind"]),
			projectile.kind)
		_check("type %d vitesse initiale" % type_id,
			is_equal_approx(projectile.velocity.length(), float(rule["speed"])),
			"%.2f" % projectile.velocity.length())
		_check("type %d étirement" % type_id,
			is_equal_approx(projectile.stretch, float(rule["stretch"])),
			"%.2f" % projectile.stretch)
		if type_id == 30:
			_check("roquette : 4 redirections", projectile.redirects == 4)
			_check("roquette : niveau conservé", projectile.level == module.level)
	_check("neuf armes distinctes", controller.weapons.modules.size() == 9)
	# Gun.updtaeView : `fire.midX = 3` n'est jamais écrasé (l'AS3 n'appelle pas
	# `getMidpointFromTexture`), le feu est donc 3 px devant la sortie de balle.
	var laser_module := _module_of_type(controller, 15)
	var plasma_module := _module_of_type(controller, 36)
	var rocket_module := _module_of_type(controller, 30)
	_check("tourelles laser, plasma et roquette en jeu",
		laser_module != null and plasma_module != null and rocket_module != null)
	if laser_module != null:
		var laser_gun := laser_module.gun
		laser_gun.angle = -PI / 2.0
		var flash_gap := laser_gun.flash_position() - laser_gun.muzzle_position()
		_check("feu de bouche 3 px devant la bouche",
			flash_gap.is_equal_approx(Vector2(0, -GameGun.FLASH_OFFSET)), str(flash_gap))
		# Gun.shoot : `midXspeed = backforce`, le canon recule puis revient.
		laser_gun.recoil = 0.0
		laser_gun.recoil_speed = 0.0
		laser_gun.kick()
		for _index in range(4):
			laser_gun.update_recoil()
		_check("canon reculé après le tir", laser_gun.recoil < -0.5,
			str(laser_gun.recoil))
		for _index in range(40):
			laser_gun.update_recoil()
		_check("canon revenu au repos", absf(laser_gun.recoil) < 0.5,
			str(laser_gun.recoil))
	if plasma_module != null:
		# `backforce = -min(8, sqrt(damage))` : plus l'arme frappe fort, plus
		# elle recule (le plasma, 10 dégâts, donne -sqrt(10)).
		plasma_module.gun.recoil = 0.0
		plasma_module.gun.recoil_speed = 0.0
		plasma_module.gun.kick()
		_check("recul proportionnel aux dégâts (plasma)",
			is_equal_approx(plasma_module.gun.recoil_speed, -sqrt(10.0)),
			str(plasma_module.gun.recoil_speed))
	if rocket_module != null:
		# Gun.as : type 30 → `backforce = -1` ; l'enfant `rocket`, placé en
		# (0,0), ne subit pas `midX` : la roquette ne recule pas à l'écran.
		rocket_module.gun.recoil = 0.0
		rocket_module.gun.recoil_speed = 0.0
		rocket_module.gun.kick()
		_check("recul fixe de la roquette",
			is_equal_approx(rocket_module.gun.recoil_speed, -1.0),
			str(rocket_module.gun.recoil_speed))
		var rocket_layers := HangarAssets.module_layers(catalog.make_module(30, 1), 1)
		var rocket_flagged := 0
		var turret_layers := 0
		var turret_scale := Vector2.ZERO
		var turret_texture: Texture2D = null
		for value in rocket_layers:
			var layer := value as Dictionary
			if bool(layer.get("rocket", false)):
				rocket_flagged += 1
			elif bool(layer.get("weapon", false)):
				turret_layers += 1
				turret_scale = layer.get("scale", Vector2.ONE) as Vector2
				turret_texture = layer.get("texture", null) as Texture2D
		# Le boîtier de roquette fourni sert de sur-module : il tourne avec la
		# roquette et garde la logique de recul des canons.
		_check("seule la roquette est marquée non reculée",
			rocket_flagged == 1 and turret_layers == 1,
			"%d roquette / %d tourelle" % [rocket_flagged, turret_layers])
		_check("boîtier de roquette orienté avec la roquette",
			turret_texture == HangarAssets.rocket_base_art()
			and turret_scale.is_equal_approx(Vector2.ONE),
			"échelle %s" % turret_scale)
		# Repli sans le boîtier fourni : le châssis et la roquette restent, mais
		# aucune tourelle générée ne doit réapparaître.
		var fallback_module := catalog.make_module(30, 1)
		var fallback_key := HangarAssets._generated_key(fallback_module, 1)
		var cached_layers: Variant = HangarAssets._generated.get(fallback_key, null)
		var housing_key := "custom:rocket_base"
		var had_housing := HangarAssets._textures.has(housing_key)
		var cached_housing: Variant = HangarAssets._textures.get(housing_key, null)
		HangarAssets._generated.erase(fallback_key)
		HangarAssets._textures[housing_key] = null
		var fallback_layers := HangarAssets.module_layers(fallback_module, 1)
		var fallback_weapons := 0
		var fallback_rockets := 0
		var fallback_rocket_scale := Vector2.ZERO
		for value in fallback_layers:
			var layer := value as Dictionary
			if bool(layer.get("rocket", false)):
				fallback_rockets += 1
				fallback_rocket_scale = layer.get("scale", Vector2.ONE) as Vector2
			elif bool(layer.get("weapon", false)):
				fallback_weapons += 1
		var fallback_size := HangarAssets.rocket_module_size(1)
		var fallback_housing := Vector2(HangarAssets.ROCKET_BASE_TEXTURE_SIZE)
		_check("repli sans tourelle générée",
			fallback_layers.size() == 3 and fallback_weapons == 0
			and fallback_rockets == 1
			and fallback_rocket_scale.is_equal_approx(
				HangarAssets.rocket_module_draw_scale(1))
			and fallback_size.x <= fallback_housing.x
			and fallback_size.y <= fallback_housing.y,
			"%d couches / %d arme / %d roquette / %s" % [
				fallback_layers.size(), fallback_weapons, fallback_rockets,
				fallback_size])
		if cached_layers != null:
			HangarAssets._generated[fallback_key] = cached_layers
		else:
			HangarAssets._generated.erase(fallback_key)
		if had_housing:
			HangarAssets._textures[housing_key] = cached_housing
		else:
			HangarAssets._textures.erase(housing_key)
	_end()


func _test_new_weapon_mechanics() -> void:
	_start("armes 60/61/62 : art, salve, perforation et chaîne")
	var tier_ok := true
	var metrics_ok := true
	var prefixes := {60: "railgun", 61: "scatter", 62: "tesla"}
	for type_id in prefixes.keys():
		for level in [1, 8, 15]:
			var source := catalog.make_module(int(type_id), level)
			if source == null:
				tier_ok = false
				continue
			var expected_tier := 1 if level <= 7 else (2 if level <= 14 else 3)
			var expected_path := "res://assets/sprites/%s_tier%d.png" % [prefixes[type_id], expected_tier]
			if not HangarAssets.uses_hd_turret_art(source) \
					or HangarAssets.hd_turret_art_path(int(type_id), level) != expected_path:
				tier_ok = false
			var metrics := HangarAssets.hd_turret_art_metrics(int(type_id), level)
			# Hauteur visible : un dessin charnu (22 à 34 px pour 60 px de large),
			# ni une brindille ni un pavé qui écraserait le châssis.
			var visible_height := float(metrics.get("visibleHeight", 0.0))
			if metrics.is_empty() \
					or absf(float(metrics.get("muzzle", 0.0)) - 46.0) > 0.05 \
					or absf(float(metrics.get("visibleWidth", 0.0)) - 60.0) > 0.05 \
					or visible_height < 22.0 or visible_height > 34.0:
				metrics_ok = false
	_check("tourelles 60/61/62 : 9 PNG utilisés", tier_ok)
	_check("tourelles 60/61/62 : bouche 46 px, largeur 60 px, hauteur 22-34 px", metrics_ok)
	var controller := _controller(_catalog_state())
	controller.debug_activate_objective()
	var scatter := _module_of_type(controller, 61)
	controller.projectiles.clear()
	var far_target := CombatTarget.new()
	far_target.configure("loin", Vector2(400, 100), 15.0, 50)
	var volley := controller.projectiles.spawn_scatter_volley(
		scatter, Vector2(200, 400), -PI / 2.0, far_target)
	_check("canon 61 : 3 plombs", scatter != null and volley.size() == scatter.pellets
		and volley.size() >= 3, str(volley.size()))
	var spread_ok := volley.size() >= 3 \
		and absf(angle_difference(volley[0].velocity.angle(), volley[volley.size() - 1].velocity.angle())) > 0.2
	_check("canon 61 : éventail de 3 directions", spread_ok)
	var angles_before: Array = []
	for pellet in volley:
		angles_before.append(pellet.velocity.angle())
	controller.projectiles.update([far_target], [])
	var stable := true
	for index in range(volley.size()):
		var pellet: GameProjectile = volley[index]
		if not pellet.finished \
				and absf(angle_difference(pellet.velocity.angle(), float(angles_before[index]))) > 0.001:
			stable = false
	_check("canon 61 : les plombs ne convergent pas", stable)
	var rail := _module_of_type(controller, 60)
	controller.projectiles.clear()
	var first := CombatTarget.new()
	first.configure("rail-a", Vector2(300, 200), 12.0, 30)
	var second := CombatTarget.new()
	second.configure("rail-b", Vector2(360, 200), 12.0, 30)
	var rail_shot := controller.projectiles.spawn_rail_projectile(
		rail, Vector2(240, 200), 0.0, first)
	_check("railgun : projectile créé", rail_shot != null)
	for _index in range(10):
		controller.projectiles.update([first, second], [])
	_check("railgun : deux cibles perforées", first.hp < 30 and second.hp < 30,
		"%d/%d" % [first.hp, second.hp])
	var tesla := _module_of_type(controller, 62)
	controller.projectiles.clear()
	var chain_a := CombatTarget.new()
	chain_a.configure("tesla-a", Vector2(300, 300), 10.0, 30)
	var chain_b := CombatTarget.new()
	chain_b.configure("tesla-b", Vector2(340, 300), 10.0, 30)
	var chain_c := CombatTarget.new()
	chain_c.configure("tesla-c", Vector2(420, 300), 10.0, 30)
	var arc := controller.projectiles.spawn_tesla_arc(
		tesla, Vector2(260, 300), 0.0, chain_a, [chain_a, chain_b, chain_c])
	_check("tesla : éclair créé", arc != null)
	_check("tesla : chaîne sur 2 cibles",
		chain_a.hp < 30 and chain_b.hp < 30 and chain_c.hp == 30,
		"%d/%d/%d" % [chain_a.hp, chain_b.hp, chain_c.hp])
	_end()


func _kit_roles(type_id: int, level: int) -> Array:
	var roles: Array = []
	for value in TURRET_KIT.static_layers(type_id, level):
		roles.append(str((value as Dictionary).get("kit_role", "")))
	return roles


func _count_kit_roles(roles: Array, prefix: String) -> int:
	var count := 0
	for value in roles:
		if str(value).begins_with(prefix):
			count += 1
	return count


func _kit_placements_by_role(recorder: KitLayerRecorder,
		role_by_texture: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for value in recorder.placements:
		var placement := value as Dictionary
		var role: Variant = role_by_texture.get(placement.get("texture"), null)
		if role != null:
			result[str(role)] = placement
	return result


func _test_turret_kit_progression() -> void:
	## Progression très graduelle des tourelles 60/61/62 : paliers de coque
	## 1/8/15, pièces secondaires débloquées à leur niveau (jamais 4 canons
	## avant 19, noyaux railgun 1→2→3 sans régression au palier 3), énergies
	## qui grandissent jusqu'à 1,0
	## au niveau 20, et rendu animé par calques (recul du canon seul, socle et
	## noyaux du socle fixes, pulsation déterministe).
	_start("kit tourelles 60/61/62 : progression et animation")
	_check("kit : manifeste chargé pour 60/61/62 seulement",
		TURRET_KIT.usable() and TURRET_KIT.has_kit(60)
		and TURRET_KIT.has_kit(61) and TURRET_KIT.has_kit(62)
		and not TURRET_KIT.has_kit(15))
	var barrels_ok := true
	var barrel_detail := ""
	for level in range(1, 21):
		var count := _count_kit_roles(_kit_roles(61, level), "cannon_barrel")
		var expected := 2
		if level >= 11 and level <= 18:
			expected = 3
		elif level >= 19:
			expected = 4
		if count != expected:
			barrels_ok = false
			barrel_detail = "niveau %d : %d canons au lieu de %d" % [level, count, expected]
			break
	_check("scatter : 2 canons (1-10), 3 (11-18), 4 seulement aux niveaux 19-20",
		barrels_ok, barrel_detail)
	var cores_ok := true
	var core_detail := ""
	for level in range(1, 21):
		var count := _count_kit_roles(_kit_roles(60, level), "energy_core")
		var expected := 1
		if level >= 11 and level <= 18:
			expected = 2
		elif level >= 19:
			expected = 3
		if count != expected:
			cores_ok = false
			core_detail = "niveau %d : %d noyaux au lieu de %d" % [level, count, expected]
			break
	_check("railgun : noyaux 1 (1-10), 2 (11-18, dont palier 3 dès 15), 3 (19-20)",
		cores_ok, core_detail)
	var gate_ok := true
	var gate_detail := ""
	var gates := [
		[60, 10, "energy_core_rear", false], [60, 11, "energy_core_rear", true],
		[60, 14, "energy_core_front", false], [60, 15, "energy_core_front", true],
		[60, 18, "energy_core_left", false], [60, 19, "energy_core_left", true],
		[61, 10, "cannon_barrel2", false], [61, 11, "cannon_barrel2", true],
		[61, 10, "vent_glow_barrel2", false], [61, 11, "vent_glow_barrel2", true],
		[61, 18, "cannon_barrel4", false], [61, 19, "cannon_barrel4", true],
		[61, 18, "muzzle_glow_barrel4", false], [61, 19, "muzzle_glow_barrel4", true],
	]
	for entry in gates:
		var level := int(entry[1])
		var role := str(entry[2])
		var visible := _kit_roles(int(entry[0]), level).has(role)
		if visible != bool(entry[3]):
			gate_ok = false
			gate_detail = "type %d niveau %d : %s %s" % [int(entry[0]), level, role,
				"présent" if visible else "absent"]
			break
	_check("déblocages : noyaux railgun 11 puis 19 (avant dès le palier 3), canon central 11, 4e canon 19",
		gate_ok, gate_detail)
	var orb_early := Vector2.ZERO
	var orb_late := Vector2.ZERO
	for value in TURRET_KIT.static_layers(62, 1):
		var layer := value as Dictionary
		if str(layer.get("kit_role", "")) == "energy_orb":
			orb_early = layer.get("scale", Vector2.ZERO) as Vector2
	for value in TURRET_KIT.static_layers(62, 20):
		var layer := value as Dictionary
		if str(layer.get("kit_role", "")) == "energy_orb":
			orb_late = layer.get("scale", Vector2.ZERO) as Vector2
	var tesla_geo_one := TURRET_KIT._geometry(TURRET_KIT.entry_for(62, 1))
	var tesla_geo_twenty := TURRET_KIT._geometry(TURRET_KIT.entry_for(62, 20))
	_check("tesla : orbe à 0,82 de l'échelle au niveau 1, 1,0 au niveau 20",
		orb_late.x > 0.0
		and is_equal_approx(orb_early.x, float(tesla_geo_one["scale"]) * 0.82)
		and is_equal_approx(orb_late.x, float(tesla_geo_twenty["scale"])))
	var growth_probe := {"scale_from": 0.82}
	_check("croissance linéaire : 0,82 au niveau 1, 1,0 au niveau 20, calque sans scale_from fixe",
		is_equal_approx(TURRET_KIT.level_scale(growth_probe, 1), 0.82)
		and is_equal_approx(TURRET_KIT.level_scale(growth_probe, 20), 1.0)
		and TURRET_KIT.level_scale(growth_probe, 10) > 0.9
		and is_equal_approx(TURRET_KIT.level_scale({"role": "base"}, 1), 1.0))
	var full_ok := true
	var full_detail := ""
	for type_id in [60, 61, 62]:
		var entry := TURRET_KIT.entry_for(int(type_id), 20)
		var geo := TURRET_KIT._geometry(entry)
		var layers := TURRET_KIT.static_layers(int(type_id), 20)
		var expected_count := (entry.get("layers", []) as Array).size()
		if layers.size() != expected_count:
			full_ok = false
			full_detail = "type %d : %d calques au lieu de %d" % [type_id, layers.size(), expected_count]
			break
		for value in layers:
			var layer := value as Dictionary
			var layer_scale := layer.get("scale", Vector2.ZERO) as Vector2
			var offset := layer.get("offset", Vector2.ZERO) as Vector2
			if not layer_scale.is_equal_approx(Vector2.ONE * float(geo["scale"])) \
					or not offset.is_equal_approx(geo["base_offset"] as Vector2):
				full_ok = false
				full_detail = "type %d : calque %s hors échelle 1,0" % [type_id,
					str(layer.get("kit_role", ""))]
				break
		if not full_ok:
			break
	_check("niveau 20 : tous les calques visibles à l'échelle 1,0 = art source exact",
		full_ok, full_detail)
	var source := catalog.make_module(61, 10)
	var kit_count := 0
	for value in HangarAssets.module_layers(source, 1):
		if bool((value as Dictionary).get("kit", false)):
			kit_count += 1
	_check("hangar : module_layers passe par les calques du kit (niveau 10 : 6 calques)",
		kit_count == 6, str(kit_count))
	# Rendu animé : sonde sans image (transformations et modulateurs seuls).
	var recorder := KitLayerRecorder.new()
	var module_probe := KitModuleProbe.new()
	module_probe.type_id = 61
	module_probe.level = 19
	module_probe.cell = Vector2i(2, 3)
	var gun_probe := KitGunProbe.new()
	module_probe.gun = gun_probe
	var angle := 0.6
	var at := Vector2(120, 80)
	var role_by_texture: Dictionary = {}
	var static_base := Vector2.ZERO
	var static_count := 0
	for value in TURRET_KIT.static_layers(61, 19):
		var layer := value as Dictionary
		static_count += 1
		role_by_texture[layer["texture"]] = str(layer.get("kit_role", ""))
		if str(layer.get("kit_role", "")) == "base":
			static_base = layer["offset"] as Vector2
	var drew := TURRET_KIT.draw(recorder, module_probe, at, angle, 0, Color.WHITE)
	_check("dessin animé : les 10 calques du scatter niveau 19 sont dessinés",
		drew and recorder.placements.size() == static_count and static_count == 10,
		"%d/%d" % [recorder.placements.size(), static_count])
	var base_ok := false
	var rotation_ok := true
	var rest_positions := _kit_placements_by_role(recorder, role_by_texture)
	for value in rest_positions.values():
		var placement := value as Dictionary
		if not is_equal_approx(float(placement.get("rotation", 0.0)), angle):
			rotation_ok = false
	var base_placement: Dictionary = rest_positions.get("base", {})
	if not base_placement.is_empty():
		base_ok = (base_placement["position"] as Vector2).is_equal_approx(
			at + static_base.rotated(angle)) \
			and (base_placement["modulate"] as Color).is_equal_approx(Color.WHITE)
	_check("dessin animé : toutes les couches tournent de l'angle de visée, socle au repos exact",
		rotation_ok and base_ok)
	# Recul : chaque famille a ses rôles mobiles ; socle et noyaux restent fixes.
	var expected_recoil := Vector2(-4.0, 0.0)
	var recoil_ok := true
	var recoil_detail := ""
	for type_value in [60, 61, 62]:
		var type_id := int(type_value)
		var recoil_entry := TURRET_KIT.entry_for(type_id, 19)
		var recoil_geo := TURRET_KIT._geometry(recoil_entry)
		var recoil_center := recoil_geo["center"] as Vector2
		var recoil_roles: Dictionary = {}
		var pivot_by_role: Dictionary = {}
		for value in TURRET_KIT.static_layers(type_id, 19):
			var layer := value as Dictionary
			var role := str(layer.get("kit_role", ""))
			recoil_roles[layer["texture"]] = role
			for layer_value in recoil_entry.get("layers", []):
				var source_layer := layer_value as Dictionary
				if str(source_layer.get("role", "")) == role:
					var pivot := source_layer.get("pivot", [0.0, 0.0]) as Array
					pivot_by_role[role] = Vector2(float(pivot[0]), float(pivot[1]))
					break
		var recoil_probe := KitModuleProbe.new()
		recoil_probe.type_id = type_id
		recoil_probe.level = 19
		recoil_probe.cell = Vector2i(2, 3)
		recoil_probe.gun = KitGunProbe.new()
		recorder.reset()
		TURRET_KIT.draw(recorder, recoil_probe, at, angle, 0, Color.WHITE)
		var rest_by_role := _kit_placements_by_role(recorder, recoil_roles)
		(recoil_probe.gun as KitGunProbe).recoil = -4.0
		recorder.reset()
		TURRET_KIT.draw(recorder, recoil_probe, at, angle, 0, Color.WHITE)
		var kicked_positions := _kit_placements_by_role(recorder, recoil_roles)
		for role_value in rest_by_role.keys():
			var role := str(role_value)
			var rest_placement := rest_by_role[role] as Dictionary
			var kicked_placement := kicked_positions.get(role, {}) as Dictionary
			if kicked_placement.is_empty():
				recoil_ok = false
				recoil_detail = "type %d : %s non dessiné au recul" % [type_id, role]
				break
			# Position du pivot de chaque calque dans le repère de la tourelle :
			# la pulsation du `kick` déplace le centre de la texture autour du
			# pivot, pas le pivot lui-même ; seul le recul déplace canon et effets.
			var pivot := pivot_by_role.get(role, Vector2.ZERO) as Vector2
			var rest_pivot := ((rest_placement["position"] as Vector2) - at).rotated(-angle) \
				+ (rest_placement["scale"] as Vector2) * (pivot - recoil_center)
			var kicked_pivot := ((kicked_placement["position"] as Vector2) - at).rotated(-angle) \
				+ (kicked_placement["scale"] as Vector2) * (pivot - recoil_center)
			var delta := kicked_pivot - rest_pivot
			var should_recoil := role.begins_with("cannon_barrel") or role.begins_with("muzzle_glow_barrel") \
				or role.begins_with("vent_glow_barrel") or role == "cannon" or role == "beam" \
				or role == "muzzle_glow" or role == "energy_orb" or role == "lightning"
			if should_recoil:
				if not delta.is_equal_approx(expected_recoil):
					recoil_ok = false
					recoil_detail = "type %d : %s recule de %s" % [type_id, role, str(delta)]
					break
			elif not delta.is_zero_approx():
				recoil_ok = false
				recoil_detail = "type %d : %s bouge de %s" % [type_id, role, str(delta)]
				break
		if not recoil_ok:
			break
	_check("recul : canons et effets reculent (Railgun, Scatter, Tesla), socle et noyaux fixes",
		recoil_ok, recoil_detail)
	# Ordre de dessin imposé par z : foyer Scatter derrière la grille, canons
	# sous le socle, orbe Tesla puis éclairs au-dessus de la fourche.
	var order_ok := true
	var order_detail := ""
	var order_checks := [
		[61, 19, [["energy_core", "cannon_barrel1"], ["energy_core", "base"],
			["base", "muzzle_glow_barrel1"]]],
		[62, 19, [["cannon", "base"], ["base", "energy_core"],
			["base", "energy_orb"], ["energy_orb", "lightning"]]],
		[60, 19, [["cannon", "base"], ["base", "beam"],
			["beam", "muzzle_glow"], ["base", "energy_core"]]],
	]
	for spec_value in order_checks:
		var spec := spec_value as Array
		var type_id := int(spec[0])
		var level := int(spec[1])
		var order_roles: Dictionary = {}
		for value in TURRET_KIT.static_layers(type_id, level):
			var layer := value as Dictionary
			order_roles[layer["texture"]] = str(layer.get("kit_role", ""))
		var order_probe := KitModuleProbe.new()
		order_probe.type_id = type_id
		order_probe.level = level
		order_probe.cell = Vector2i(1, 1)
		order_probe.gun = KitGunProbe.new()
		recorder.reset()
		TURRET_KIT.draw(recorder, order_probe, at, 0.0, 0, Color.WHITE)
		var drawn_roles: Array = []
		for value in recorder.placements:
			drawn_roles.append(str(order_roles.get((value as Dictionary).get("texture"), "")))
		for pair_value in (spec[2] as Array):
			var pair := pair_value as Array
			var before := drawn_roles.find(str(pair[0]))
			var after := drawn_roles.find(str(pair[1]))
			if before < 0 or after < 0 or before >= after:
				order_ok = false
				order_detail = "type %d : %s (%d) avant %s (%d)" % [type_id,
					str(pair[0]), before, str(pair[1]), after]
				break
		if not order_ok:
			break
	_check("ordre de dessin : foyer Scatter derrière la grille, orbe Tesla puis éclairs",
		order_ok, order_detail)
	# Pulsation Tesla : déterministe, animée, et orbe plus petite au niveau 1.
	var tesla_probe := KitModuleProbe.new()
	tesla_probe.type_id = 62
	tesla_probe.level = 15
	tesla_probe.cell = Vector2i(4, 1)
	tesla_probe.gun = KitGunProbe.new()
	var tesla_roles: Dictionary = {}
	for value in TURRET_KIT.static_layers(62, 15):
		var layer := value as Dictionary
		tesla_roles[layer["texture"]] = str(layer.get("kit_role", ""))
	var orb_frames: Array = []
	for step in [0, 0, 14]:
		recorder.reset()
		TURRET_KIT.draw(recorder, tesla_probe, at, 0.0, int(step), Color.WHITE)
		var orb_placement: Dictionary = _kit_placements_by_role(recorder, tesla_roles).get("energy_orb", {})
		orb_frames.append([orb_placement.get("scale", Vector2.ZERO),
			orb_placement.get("modulate", Color.WHITE),
			orb_placement.get("position", Vector2.ZERO)])
	var same_frames := (orb_frames[0][0] as Vector2).is_equal_approx(orb_frames[1][0] as Vector2) \
		and (orb_frames[0][1] as Color).is_equal_approx(orb_frames[1][1] as Color) \
		and (orb_frames[0][2] as Vector2).is_equal_approx(orb_frames[1][2] as Vector2)
	var animated := not (orb_frames[0][0] as Vector2).is_equal_approx(orb_frames[2][0] as Vector2) \
		or not (orb_frames[0][1] as Color).is_equal_approx(orb_frames[2][1] as Color)
	var tesla_roles_one: Dictionary = {}
	for value in TURRET_KIT.static_layers(62, 1):
		var layer := value as Dictionary
		tesla_roles_one[layer["texture"]] = str(layer.get("kit_role", ""))
	tesla_probe.level = 1
	recorder.reset()
	TURRET_KIT.draw(recorder, tesla_probe, at, 0.0, 0, Color.WHITE)
	var orb_level_one: Dictionary = _kit_placements_by_role(recorder, tesla_roles_one).get("energy_orb", {})
	var orb_scale_one := (orb_level_one.get("scale", Vector2.ZERO) as Vector2).x
	var orb_scale_fifteen := (orb_frames[0][0] as Vector2).x
	var orb_growth_ratio := orb_scale_one / orb_scale_fifteen if orb_scale_fifteen > 0.0 else 0.0
	var tesla_geo_fifteen := TURRET_KIT._geometry(TURRET_KIT.entry_for(62, 15))
	var expected_ratio := (float(tesla_geo_one["scale"]) * 0.82) \
		/ (float(tesla_geo_fifteen["scale"]) * TURRET_KIT.level_scale({"scale_from": 0.82}, 15))
	_check("tesla : pulsation déterministe et orbe animée plus petite au niveau 1",
		same_frames and animated and absf(orb_growth_ratio - expected_ratio) < 0.001,
		"n1/n15=%.3f (attendu %.3f)" % [orb_growth_ratio, expected_ratio])
	# Repli : une texture du kit manquante vide les calques du kit et laisse
	# `HangarAssets._add_gun` poser le composite PNG du palier.
	var missing_file := "scatter/tier1/turret_energy_core.png"
	var cached_texture: Texture2D = TURRET_KIT._textures.get(missing_file, null) as Texture2D
	TURRET_KIT._textures.erase(missing_file)
	TURRET_KIT._failed[missing_file] = true
	var blocked_layers := TURRET_KIT.static_layers(61, 3)
	var fallback_layers: Array = []
	HangarAssets._add_gun(fallback_layers, catalog.make_module(61, 3))
	TURRET_KIT._failed.erase(missing_file)
	if cached_texture != null:
		TURRET_KIT._textures[missing_file] = cached_texture
	var restored_layers := TURRET_KIT.static_layers(61, 3)
	var composite_texture: Texture2D = null
	for value in fallback_layers:
		var layer := value as Dictionary
		if not bool(layer.get("kit", false)) and bool(layer.get("weapon", false)):
			composite_texture = layer.get("texture", null) as Texture2D
	# Manifeste absent (index vide) : même repli, sans toucher au disque.
	var saved_index := TURRET_KIT._index
	TURRET_KIT._index = {}
	var no_manifest_layers := TURRET_KIT.static_layers(61, 3)
	TURRET_KIT._index = saved_index
	_check("repli : texture ou manifeste absent → calques vides et composite PNG du palier",
		blocked_layers.is_empty() and no_manifest_layers.is_empty()
		and fallback_layers.size() == 1 and composite_texture != null
		and restored_layers.size() == 6,
		"%d/%d/%d/%d" % [blocked_layers.size(), fallback_layers.size(),
			restored_layers.size(), no_manifest_layers.size()])
	# Effets partagés du manifeste : flash de bouche et chargement ancrés sur la
	# bouche, projectile et explosion centrés ; largeur dense = `game_width`.
	var effect_keys: Array = []
	var effects_ok := true
	var effects_detail := ""
	for type_id in [60, 61, 62]:
		for spec in [["muzzle_flash", "muzzle"], ["projectile", "center"],
				["charge", "muzzle"]]:
			var key := TURRET_KIT.effect_key(type_id, str(spec[0]))
			var entry := TURRET_KIT.effect_entry(key)
			if key.is_empty() or entry.is_empty() \
					or TURRET_KIT.effect_anchor(key) != str(spec[1]) \
					or TURRET_KIT.effect_texture(key) == null:
				effects_ok = false
				effects_detail = "type %d %s → '%s'" % [type_id, str(spec[0]), key]
				break
			effect_keys.append(key)
		if not effects_ok:
			break
	if effects_ok:
		var explosion_entry := TURRET_KIT.effect_entry("explosion")
		if TURRET_KIT.effect_key(60, "explosion") != "explosion" \
				or TURRET_KIT.effect_key(61, "explosion") != "explosion" \
				or TURRET_KIT.effect_key(62, "explosion") != "explosion" \
				or explosion_entry.is_empty() \
				or TURRET_KIT.effect_anchor("explosion") != "center" \
				or TURRET_KIT.effect_texture("explosion") == null \
				or not TURRET_KIT.effect_key(15, "muzzle_flash").is_empty():
			effects_ok = false
			effects_detail = "explosion ou type hors kit"
		effect_keys.append("explosion")
	_check("effets du kit : 10 clés (flash, projectile, chargement ×3 + explosion), ancres du manifeste",
		effects_ok and effect_keys.size() == 10, effects_detail)
	var geometry_ok := effects_ok
	var geometry_detail := ""
	if geometry_ok:
		for key_value in effect_keys:
			var key := str(key_value)
			var entry := TURRET_KIT.effect_entry(key)
			var dense: Array = entry.get("dense_rect", [])
			var canvas: Array = entry.get("canvas", [])
			var pivot: Array = entry.get("pivot", [])
			if dense.size() < 3 or canvas.size() < 2 or pivot.size() < 2:
				geometry_ok = false
				geometry_detail = "%s : géométrie absente" % key
				break
			var expected_scale := float(entry["game_width"]) / float(dense[2])
			var texture := TURRET_KIT.effect_texture(key)
			if texture == null \
					or absf(TURRET_KIT.effect_scale(key) - expected_scale) > 0.0001 \
					or absf(float(dense[2]) * TURRET_KIT.effect_scale(key) \
						- float(entry["game_width"])) > 0.001 \
					or texture.get_size() != Vector2(float(canvas[0]), float(canvas[1])):
				geometry_ok = false
				geometry_detail = "%s : échelle %.4f / largeur %.1f" % [key,
					TURRET_KIT.effect_scale(key), float(dense[2]) * TURRET_KIT.effect_scale(key)]
				break
			recorder.reset()
			var drawn_effect: bool = TURRET_KIT.draw_effect(recorder, key,
				Vector2(120, 80), 0.6, 1.25, 0.5, Color(1, 1, 1, 1))
			if not drawn_effect or recorder.placements.size() != 1:
				geometry_ok = false
				geometry_detail = "%s : non dessiné" % key
				break
			var placement := recorder.placements[0] as Dictionary
			var pos := placement.get("position", Vector2.ZERO) as Vector2
			var drawn_scale := placement.get("scale", Vector2.ZERO) as Vector2
			var mod := placement.get("modulate", Color.WHITE) as Color
			var rect := placement.get("rect", Rect2()) as Rect2
			var expected_pivot := Vector2(float(pivot[0]), float(pivot[1]))
			if not pos.is_equal_approx(Vector2(120, 80)) \
					or absf(float(placement.get("rotation", 0.0)) - 0.6) > 0.0001 \
					or not drawn_scale.is_equal_approx(Vector2.ONE * expected_scale * 1.25) \
					or absf(mod.a - 0.5) > 0.001 or rect.position != -expected_pivot \
					or rect.size != texture.get_size():
				geometry_ok = false
				geometry_detail = "%s : pose %s %s %s" % [key, str(pos),
					str(drawn_scale), str(mod)]
				break
	_check("effets du kit : échelle = game_width / largeur dense, pivot du canevas sur l'ancre",
		geometry_ok, geometry_detail)
	# Feu de bouche : flash du kit sur la bouche pour 60/61/62, animation 87
	# d'origine pour les autres types (et si la texture du kit manque).
	var muzzle_ok := true
	var muzzle_detail := ""
	var muzzle_keys := {60: "rail_muzzle_flash", 61: "scatter_muzzle_flash",
		62: "tesla_muzzle_flash"}
	for type_id in [60, 61, 62]:
		var flash := GameEffect.create_shot_muzzle(int(type_id),
			Vector2(40, 30), Vector2(43, 31), 0.9, 5, 1)
		if flash == null or flash.kit_effect != str(muzzle_keys[type_id]) \
				or not flash.position.is_equal_approx(Vector2(40, 30)) \
				or flash.texture_id != -1 or not is_equal_approx(flash.rotation, 0.9) \
				or flash.max_life <= 0.0 or flash.kit_grow <= 0.0:
			muzzle_ok = false
			muzzle_detail = "type %d : %s" % [type_id, flash.kit_effect if flash != null else "null"]
			break
	if muzzle_ok:
		var plain := GameEffect.create_shot_muzzle(15, Vector2(40, 30), Vector2(43, 31),
			0.9, 5, 1)
		if plain == null or not plain.kit_effect.is_empty() or plain.texture_id != 87 \
				or not plain.position.is_equal_approx(Vector2(43, 31)):
			muzzle_ok = false
			muzzle_detail = "type 15 non kit"
	if muzzle_ok:
		var flash_file := str(TURRET_KIT.effect_entry("rail_muzzle_flash").get("file", ""))
		var saved_flash: Texture2D = TURRET_KIT._textures.get(flash_file, null) as Texture2D
		TURRET_KIT._textures.erase(flash_file)
		TURRET_KIT._failed[flash_file] = true
		var fallback_flash := GameEffect.create_shot_muzzle(60, Vector2(40, 30),
			Vector2(43, 31), 0.9, 5, 1)
		TURRET_KIT._failed.erase(flash_file)
		if saved_flash != null:
			TURRET_KIT._textures[flash_file] = saved_flash
		if fallback_flash == null or not fallback_flash.kit_effect.is_empty() \
				or fallback_flash.texture_id != 87 \
				or not fallback_flash.position.is_equal_approx(Vector2(43, 31)):
			muzzle_ok = false
			muzzle_detail = "repli flash 60"
	var flash_life := GameEffect.create_shot_muzzle(60, Vector2(40, 30),
		Vector2(43, 31), 0.0, 5, 0)
	for _step in range(20):
		flash_life.update()
	if muzzle_ok and not flash_life.finished:
		muzzle_ok = false
		muzzle_detail = "flash sans fin"
	if muzzle_ok:
		# Tir réel par WeaponSystem : les trois familles émettent leur flash
		# ancré à leur bouche, sans passer par l'écran ni par l'audio.
		var fire_ctrl := _controller(_catalog_state())
		fire_ctrl.debug_activate_objective()
		fire_ctrl.projectiles.clear()
		fire_ctrl.projectiles.effects.clear()
		var fire_modules: Array = []
		for type_id in [60, 61, 62]:
			fire_modules.append(_module_of_type(fire_ctrl, int(type_id)))
		for value in fire_modules:
			var module := value as GameShipModule
			# Une cible proche par tourelle : les trois modules du démo catalogue
			# sont éloignés les uns des autres sur la grille.
			var own_target := CombatTarget.new()
			own_target.configure("kit-fire-%d" % module.type_id,
				module.position + Vector2(80, 0), 20.0, 1000)
			module.gun.target = own_target
			module.gun.angle = (own_target.position - module.position).angle()
			module.current_delay = 0
		fire_ctrl.weapons.update(fire_ctrl.state.time_frames)
		var flashes_found := 0
		for value in fire_ctrl.projectiles.effects:
			var effect := value as GameEffect
			if effect == null or not effect.kit_effect.ends_with("_muzzle_flash"):
				continue
			flashes_found += 1
			var flash_type := 60 if effect.kit_effect.begins_with("rail") else (61 if effect.kit_effect.begins_with("scatter") else 62)
			var flash_module := _module_of_type(fire_ctrl, flash_type)
			if flash_module == null \
					or not effect.position.is_equal_approx(flash_module.gun.muzzle_position()):
				muzzle_ok = false
				muzzle_detail = "%s hors bouche" % effect.kit_effect
		if muzzle_ok and flashes_found != 3:
			muzzle_ok = false
			muzzle_detail = "%d flashs de bouche" % flashes_found
	_check("feu de bouche : flash du kit ancré bouche pour 60/61/62 au tir réel, animation 87 sinon ou sans kit",
		muzzle_ok, muzzle_detail)
	# Explosion : commune aux impacts 60/61/62 (factory + chaîne Tesla réelle) ;
	# les autres tirs gardent les impacts VFX.
	var hit_ok := true
	var hit_detail := ""
	for owner_type in [60, 61, 62]:
		var hit := GameEffect.create_weapon_hit(Vector2(70, 60), 4, Vector2.DOWN,
			int(owner_type))
		if hit == null or hit.kit_effect != "explosion" \
				or not hit.position.is_equal_approx(Vector2(70, 60)) \
				or hit.texture_id != -1 or hit.max_life <= 0.0:
			hit_ok = false
			hit_detail = "type %d : %s" % [owner_type, hit.kit_effect if hit != null else "null"]
			break
	if hit_ok:
		var plain_hit := GameEffect.create_weapon_hit(Vector2(70, 60), 4, Vector2.DOWN, 15)
		if plain_hit == null or not plain_hit.kit_effect.is_empty() \
				or plain_hit.vfx.is_empty():
			hit_ok = false
			hit_detail = "type 15 non kit"
	if hit_ok:
		# Tirs réels des trois familles : chaque impact ajoute l'explosion du kit.
		var hit_ctrl := _controller(_catalog_state())
		hit_ctrl.debug_activate_objective()
		var rail_mod := _module_of_type(hit_ctrl, 60)
		var scatter_mod := _module_of_type(hit_ctrl, 61)
		var coil := _module_of_type(hit_ctrl, 62)
		hit_ctrl.projectiles.clear()
		hit_ctrl.projectiles.effects.clear()
		var rail_target := CombatTarget.new()
		rail_target.configure("kit-rail", rail_mod.position + Vector2(80, 0), 10.0, 500)
		var rail_shot := hit_ctrl.projectiles.spawn_rail_projectile(rail_mod,
			rail_mod.position + Vector2(28, 0), 0.0, rail_target)
		for _step in range(14):
			hit_ctrl.projectiles.update([rail_target], [])
		var rail_kit := 0
		for value in hit_ctrl.projectiles.effects:
			if value is GameEffect and (value as GameEffect).kit_effect == "explosion":
				rail_kit += 1
		if hit_ok and (rail_shot == null or rail_target.hp >= 500 or rail_kit < 1):
			hit_ok = false
			hit_detail = "rail : pv %d / %d explosions kit" % [rail_target.hp, rail_kit]
		hit_ctrl.projectiles.clear()
		hit_ctrl.projectiles.effects.clear()
		var scatter_target := CombatTarget.new()
		scatter_target.configure("kit-scatter", scatter_mod.position + Vector2(70, 0),
			26.0, 500)
		var volley := hit_ctrl.projectiles.spawn_scatter_volley(scatter_mod,
			scatter_mod.position + Vector2(28, 0), 0.0, scatter_target)
		for _step in range(18):
			hit_ctrl.projectiles.update([scatter_target], [])
		var scatter_kit := 0
		for value in hit_ctrl.projectiles.effects:
			if value is GameEffect and (value as GameEffect).kit_effect == "explosion":
				scatter_kit += 1
		if hit_ok and (volley.is_empty() or scatter_target.hp >= 500 or scatter_kit < 1):
			hit_ok = false
			hit_detail = "scatter : pv %d / %d explosions kit" % [scatter_target.hp, scatter_kit]
		hit_ctrl.projectiles.clear()
		hit_ctrl.projectiles.effects.clear()
		var arc_target := CombatTarget.new()
		arc_target.configure("kit-tesla", coil.position + Vector2(60, 0), 10.0, 60)
		var arc_shot := hit_ctrl.projectiles.spawn_tesla_arc(coil,
			coil.position, 0.0, arc_target, [arc_target])
		var arc_kit_count := 0
		for value in hit_ctrl.projectiles.effects:
			var effect := value as GameEffect
			if effect != null and effect.kit_effect == "explosion":
				arc_kit_count += 1
		if hit_ok and (arc_shot == null or arc_kit_count != 1):
			hit_ok = false
			hit_detail = "tesla : %d explosions kit" % arc_kit_count
	_check("explosion : impacts réels 60/61/62 (rail, scatter, Tesla) en explosion du kit, VFX sinon",
		hit_ok, hit_detail)
	_end()


func _test_weapon_shot_colors() -> void:
	_start("couleur des tirs alignée sur la tourelle")
	# Trame de la texture 82 (`Bullet_1`) attendue pour chaque plage de niveaux :
	# Laser 1-5 rouge, Laser 6-20 bleu (faisceau cyan/bleu compris), Riffle
	# rouge-orangé, ALIENGUN rouge, Plasma vert, arme artisanale violette.
	var ranges := [
		[15, 1, 5, 0], [15, 6, 10, 1], [15, 11, 20, 1],
		[10, 1, 20, 0], [35, 1, 10, 0], [36, 1, 10, 5], [50, 1, 38, 2],
	]
	for entry in ranges:
		var type_id := int(entry[0])
		var from_level := int(entry[1])
		var to_level := int(entry[2])
		var frame := int(entry[3])
		var all_ok := true
		var bad_level := 0
		for level in range(from_level, to_level + 1):
			if GameShipModule.shot_frame_for(type_id, level) != frame:
				all_ok = false
				bad_level = level
				break
		_check("type %d niveaux %d-%d : trame %d" % [type_id, from_level,
			to_level, frame], all_ok,
			"niveau %d" % bad_level if not all_ok else "")
	# Données réelles : les trames choisies portent bien ces familles de couleur.
	var frame_families := {0: "rouge", 1: "bleu", 2: "violet", 5: "vert"}
	var frames_ok := true
	var frame_details: Array = []
	for frame_key in frame_families.keys():
		var frame_value := int(frame_key)
		var frame_texture := HangarAssets.texture(82, frame_value)
		var image := frame_texture.get_image() if frame_texture != null else null
		if image == null:
			frames_ok = false
			frame_details.append("%d sans image" % frame_value)
			continue
		var red := 0.0
		var green := 0.0
		var blue := 0.0
		for y in range(image.get_height()):
			for x in range(image.get_width()):
				var pixel := image.get_pixel(x, y)
				if pixel.a < 0.4:
					continue
				red += pixel.r
				green += pixel.g
				blue += pixel.b
		var family := str(frame_families[frame_key])
		var matches := false
		match family:
			"rouge":
				matches = red > green * 1.3 and red > blue * 1.8
			"bleu":
				matches = blue > red * 1.4 and blue > green * 1.4
			"violet":
				matches = blue > green * 1.8 and red > green * 1.4
			"vert":
				matches = green > red * 1.4 and green >= blue * 0.95
		if not matches:
			frames_ok = false
			frame_details.append("%d %s (%.0f,%.0f,%.0f)" % [
				frame_value, family, red, green, blue])
	_check("trames 82 réelles : rouge 0, bleu 1, violet 2, vert 5",
		frames_ok, ", ".join(frame_details))
	# Modules réels : la trame du module et son feu de bouche suivent la règle.
	var samples := [
		[15, 1, 0], [15, 5, 0], [15, 6, 1], [15, 10, 1],
		[10, 5, 0], [35, 3, 0], [36, 5, 5], [50, 1, 2],
	]
	for sample in samples:
		var type_id := int(sample[0])
		var level := int(sample[1])
		var frame := int(sample[2])
		var crafted := {"R": 2, "G": 3, "B": 4} if type_id == 50 else {}
		var source := catalog.make_module(type_id, level, "store", Vector2i(-1, -1), 0,
			crafted)
		if source == null:
			_check("type %d niveau %d disponible" % [type_id, level], false)
			continue
		var runtime := _runtime_module(source)
		_check("type %d niveau %d : trame de tir %d" % [type_id, level, frame],
			runtime.bullet_frame == frame, "%d" % runtime.bullet_frame)
		_check("type %d niveau %d : feu de bouche %d" % [type_id, level,
			frame % 2], runtime.muzzle_frame() == frame % 2,
			"%d" % runtime.muzzle_frame())
	# Tirs réels : le projectile porte la trame du module sans changer sa
	# mécanique (le Laser 1 garde le type 1, l'étirement x4 et la vitesse 10).
	var controller := _controller(_catalog_state())
	controller.debug_activate_objective()
	var expected_projectiles := {15: 0, 10: 0, 35: 0, 36: 5, 50: 2}
	for type_key in expected_projectiles.keys():
		var type_id := int(type_key)
		var expected_frame := int(expected_projectiles[type_key])
		var module := _module_of_type(controller, type_id)
		_check("type %d présent pour le tir réel" % type_id, module != null)
		if module == null:
			continue
		controller.projectiles.clear()
		var projectile := controller.projectiles.spawn_weapon_projectile(
			module, module.gun.muzzle_position(), -PI / 2.0, controller.objective)
		_check("type %d : projectile de trame %d" % [type_id, expected_frame],
			projectile != null and projectile.bullet_frame == expected_frame
			and projectile.bullet_type == module.bullet_type,
			"" if projectile == null else "trame %d / type %d" % [
				projectile.bullet_frame, projectile.bullet_type])
		if projectile != null:
			_check("type %d : vue sur la trame %d" % [type_id, expected_frame],
				GAME_VIEW.projectile_frame(projectile) == expected_frame,
				"%d" % GAME_VIEW.projectile_frame(projectile))
		if type_id == 15 and projectile != null:
			_check("laser 1 : mécanique laser conservée",
				projectile.kind == "bullet" and projectile.bullet_type == 1
				and is_equal_approx(projectile.stretch, 4.0)
				and is_equal_approx(projectile.velocity.length(), 10.0),
				"type %d, étirement %.1f, vitesse %.1f" % [
					projectile.bullet_type, projectile.stretch,
					projectile.velocity.length()])
	_end()


func _test_weapon_cadence() -> void:
	_start("cadence et acquisition")
	var state := _default_state()
	var rifle_source := _first_store(state, 10)
	var placed := state.place_from_store(rifle_source.id, Vector2i(3, 2))
	_check("riffle installé", bool(placed.get("ok", false)), str(placed))
	var controller := _controller(state)
	controller.debug_place_ship(controller.level.lair_position() + Vector2(0, 100))
	controller.debug_activate_objective()
	for _index in range(90):
		controller.step()
	var shots := int(controller.projectiles.spawns_by_type.get("10", 0))
	_check("riffle tire", shots >= 1, str(shots))
	_check("riffle tire une salve de 2", shots >= 2, str(shots))
	var rifle_module := _module_of_type(controller, 10)
	_check("cible acquise", rifle_module != null and rifle_module.gun.target != null)
	_check("cadence initiale 22", rifle_module != null and rifle_module.delay == 90,
		str(rifle_module.delay) if rifle_module != null else "absent")
	_check("deux balles par salve", rifle_module != null and rifle_module.bullets_per_volley == 2)
	controller.set_input({"up": true})
	for _index in range(10):
		controller.step()
	_check("la cible reste l'objectif",
		controller.weapons.targets.has(controller.objective))
	_end()


func _test_fire_rate_bonus() -> void:
	_start("bonus de cadence CABIN_1")
	var state := _default_state()
	state.add_module(1, 1, "ship", Vector2i(3, 2))
	state.add_module(15, 1, "ship", Vector2i(5, 2))
	var controller := _controller(state)
	_check("bonus détecté", controller.ship.improve_firerate == 1)
	var laser := _module_of_type(controller, 15)
	_check("laser installé", laser != null)
	if laser != null:
		controller.debug_activate_objective()
		controller.objective.position = laser.position + Vector2(0, -100)
		controller.objective.active = true
		laser.current_delay = 0
		laser.current_bullet = 1
		laser.gun.target = controller.objective
		laser.gun.angle = -PI / 2.0
		controller.weapons._shoot(laser)
		_check("délai laser réduit de 25 %", laser.current_delay == 67,
			str(laser.current_delay))
	var plain := _default_state()
	plain.add_module(15, 1, "ship", Vector2i(5, 2))
	var plain_controller := _controller(plain)
	var plain_laser := _module_of_type(plain_controller, 15)
	if plain_laser != null:
		plain_controller.debug_activate_objective()
		plain_laser.current_delay = 0
		plain_laser.current_bullet = 1
		plain_laser.gun.target = plain_controller.objective
		plain_laser.gun.angle = -PI / 2.0
		plain_controller.weapons._shoot(plain_laser)
		_check("délai laser normal 90", plain_laser.current_delay == 90,
			str(plain_laser.current_delay))
	_end()


func _test_charged_laser() -> void:
	## Le Laser change de comportement au niveau 6 : charge, faisceau continu
	## de durée croissante, puis recharge. Les niveaux 1 à 5 gardent la balle.
	_start("laser chargé à partir du niveau 6")
	var expected_durations := [18, 24, 30, 36, 42]
	var previous_duration := 0
	for level in range(5, 11):
		var source := catalog.make_module(15, level)
		var runtime := _runtime_module(source)
		_check("niveau %d : type de tir" % level,
			runtime.uses_charged_laser() == (level >= 6),
			"chargé=%s" % runtime.uses_charged_laser())
		if level >= 6:
			var duration := runtime.charged_laser_beam_frames()
			_check("niveau %d : durée du faisceau" % level,
				duration == int(expected_durations[level - 6])
				and duration > previous_duration,
				"%d > %d" % [duration, previous_duration])
			previous_duration = duration
			var probe := GameProjectile.new()
			probe.setup_laser_beam(Vector2.ZERO, 0.0, runtime)
			var expected_damage := 1 if level <= 7 else 3
			_check("niveau %d : dégâts du faisceau (moitié arrondie)" % level,
				probe.beam_damage == expected_damage,
				"%d (module %d)" % [probe.beam_damage, runtime.damage])
		else:
			_check("niveau %d : aucun faisceau" % level,
				runtime.charged_laser_beam_frames() == 0)
	# Extension 11-20 : le faisceau continue de gagner 6 images par niveau
	# (42 au niveau 10, 102 au niveau 20) au lieu de plafonner à 42.
	for level in range(11, 21):
		var extended := _runtime_module(catalog.make_module(15, level))
		var expected_duration := 42 + (level - 10) * 6
		_check("niveau %d : faisceau prolongé (%d images)" % [level, expected_duration],
			extended.uses_charged_laser()
			and extended.charged_laser_beam_frames() == expected_duration,
			str(extended.charged_laser_beam_frames()))
	# Parcours réel : un Laser niveau 6 charge 36 frames, puis crée un faisceau.
	var state := _default_state()
	state.add_module(15, 6, "ship", Vector2i(5, 2))
	var controller := _controller(state)
	var laser := _module_of_type(controller, 15)
	_check("laser niveau 6 en jeu", laser != null)
	if laser == null:
		_end()
		return
	controller.debug_activate_objective()
	controller.objective.position = laser.position + Vector2(0, -120)
	controller.objective.active = true
	laser.gun.target = controller.objective
	laser.gun.angle = -PI / 2.0
	laser.current_delay = 0
	controller.projectiles.clear()
	controller.weapons.update(1)
	_check("charge lancée avant le tir", laser.laser_charge_frames
		== laser.charged_laser_charge_frames()
		and controller.projectiles.count_by_kind("laser_beam") == 0,
		str(laser.laser_charge_frames))
	for index in range(laser.laser_charge_total):
		controller.weapons.update(index + 2)
	_check("faisceau créé après la charge",
		controller.projectiles.count_by_kind("laser_beam") == 1)
	var beam: GameProjectile = null
	if not controller.projectiles.projectiles.is_empty():
		beam = controller.projectiles.projectiles.back() as GameProjectile
	_check("faisceau niveau 6 de bonne durée",
		beam != null and beam.kind == "laser_beam"
		and laser.laser_beam_frames == 18 and beam.beam_owner == laser,
		str(laser.laser_beam_frames))
	_check("événement de tir de faisceau",
		not controller.weapons.shot_events.is_empty()
		and bool((controller.weapons.shot_events.back() as Dictionary).get("beam", false)))
	if beam != null:
		var hp_before := controller.objective.hp
		controller.projectiles.update(controller.weapons.targets, [])
		var hp_after_first := controller.objective.hp
		_check("le faisceau blesse la cible alignée",
			hp_after_first < hp_before,
			"%d -> %d" % [hp_before, hp_after_first])
		# Le tick suivante tombe six frames plus tard : aucune usure entre les
		# deux, puis un nouvel impact au sixième pas.
		for _index in range(5):
			controller.projectiles.update(controller.weapons.targets, [])
		_check("pas de dégâts entre deux ticks",
			controller.objective.hp == hp_after_first,
			"%d" % controller.objective.hp)
		controller.projectiles.update(controller.weapons.targets, [])
		_check("dégâts au sixième pas",
			controller.objective.hp < hp_after_first,
			"%d" % controller.objective.hp)
		# Le faisceau est relu sur le canon à chaque frame : position et angle
		# doivent suivre la tourelle, sans rester figés au point de départ.
		var muzzle_before := beam.position
		laser.position += Vector2(3, 5)
		laser.gun.angle = -PI / 3.0
		controller.projectiles.update(controller.weapons.targets, [])
		_check("le faisceau suit la bouche et l'angle",
			beam.position.is_equal_approx(laser.gun.muzzle_position())
			and is_equal_approx(beam.rotation, laser.gun.angle)
			and not beam.position.is_equal_approx(muzzle_before),
			"%s / %s" % [beam.position, laser.gun.muzzle_position()])
		laser.position -= Vector2(3, 5)
		laser.gun.angle = -PI / 2.0
		# Le rayon n'arrête pas au premier disque : deux cibles alignées
		# encaissent le même tick.
		var pierce_start := laser.gun.muzzle_position()
		var near_target := CombatTarget.new()
		near_target.configure("near", pierce_start + Vector2(0, -60), 12.0, 10)
		var far_target := CombatTarget.new()
		far_target.configure("far", pierce_start + Vector2(0, -140), 12.0, 10)
		var out_target := CombatTarget.new()
		out_target.configure("out",
			pierce_start + Vector2(0, -(laser.weapon_range + 40.0)), 12.0, 10)
		beam.beam_tick = 0
		controller.projectiles.update([near_target, far_target, out_target], [])
		_check("le faisceau traverse deux cibles alignées",
			near_target.hp < near_target.max_hp
			and far_target.hp < far_target.max_hp,
			"%d / %d" % [near_target.hp, far_target.hp])
		_check("le faisceau s'arrête à portée",
			out_target.hp == out_target.max_hp, "%d" % out_target.hp)
		# Fait avancer l'unique horloge du module jusqu'à la recharge ; le
		# projectile doit disparaître sans ajouter de hit fantôme.
		for index in range(18):
			controller.weapons.update(200 + index)
			controller.projectiles.update(controller.weapons.targets, [])
		_check("le faisceau disparaît après sa durée",
			controller.projectiles.count_by_kind("laser_beam") == 0)
		_check("recharge après le faisceau",
			laser.laser_beam_frames == 0 and laser.current_delay > 0,
			"beam=%d delay=%d" % [laser.laser_beam_frames, laser.current_delay])
		var phantom := false
		for value in controller.projectiles.hits:
			var hit := value as Dictionary
			if str(hit.get("target", "")) == controller.objective.id \
					and int(hit.get("damage", 0)) > beam.beam_damage:
				phantom = true
		_check("pas de hit fantôme à la fin du faisceau", not phantom)
	# Une cible perdue pendant la charge annule le tir ; aucune charge ne
	# repart tant que le balayage des cibles n'a pas retrouvé une cible.
	var lost_state := _default_state()
	lost_state.add_module(15, 6, "ship", Vector2i(5, 2))
	var lost_controller := _controller(lost_state)
	var lost_laser := _module_of_type(lost_controller, 15)
	lost_controller.debug_activate_objective()
	lost_controller.objective.position = lost_laser.position + Vector2(0, -120)
	lost_controller.objective.active = true
	lost_laser.gun.target = lost_controller.objective
	lost_laser.gun.angle = -PI / 2.0
	lost_laser.current_delay = 0
	lost_controller.weapons.update(1)
	_check("charge active avant perte de cible", lost_laser.laser_charge_frames > 0)
	lost_laser.gun.target = null
	lost_controller.weapons.update(2)
	_check("perte de cible : charge annulée",
		lost_laser.laser_charge_frames == 0 and lost_laser.laser_charge_total == 0
		and lost_controller.projectiles.count_by_kind("laser_beam") == 0)
	_end()


func _test_laser_integration() -> void:
	## Parcours paramétré dans la vraie boucle `GameController.step` : les six
	## niveaux 5 à 10 passent par la charge, le faisceau ou le projectile
	## standard. Le niveau 5 est le contrôle de non-régression.
	_start("boucle intégrée du laser chargé")
	for level in [6, 7, 8, 9, 10, 20, 5]:
		var state := _default_state()
		state.add_module(15, level, "ship", Vector2i(5, 2))
		var controller := _controller(state)
		var laser := _module_of_type(controller, 15)
		_check("niveau %d : module en jeu" % level, laser != null)
		if laser == null:
			continue
		controller.debug_activate_objective()
		controller.objective.position = laser.position + Vector2(0, -120)
		controller.objective.active = true
		# Assez de PV pour que le faisceau niveau 20 ne tue pas la cible et
		# que la boucle observe sa fin et la recharge.
		controller.objective.hp = 10000
		controller.objective.max_hp = 10000
		laser.gun.target = controller.objective
		laser.gun.angle = -PI / 2.0
		laser.current_delay = 0
		var expected_duration := laser.charged_laser_beam_frames()
		var charged_seen := false
		var beam_seen := false
		var beam_frames_seen := 0
		var normal_projectile_seen := false
		var beam_duration_ok := true
		var cooldown_ok := true
		var beam_ended := false
		var hp_before := controller.objective.hp
		for _frame in range(170):
			controller.step()
			if laser.laser_charge_frames > 0:
				charged_seen = true
			var beam_count := controller.projectiles.count_by_kind("laser_beam")
			if beam_count > 0:
				if not beam_seen:
					beam_seen = true
					beam_duration_ok = laser.laser_beam_frames == expected_duration
				beam_frames_seen += 1
			elif beam_seen and not beam_ended:
				beam_ended = true
				cooldown_ok = laser.current_delay > 0
				break
			for value in controller.projectiles.projectiles:
				var projectile := value as GameProjectile
				if projectile != null and projectile.owner_type == 15 \
						and projectile.kind != "laser_beam":
					normal_projectile_seen = true
		_check("niveau %d : charge dans la boucle" % level,
			charged_seen == (level >= 6), "%s" % charged_seen)
		_check("niveau %d : faisceau dans la boucle" % level,
			beam_seen == (level >= 6), "%s" % beam_seen)
		if level >= 6:
			_check("niveau %d : durée exacte dans la boucle" % level,
				beam_frames_seen == expected_duration and beam_duration_ok,
				"%d / %d" % [beam_frames_seen, expected_duration])
			_check("niveau %d : aucun projectile standard" % level,
				not normal_projectile_seen)
			_check("niveau %d : recharge après faisceau" % level, cooldown_ok)
			_check("niveau %d : dégâts du faisceau" % level,
				controller.objective.hp < hp_before,
				"%d -> %d" % [hp_before, controller.objective.hp])
		else:
			_check("niveau 5 : projectile standard conservé",
				normal_projectile_seen)
	_end()
