extends Node
## Vérification automatisée de l'étape 5 : ennemis, vagues et base-boss.
##
## Les contrôles comparent les formules et les données extraites, puis font
## tourner les mêmes objets que le jeu. Aucun rendu n'est nécessaire.

var cases: Array = []
var checks: Array = []
var failures: Array = []
var _case := ""
var _case_checks := 0
var _case_failed := 0
var db: EnemyDatabase = null
var catalog: ModuleCatalog = null


func run() -> Dictionary:
	db = EnemyDatabase.new()
	db.load_data()
	catalog = ModuleCatalog.new()
	_test_inventory()
	_test_configuration()
	_test_all_level_formulas()
	_test_waves()
	_test_aliens()
	_test_spy()
	_test_boss_structure()
	_test_boss_attacks()
	_test_projectiles()
	_test_lifecycle()
	_test_levels_and_configs()
	_test_assets()
	_test_determinism()
	return {
		"version": App.VERSION,
		"cases": cases.size(),
		"checks": checks.size(),
		"failures": failures.size(),
		"failureDetails": failures,
		"caseResults": cases,
		"ok": failures.is_empty(),
	}


func _start(name: String) -> void:
	_case = name
	_case_checks = 0
	_case_failed = 0


func _end() -> void:
	cases.append({"case": _case, "checks": _case_checks, "ok": _case_failed == 0})


func _check(label: String, condition: bool, detail: String = "") -> void:
	_case_checks += 1
	var entry := {"case": _case, "label": label, "ok": condition}
	if not detail.is_empty():
		entry["detail"] = detail
	checks.append(entry)
	if not condition:
		_case_failed += 1
		failures.append(entry)


func _state() -> ShipState:
	return ShipState.create_default(catalog)


func _controller(level_x: int = 0, state: ShipState = null) -> GameController:
	var controller := GameController.new()
	var used_state := state if state != null else _state()
	controller.setup(used_state, level_x, 0, true)
	return controller


func _test_inventory() -> void:
	_start("inventaire des ennemis")
	_check("base chargée", db != null and db.loaded)
	_check("14 profils documentés", db.profiles.size() == 14, str(db.profiles.size()))
	for profile_id in ["alien_small", "alien_middle", "alien_big", "alien_spy",
			"lair_heart", "lair_egg", "lair_shoot", "lair_base",
			"lair_beamer", "lair_ray", "lair_taker"]:
		_check("profil " + profile_id, db.has_profile(profile_id))
	var small := db.get_profile("alien_small")
	var middle := db.get_profile("alien_middle")
	var big := db.get_profile("alien_big")
	_check("taille petite 1", int(small.get("size", 0)) == 1)
	_check("taille moyenne 8", int(middle.get("size", 0)) == 8)
	_check("taille grande 64", int(big.get("size", 0)) == 64)
	_check("bounds 15/24/35", [float(small.get("bounds", 0)),
		float(middle.get("bounds", 0)), float(big.get("bounds", 0))]
		== [15.0, 24.0, 35.0])
	_check("classe Alien commune", str(small.get("as3", "")) == "gameObjects.Alien"
		and str(middle.get("as3", "")) == "gameObjects.Alien"
		and str(big.get("as3", "")) == "gameObjects.Alien")
	_check("objets alien_L/M/B", [small.get("object"), middle.get("object"),
		big.get("object")] == ["alien_L", "alien_M", "alien_B"])
	_check("animations 33/36/38", [int(small.get("texture", 0)),
		int(middle.get("texture", 0)), int(big.get("texture", 0))] == [33, 36, 38])
	var spy := db.get_profile("alien_spy")
	_check("espion AlienSpy", str(spy.get("as3", "")) == "gameObjects.AlienSpy")
	_check("espion textures 186/187/188", int(spy.get("texture", 0)) == 186
		and int(spy.get("textureAttached", 0)) == 187
		and int(spy.get("textureHead", 0)) == 188)
	for profile_id in ["lair_egg", "lair_shoot", "lair_base"]:
		var profile := db.get_profile(profile_id)
		_check(profile_id + " statique", str(profile.get("role", "")).begins_with("boss_"))
	_check("cœur HP 25", int(db.get_profile("lair_heart").get("hpBase", 0)) == 25)
	_check("œuf délai 169", int(db.get_profile("lair_egg").get("delay", 0)) == 169)
	_check("tourelle portée 1000", float(db.get_profile("lair_shoot").get("range", 0)) == 1000.0)
	_check("inventaire sérialisable", db.inventory().size() == db.profiles.size())
	_end()


func _test_configuration() -> void:
	_start("configuration Galaxy et AlienSettings")
	var configurations := {}
	for level_x in [0, 1, 2, 4, 7, 18, 30, 40, 45, 64, 127]:
		var level := LevelManager.new()
		var data := level.load_level(level_x)
		var config := EnemyLevelConfig.new()
		_check("config niveau %d" % level_x, config.configure(data, db), config.error)
		configurations[level_x] = config
	var c0 := configurations[0] as EnemyLevelConfig
	var c1 := configurations[1] as EnemyLevelConfig
	var c2 := configurations[2] as EnemyLevelConfig
	var c30 := configurations[30] as EnemyLevelConfig
	var c7 := configurations[7] as EnemyLevelConfig
	var c18 := configurations[18] as EnemyLevelConfig
	var c40 := configurations[40] as EnemyLevelConfig
	var c45 := configurations[45] as EnemyLevelConfig
	var c64 := configurations[64] as EnemyLevelConfig
	_check("niveau 0 : petit seulement", bool(c0.presence["small"])
		and not bool(c0.presence["middle"]) and not bool(c0.presence["big"]))
	_check("niveau 1 : petit seulement", bool(c1.presence["small"])
		and not bool(c1.presence["middle"]) and not bool(c1.presence["big"]))
	_check("niveau 2 : grand absent", not bool(c2.presence["big"]))
	_check("niveau 2 : moyen présent", bool(c2.presence["middle"]))
	_check("niveau 7 : trois tailles présentes", bool(c7.presence["small"])
		and bool(c7.presence["middle"]) and bool(c7.presence["big"]))
	_check("niveau 18 : petit absent, grand présent", not bool(c18.presence["small"])
		and bool(c18.presence["middle"]) and bool(c18.presence["big"]))
	_check("niveau 30 : trois tailles présentes", bool(c30.presence["small"])
		and bool(c30.presence["middle"]) and bool(c30.presence["big"]))
	_check("niveau 40 : grand absent", bool(c40.presence["small"])
		and bool(c40.presence["middle"]) and not bool(c40.presence["big"]))
	_check("niveau 45 : puissance divisée", c45.halve_power
		and is_equal_approx(c45.galaxy_power, float(26 + 45 * 20) / 2.0),
		str(c45.galaxy_power))
	var s45 := c45.settings_for("small")
	_check("niveau 45 : PV et dégâts doublés", int(s45.get("hp", 0)) % 2 == 0
		and int(s45.get("damage", 1)) % 2 == 0)
	# Wave.as : bigSide, puis smallSide, puis midSide. Le test fige les
	# tirages du niveau 30 (seed 266736) pour détecter un ordre inversé.
	var wave0 := c30.waves[0] as Dictionary
	_check("ordre des côtés de vague", int(wave0.get("bigSide", 0)) == 3241
		and int(wave0.get("smallSide", 0)) == 1272
		and int(wave0.get("middleSide", 0)) == 2512, str(wave0))
	# addSides() initial ne tire pas Random.rnd() ; le niveau 64 a assez de
	# rangées pour que ce tirage change la structure de la base.
	_check("structure de base alien", (c64.boss.get("parts", []) as Array).size() == 29
		and (c64.boss.get("sideParts", []) as Array).size() == 8,
		"parts=%d sides=%d" % [(c64.boss.get("parts", []) as Array).size(),
			(c64.boss.get("sideParts", []) as Array).size()])
	_check("niveau 30 : petites settings", c30.settings.has("small"))
	_check("niveau 30 : aucune erreur", c30.error.is_empty(), c30.error)
	var s0 := c0.settings_for("small")
	_check("HP petit niveau 0", int(s0.get("hp", 0)) == 1)
	var s30 := c30.settings_for("small")
	_check("HP petit niveau 30", int(s30.get("hp", 0)) == 4, str(s30.get("hp")))
	var middle := c30.settings_for("middle") if c30.settings.has("middle") else {}
	if not middle.is_empty():
		_check("HP moyen = 4 × niveau", int(middle.get("hp", 0)) == 16,
			str(middle.get("hp")))
	var big := c30.settings_for("big") if c30.settings.has("big") else {}
	if not big.is_empty():
		_check("HP grand = 32 × niveau", int(big.get("hp", 0)) == 128,
			str(big.get("hp")))
		_check("dégâts grand", int(big.get("damage", 0)) >= 7)
		_check("portée grand", int(big.get("range", 0)) >= 80)
	_check("wavePower borne", float(s0.get("wavePower", 0)) >= 0.05
		and float(s0.get("wavePower", 0)) <= 0.35)
	_check("waveFrequ borne", float(s0.get("waveFrequ", 0)) >= 0.02)
	_check("vitesse minimale", float(s0.get("speed", 0)) >= 0.02)
	_check("cadence minimale", float(s0.get("attackSpeed", 0)) >= 0.04)
	var small_appearance := c0.appearance_for("small")
	_check("attackPoint généré", float(s0.get("attackPoint", 0))
		== float(int(small_appearance.get("attackPoint", 0)))
		and float(s0.get("attackPoint", 0)) != 15.0, str(s0.get("attackPoint")))
	_check("apparence alien générée", small_appearance.get("texture") != null)
	_check("attackPoint = apparence", is_equal_approx(float(s0.get("attackPoint", 0)),
		float(small_appearance.get("attackPoint", 0))))
	var appearance_seeds_c0 := _reference_appearance_seeds(int(c0.seed_value))
	_check("flux cou/yeux niveau 0", int(small_appearance.get("neckSeed", -1))
		== int(appearance_seeds_c0.get("neck", -2))
		and int(small_appearance.get("eyesSeed", -1))
		== int(appearance_seeds_c0.get("eyes", -2)), str(appearance_seeds_c0))
	var other_appearance := c7.appearance_for("small")
	_check("apparences différentes par niveau", small_appearance.get("texture") != null
		and other_appearance.get("texture") != null
		and (small_appearance["texture"] as Texture2D).get_image().get_data()
			!= (other_appearance["texture"] as Texture2D).get_image().get_data())
	var appearance_seeds_c7 := _reference_appearance_seeds(int(c7.seed_value))
	var c7_middle := c7.appearance_for("middle")
	var c7_big := c7.appearance_for("big")
	_check("apparences des trois tailles", other_appearance.get("texture") != null
		and c7_middle.get("texture") != null and c7_big.get("texture") != null)
	_check("flux cou/yeux niveau 7", int(other_appearance.get("neckSeed", -1))
		== int(appearance_seeds_c7.get("neck", -2))
		and int(other_appearance.get("eyesSeed", -1))
		== int(appearance_seeds_c7.get("eyes", -2))
		and int(c7_big.get("eyesSeed", -1)) == int(appearance_seeds_c7.get("eyes", -2)))
	_check("main du grand alien tirée", c7_big.has("handSeed")
		and c7_big.get("handTexture") != null)
	var c7_small_size := (other_appearance["texture"] as Texture2D).get_size()
	var c7_middle_size := (c7_middle["texture"] as Texture2D).get_size()
	var c7_big_size := (c7_big["texture"] as Texture2D).get_size()
	_check("tailles des corps générés", c7_small_size == Vector2(64, 64)
		and c7_middle_size == Vector2(128, 128)
		and c7_big_size == Vector2(128, 128),
		"%s %s %s" % [c7_small_size, c7_middle_size, c7_big_size])
	_check("taille settings", int(s0.get("size", 0)) == 1)
	_check("bulletType 2..17", c0.bullet_type >= 2 and c0.bullet_type <= 17,
		str(c0.bullet_type))
	_check("vitesses cible globales", c0.global_target_speed1 != 0.0
		and c0.global_target_speed2 > 0.0)
	_check("ressources niveau 0 = 6", c0.resource_spawn_quantity == 6)
	_check("ressources niveau 2 = 16", (configurations[2] as EnemyLevelConfig).resource_spawn_quantity == 16)
	_check("ressources niveau 30 = 90", c30.resource_spawn_quantity == 90)
	for level_x in [0, 30, 127]:
		var config := configurations[level_x] as EnemyLevelConfig
		_check("2 ou 3 vagues niveau %d" % level_x,
			config.waves.size() == 2 or config.waves.size() == 3, str(config.waves.size()))
		var sorted := true
		var previous := -1.0
		for wave in config.waves:
			if float(wave.get("trigger", 0)) < previous:
				sorted = false
			previous = float(wave.get("trigger", 0))
		_check("vagues triées niveau %d" % level_x, sorted)
		_check("vague globale niveau %d" % level_x,
			not config.global_wave.is_empty()
			and absf(float(config.global_wave.get("trigger", 0)) - config.galaxy_size / 10.0) < 0.01)
		_check("puissance globale non négative niveau %d" % level_x,
			int(config.global_wave.get("power", -1)) >= 0)
	var duplicate := EnemyLevelConfig.new()
	duplicate.configure(c30.level_data, db)
	_check("même seed = même plan", duplicate.summary()["waves"] == c30.summary()["waves"])
	_check("même seed = même boss", duplicate.summary()["boss"] == c30.summary()["boss"])
	_end()


func _test_all_level_formulas() -> void:
	_start("formules AS3 des 128 niveaux")
	var level_manager := LevelManager.new()
	var presence_mismatches: Array = []
	var base_power_mismatches: Array = []
	var halving_mismatches: Array = []
	var power_mismatches: Array = []
	var multiply_mismatches: Array = []
	var boss_part_mismatches: Array = []
	var boss_side_mismatches: Array = []
	var boss_variant_mismatches: Array = []
	var all_three := 0
	var checked := 0
	for level_x in range(128):
		var data := level_manager.load_level(level_x)
		if data.is_empty():
			presence_mismatches.append("%d: données absentes" % level_x)
			continue
		var seed_value := int(data.get("seed", 0))
		var raw := EnemyLevelConfig.new()
		var scaled := EnemyLevelConfig.new()
		var raw_ok := raw.configure(data, db, false, false)
		var scaled_ok := scaled.configure(data, db, false, true)
		if not raw_ok or not scaled_ok:
			presence_mismatches.append("%d: configuration en échec" % level_x)
			continue
		checked += 1

		var expected_presence := _reference_presence(level_x, seed_value)
		var presence_ok := bool(raw.presence["small"]) == bool(expected_presence["small"])
		presence_ok = presence_ok and bool(raw.presence["middle"]) == bool(expected_presence["middle"])
		presence_ok = presence_ok and bool(raw.presence["big"]) == bool(expected_presence["big"])
		if not presence_ok:
			presence_mismatches.append("%d: %s != %s" % [level_x, raw.presence, expected_presence])
		if bool(raw.presence["small"]) and bool(raw.presence["middle"]) and bool(raw.presence["big"]):
			all_three += 1

		var base_power := float(26 + level_x * 20)
		if not is_equal_approx(float(raw.galaxy_power), base_power):
			base_power_mismatches.append("%d: %.1f != %.1f" % [level_x,
				float(raw.galaxy_power), base_power])

		var should_halve := _reference_halves_power(level_x, seed_value)
		if bool(raw.halve_power) or (bool(scaled.halve_power) != should_halve):
			halving_mismatches.append("%d: %s attendu" % [level_x, should_halve])
		var expected_power := base_power / (2.0 if should_halve else 1.0)
		if not is_equal_approx(float(scaled.galaxy_power), expected_power):
			power_mismatches.append("%d: %.1f != %.1f" % [level_x,
				float(scaled.galaxy_power), expected_power])

		var factor := 2 if should_halve else 1
		for key in raw.settings:
			if not scaled.settings.has(key):
				multiply_mismatches.append("%d: setting %s absent" % [level_x, key])
				continue
			var raw_entry := raw.settings[key] as Dictionary
			var scaled_entry := scaled.settings[key] as Dictionary
			if int(scaled_entry.get("damage", 0)) != int(raw_entry.get("damage", 0)) * factor \
					or int(scaled_entry.get("hp", 0)) != int(raw_entry.get("hp", 0)) * factor:
				multiply_mismatches.append("%d: setting %s" % [level_x, key])
		if raw.settings.size() != scaled.settings.size():
			multiply_mismatches.append("%d: nombre de settings" % level_x)

		# Même comparaison pour la base : parties, miroirs et variantes.
		var expected_boss := _reference_boss(level_x)
		var actual_parts := raw.boss.get("parts", []) as Array
		var expected_parts := expected_boss.get("parts", []) as Array
		if _boss_part_signature(actual_parts) != _boss_part_signature(expected_parts):
			boss_part_mismatches.append("%d: %d/%d parties" % [level_x,
				actual_parts.size(), expected_parts.size()])
		var actual_sides := raw.boss.get("sideParts", []) as Array
		var expected_sides := expected_boss.get("sideParts", []) as Array
		if _boss_side_signature(actual_sides) != _boss_side_signature(expected_sides):
			boss_side_mismatches.append("%d: %d/%d côtés" % [level_x,
				actual_sides.size(), expected_sides.size()])
		if int(raw.boss.get("baseBlocks", -1)) != int(expected_boss.get("baseBlocks", -2)) \
				or str(raw.boss.get("interior", "")) != str(expected_boss.get("interior", "x")) \
				or str(raw.boss.get("sideKey", "")) != str(expected_boss.get("sideKey", "x")) \
				or int(raw.boss.get("rngState", -1)) != int(expected_boss.get("rngState", -2)):
			boss_variant_mismatches.append("%d" % level_x)

	_check("128 niveaux comparés", checked == 128, str(checked))
	_check("présence des 128 niveaux = formule AS3",
		presence_mismatches.is_empty(), _mismatch_detail(presence_mismatches))
	_check("77 niveaux avec les trois tailles", all_three == 77, str(all_three))
	_check("puissance de base = 26 + 20 × niveau",
		base_power_mismatches.is_empty(), _mismatch_detail(base_power_mismatches))
	_check("halving déterministe > 40", halving_mismatches.is_empty(),
		_mismatch_detail(halving_mismatches))
	_check("galaxyPower = base / 2 si halved", power_mismatches.is_empty(),
		_mismatch_detail(power_mismatches))
	_check("multiply(2) sur PV et dégâts", multiply_mismatches.is_empty(),
		_mismatch_detail(multiply_mismatches))
	_check("parties des bases = AlienBaseGenerator",
		boss_part_mismatches.is_empty(), _mismatch_detail(boss_part_mismatches))
	_check("côtés des bases = AlienBaseGenerator",
		boss_side_mismatches.is_empty(), _mismatch_detail(boss_side_mismatches))
	_check("variantes intérieures des bases", boss_variant_mismatches.is_empty(),
		_mismatch_detail(boss_variant_mismatches))
	_end()


func _reference_appearance_seeds(seed_value: int) -> Dictionary:
	# Galaxy.recreateTextures : 6 rnd() de décor, 1 g() de tileset, 6 rnd()
	# de aliensColor, puis g() du cou et g() des yeux.
	var rng := AS3Random.new(seed_value + 1332)
	for _index in range(6):
		rng.rnd()
	rng.g()
	for _index in range(6):
		rng.rnd()
	return {"neck": rng.g(), "eyes": rng.g()}


func _reference_boss(level_x: int) -> Dictionary:
	# Modèle indépendant de AlienBaseGenerator.generateBaseHere pour les
	# 128 niveaux principaux (y = 0). Il ne cherche pas le terrain : il fige
	# les 128 positions de la lair utilisées par les niveaux.
	var rng := AS3Random.new(level_x * 17 + 266226)
	var count_parts := -1
	count_parts += mini(int(level_x / 2.0), 5)
	count_parts += mini(int(level_x / 8.0), 5)
	count_parts += mini(int(level_x / 16.0), 5)
	count_parts += mini(int(level_x / 32.0), 5)
	var stack_parts: Array = []
	var base_blocks := 0
	for _index in range(maxi(0, count_parts)):
		var roll := rng.g() & 0xFF
		if roll < 50:
			stack_parts.append("lair_egg")
		elif roll < 170:
			stack_parts.append("lair_shoot")
		else:
			base_blocks += 1
	if level_x > 1:
		stack_parts.insert(rng.g() % (stack_parts.size() + 1), "lair_shoot")
	var ordered: Array = []
	for index in range(stack_parts.size() - 1, -1, -1):
		ordered.append(stack_parts[index])
	for _index in range(base_blocks):
		ordered.append("lair_base")
	var parts: Array = []
	var sides: Array = []
	var cur_x := 1
	var cur_y := 0
	var latest_x := 0
	var latest_y := 0
	var first_side := true
	for profile_id in ordered:
		parts.append({"profile": profile_id,
			"offset": [float(cur_x * 60), float(cur_y * 55)]})
		if cur_x != 0:
			parts.append({"profile": profile_id,
				"offset": [float(-cur_x * 60), float(cur_y * 55)]})
		if cur_y != latest_y:
			first_side = _reference_add_side(sides, latest_x, latest_y, rng, first_side)
			latest_y = cur_y
		latest_x = cur_x
		cur_x += 1
		var row_limit := 2 + rng.g() % maxi(1, mini(6, 2 + int(level_x / 8.0)))
		if cur_x > row_limit:
			cur_x = 0
			cur_y += 1
	first_side = _reference_add_side(sides, latest_x, latest_y, rng, first_side)
	var interior_count := mini(6, 3 + int(level_x / 3.0))
	var interior_index := level_x % interior_count
	var interior := "lair_i_p2"
	match interior_index:
		0:
			interior = "lair_i_p2"
		1:
			interior = "lair_i_t"
		2:
			interior = "lair_i_p"
		3:
			interior = "lair_i_p3"
		4:
			interior = "lair_i_p4"
		_:
			interior = "lair_i_p5"
	var side_count := mini(5, 2 + int(level_x / 3.0))
	var side_index := level_x % side_count
	var side_key := ""
	match side_index:
		1:
			side_key = "2"
		2:
			side_key = "3"
		3:
			side_key = "4"
		4:
			side_key = "5"
	return {"parts": parts, "sideParts": sides, "baseBlocks": base_blocks,
		"interior": interior, "sideKey": side_key, "rngState": rng.state}


func _reference_add_side(sides: Array, latest_x: int, latest_y: int,
		rng: AS3Random, first_side: bool) -> bool:
	if not first_side:
		rng.rnd()
	sides.append({"side": "left", "offset": [-latest_x * 60 - 45, latest_y * 55],
		"scaleX": 1.0})
	sides.append({"side": "right", "offset": [latest_x * 60 + 45, latest_y * 55],
		"scaleX": -1.0})
	return false


func _boss_part_signature(parts: Array) -> Array:
	var result: Array = []
	for value in parts:
		var entry := value as Dictionary
		var offset := entry.get("offset", [0, 0]) as Array
		result.append("%s@%s,%s" % [str(entry.get("profile", "")),
			str(offset[0] if offset.size() > 0 else 0),
			str(offset[1] if offset.size() > 1 else 0)])
	return result


func _boss_side_signature(sides: Array) -> Array:
	var result: Array = []
	for value in sides:
		var entry := value as Dictionary
		var offset := entry.get("offset", [0, 0]) as Array
		result.append("%s@%s,%s sx=%s" % [str(entry.get("side", "")),
			str(offset[0] if offset.size() > 0 else 0),
			str(offset[1] if offset.size() > 1 else 0), str(entry.get("scaleX", 1.0))])
	return result


func _reference_presence(level_x: int, seed_value: int) -> Dictionary:
	var expected := {"small": true, "middle": true, "big": true}
	var rng := AS3Random.new(seed_value)
	if level_x >= 4:
		var count := int(rng.g() & 7)
		count = int(count * count / 18.0)
		while count > 0:
			var roll := rng.g() & 0x7F
			if roll < 42:
				expected["small"] = false
			elif roll < 84:
				expected["middle"] = false
			else:
				expected["big"] = false
			count -= 1
	elif level_x >= 2:
		expected["big"] = false
	else:
		expected["big"] = false
		expected["middle"] = false
	return expected


func _reference_halves_power(level_x: int, seed_value: int) -> bool:
	# Référence indépendante de l'intention déterministe du halving : le
	# `Math.random() % level > 40` AS3 est impossible, on teste la formule
	# `rnd() * level > 40` avec le décalage de flux séparé.
	if level_x <= 0:
		return false
	var rng := AS3Random.new(seed_value + 0x51ED)
	return rng.rnd() * float(level_x) > 40.0


func _mismatch_detail(mismatches: Array) -> String:
	if mismatches.is_empty():
		return "0 écart"
	var count := mini(5, mismatches.size())
	return "%d écarts : %s" % [mismatches.size(), str(mismatches.slice(0, count))]


func _test_waves() -> void:
	_start("vagues et apparitions")
	var level := LevelManager.new()
	var data := level.load_level(30)
	var config := EnemyLevelConfig.new()
	config.configure(data, db)
	var manager := WaveManager.new()
	manager.setup(config)
	var spawned: Array = []
	manager.spawn_callback = func(kind: String, _side: int, _offset: float) -> void:
		spawned.append(kind)
	manager.population_callback = func() -> int:
		return spawned.size()
	manager.update(0.0)
	_check("aucune vague à la progression 0", spawned.is_empty())
	_check("bannière vide", manager.wave_banner.is_empty())
	manager.update(config.galaxy_size + 1000.0)
	_check("première vague déclenchée", not manager.events.is_empty())
	_check("bannière WAVE 1", manager.wave_banner == "WAVE 1", manager.wave_banner)
	_check("verrou caméra 35", manager.camera_lock_frames <= 35)
	for _index in range(12):
		manager.update(config.galaxy_size + 1000.0)
	var has_started := false
	var has_cleared := false
	var has_global := false
	for event in manager.events:
		if str(event.get("type", "")) == "wave_started":
			has_started = true
		if str(event.get("type", "")) == "wave_cleared":
			has_cleared = true
		if str(event.get("type", "")) == "global_wave_started":
			has_global = true
	_check("événement wave_started", has_started)
	_check("événement wave_cleared", has_cleared)
	_check("vague globale déclenchée", has_global)
	_check("apparitions non vides", not spawned.is_empty(), str(spawned.size()))
	var valid := true
	for kind in spawned:
		if str(kind) not in ["small", "middle", "big"]:
			valid = false
	_check("types d'apparition valides", valid)
	_check("plafond local 130", manager.local_spawned <= 130,
		str(manager.local_spawned))
	_check("vague globale une par frame", manager.global_spawned <= 13,
		str(manager.global_spawned))
	var remaining := int(manager.global_pending.get("big", 0)) \
		+ int(manager.global_pending.get("middle", 0)) \
		+ int(manager.global_pending.get("small", 0))
	_check("compteurs globaux cohérents", remaining >= 0)
	_check("config et exécution séparées", manager.config != null
		and manager.local_waves.size() == config.waves.size())
	var first := manager.events[0] as Dictionary
	_check("premier événement vague", str(first.get("type", "")) == "wave_started")
	_check("trigger dans la galaxie", float(first.get("frameProgress", 0)) >= 0.0)
	_end()


func _test_aliens() -> void:
	_start("déplacements et comportements Alien")
	var controller := _controller(0)
	_check("contrôleur créé", controller != null and controller.enemies != null)
	if controller == null:
		_end()
		return
	var profile := db.get_profile("alien_small")
	var settings := controller.enemies.config.settings_for("small")
	settings["range"] = 500
	settings["delay"] = 1
	settings["isShoot"] = false
	settings["isCamicadze"] = false
	var alien := controller.enemies.spawn_alien(profile, settings,
		controller.ship.position + Vector2(100, 0))
	_check("alien créé", alien != null)
	if alien == null:
		_end()
		return
	_check("identité", alien.profile_id == "alien_small" and alien.size == 1)
	_check("PV", alien.hp == 1)
	_check("bounds", alien.bounds == 15.0)
	_check("cible enregistrée", controller.weapons.targets.has(alien))
	alien.phase = TAU - 0.01
	var before := alien.position
	for _index in range(30):
		controller.enemies.update(controller.state.time_frames + _index)
	_check("déplacement", alien.position.distance_to(before) > 0.0)
	_check("cible acquise", alien.target != null or alien.age > 0)
	var heading := alien.velocity.length()
	_check("vitesse bornée", heading < 200.0)
	alien.take_damage(1)
	_check("destruction alien", alien.dead and not alien.alive())
	controller.enemies.post_projectiles(controller.state.time_frames)
	_check("alien retiré", not controller.enemies.enemies.has(alien))
	_check("cible retirée", not controller.weapons.targets.has(alien))
	_check("score incrémenté", controller.state.score == 1)
	_check("compteur de destruction", controller.state.enemies_destroyed == 1)
	_check("événement de destruction", _has_event(controller.enemies.events, "enemy_destroyed"))
	# Les trois tailles utilisent la même classe et des settings différents.
	for size_id in ["alien_middle", "alien_big"]:
		var profile_value := db.get_profile(size_id)
		var settings_value := controller.enemies.config.settings_for(
			"middle" if size_id == "alien_middle" else "big")
		if settings_value.is_empty():
			continue
		var other := controller.enemies.spawn_alien(profile_value, settings_value,
			Vector2(400, 500))
		_check(size_id + " même classe", other != null and other.as3_class == "gameObjects.Alien")
		_check(size_id + " taille", other.size == int(profile_value.get("size", 0)))
	_check("grands bras documentés", db.get_profile("alien_big").get("parts") == [40, 42])
	_end()


func _test_spy() -> void:
	_start("espion alien")
	var controller := _controller(0)
	var spy := controller.enemies.spawn_spy(controller.ship.position + Vector2(80, 0))
	_check("espion créé", spy != null)
	_check("PV espion", spy.hp == 5)
	_check("phase initiale", spy.phase == 0)
	var context := controller.enemies._context(controller.state.time_frames)
	context["frame"] = 6
	context["camera"] = controller.camera
	spy.update_logic(context)
	_check("cible détectée", spy.target != null)
	if spy.target == null:
		spy.target = controller.enemies.module_targets[0]
	_check("phase approche", spy.phase == 1)
	for _index in range(40):
		spy.update_logic(context)
	_check("accroché", spy.phase == 2, str(spy.phase))
	_check("module ralenti", spy.target.module.delay >= 200)
	_check("événement d'accroche", _has_event(controller.enemies.events, "spy_attached"))
	var attached_target := spy.target
	for _index in range(2500):
		spy.update_logic(context)
		if spy.dead or spy.target == null:
			break
	_check("dégâts ou mort de l'espion", spy.dead or attached_target.module.hp < 22)
	spy.take_damage(spy.hp)
	controller.enemies.post_projectiles(controller.state.time_frames)
	_check("espion retiré", not controller.enemies.spies.has(spy))
	_check("trois explosions", controller.projectiles.effects.size() >= 3)
	_end()


func _test_boss_structure() -> void:
	_start("base-boss et phases")
	var controller := _controller(0)
	_check("cœur présent", controller.objective != null)
	_check("cœur initialement dormant", controller.enemies.boss.phase == 0)
	_check("parties non ciblables", not controller.objective.is_targetable())
	var part_count_zero := controller.enemies.boss.parts.size()
	_check("niveau 0 sans partie", part_count_zero == 0, str(part_count_zero))
	controller.debug_activate_boss()
	_check("phase active", controller.enemies.boss.phase == 2)
	_check("cœur ciblable", controller.objective.is_targetable())
	_check("caméra verrouillée", bool(controller.enemies.camera_lock().get("locked", false)))
	_check("deux faisceaux p2", controller.enemies.boss.beams.size() == 2,
		str(controller.enemies.boss.beams.size()))
	_check("aucun rayon niveau 0", controller.enemies.boss.rays.is_empty())
	var target: Vector2 = controller.enemies.camera_lock().get("target", Vector2.ZERO)
	var expected := controller.objective.position - Vector2(375, 40)
	_check("cadrage cœur", target.is_equal_approx(expected), str(target))
	# La barre de vie doit rester dans l'écran malgré le cadrage du cœur à 40 px
	# du haut : elle est dessinée sous le sprite.
	var stage := Rect2(Vector2.ZERO, Vector2(820, 480))
	var bar := GameView.boss_bar_rect(Vector2(375, 40))
	_check("barre de vie du boss à l'écran", stage.encloses(bar), str(bar))
	_check("barre de vie sous le cœur", bar.position.y > 40.0, str(bar))
	# Niveau 30 : parties, tourelles et œufs.
	var high := _controller(30)
	_check("base niveau 30 peuplée", high.enemies.boss.parts.size() >= 1,
		str(high.enemies.boss.parts.size()))
	for value in high.enemies.boss.parts:
		var part := value as BossPart
		_check("partie dormante " + part.profile_id, not part.is_targetable())
	_check("parties dormantes non ciblables",
		high.enemies.boss.active_part_count() == 0)
	high.debug_activate_boss()
	_check("parties activées", high.enemies.boss.active_part_count() > 0)
	for value in high.enemies.boss.parts:
		var part := value as BossPart
		_check("PV partie niveau", part.max_hp >= int(part.to_dict().get("maxHp", 1)))
		var applied := part.take_damage(1)
		_check("dégâts partie " + part.profile_id, applied == 1)
		break
	# Verrou de vague : le cœur n'est pas encore une cible.
	var gated := _controller(1)
	gated.enemies.waves.camera_lock_frames = 1
	gated.objective.activated = true
	gated.objective.active = true
	gated.enemies.boss.update(1, gated.enemies._context(1))
	_check("activation retardée par verrou", gated.enemies.boss.phase == 0)
	_check("cœur non ciblable sous verrou", not gated.objective.is_targetable())
	gated.enemies.waves.camera_lock_frames = 0
	gated.enemies.boss.update(2, gated.enemies._context(2))
	_check("activation après verrou", gated.enemies.boss.phase == 2)
	_check("fin de combat", gated.enemies.boss.phase_name() == "active")
	_end()


func _test_boss_attacks() -> void:
	_start("attaques de la base")
	# Tourelle : projectile vers un module.
	var shooter_controller := _controller(0)
	shooter_controller.debug_place_ship(shooter_controller.objective.position + Vector2(0, 160))
	for value in shooter_controller.enemies.module_targets:
		(value as ShipModuleTarget).sync()
	shooter_controller.debug_activate_boss()
	var part := BossPart.new()
	var profile := db.get_profile("lair_shoot")
	part.setup_part(profile, shooter_controller.objective.position + Vector2(40, 0), 0)
	part.activate()
	part.current_attack_delay = 0
	shooter_controller.enemies.boss.parts.append(part)
	var shots_before := shooter_controller.projectiles.enemy_shots
	var shoot_context := shooter_controller.enemies._context(1)
	shooter_controller.enemies.boss.update(1, shoot_context)
	_check("tourelle tire", shooter_controller.projectiles.enemy_shots > shots_before)
	_check("événement tir de base", _has_event(shooter_controller.enemies.boss.attack_events, "lair_shot"))
	# Œuf : apparition d'un petit alien.
	var egg := BossPart.new()
	egg.setup_part(db.get_profile("lair_egg"), shooter_controller.objective.position + Vector2(-40, 0), 0)
	egg.activate()
	egg.current_attack_delay = 0
	shooter_controller.enemies.boss.parts.append(egg)
	var population_before := shooter_controller.enemies.enemies.size()
	shooter_controller.enemies.boss.update(2, shooter_controller.enemies._context(2))
	_check("œuf pond", shooter_controller.enemies.enemies.size() > population_before
		or _has_event(shooter_controller.enemies.events, "egg_spawned"))
	# Faisceau : dégâts au point d'impact.
	var beam_controller := _controller(0)
	beam_controller.debug_activate_boss()
	var boss := beam_controller.enemies.boss
	boss._update_beams(0)
	var beam := boss.beams[0] as Dictionary
	var endpoint: Vector2 = beam.get("end", Vector2.ZERO)
	var module_target := beam_controller.enemies.module_targets[0] as ShipModuleTarget
	beam_controller.ship.position = endpoint - module_target.module.local_offset
	beam_controller.ship.update_module_positions()
	for value in beam_controller.enemies.module_targets:
		(value as ShipModuleTarget).sync()
	beam["damageDelay"] = 0
	var module_hp := module_target.module.hp
	boss.update(1, beam_controller.enemies._context(1))
	_check("faisceau blesse un module", module_target.module.hp < module_hp,
		"%d -> %d" % [module_hp, module_target.module.hp])
	_check("délai faisceau", int(beam.get("damageDelay", 0)) >= 1)
	# Rayon : côté 4. On cherche un niveau qui utilise cette variante.
	var ray_controller: GameController = null
	var ray_level := -1
	for level_x in range(4, 40):
		var candidate := _controller(level_x)
		if int(candidate.enemies.boss.plan.get("rayCount", 0)) > 0:
			ray_controller = candidate
			ray_level = level_x
			break
	_check("variante rayon trouvée", ray_controller != null, str(ray_level))
	if ray_controller != null:
		ray_controller.debug_activate_boss()
		ray_controller.enemies.boss._update_rays(1)
		_check("rayons construits", ray_controller.enemies.boss.rays.size() == 2)
		var ray := ray_controller.enemies.boss.rays[0] as Dictionary
		ray["firing"] = true
		ray["timer"] = 100
		ray["damageDelay"] = 0
		ray_controller.enemies.boss._update_rays(2)
		_check("rayon en tir", bool(ray.get("firing", false)))
	# Bras ravisseur niveau 1.
	var taker_controller := _controller(1)
	taker_controller.debug_activate_boss()
	_check("bras ravisseur présent", not taker_controller.enemies.boss.taker.is_empty())
	var taker := taker_controller.enemies.boss.taker
	taker["timer"] = 0
	for _index in range(800):
		taker_controller.enemies.boss.update(_index + 1,
			taker_controller.enemies._context(_index + 1))
		if _has_event(taker_controller.enemies.boss.attack_events, "taker_destroyed"):
			break
	_check("bras détruit un module",
		_has_event(taker_controller.enemies.boss.attack_events, "taker_destroyed"))
	# Fréquence cardiaque dépendante des PV.
	var heart_controller := _controller(0)
	heart_controller.debug_activate_boss()
	heart_controller.objective.take_damage(10)
	heart_controller.enemies.boss.update(1, heart_controller.enemies._context(1))
	var frequency := heart_controller.enemies.boss.beam_frequency
	_check("fréquence cardiaque < 1e9", frequency < 1000000000.0, str(frequency))
	_check("fréquence cardiaque formule", absf(frequency
		- (pow(heart_controller.objective.health_ratio(), 2.0) * 200.0 + 10.0)) < 0.001)
	_end()


func _test_projectiles() -> void:
	_start("projectiles ennemis")
	var controller := _controller(0)
	var module_target := controller.enemies.module_targets[0] as ShipModuleTarget
	var hp_before := module_target.module.hp
	var projectile := controller.projectiles.spawn_enemy_projectile(
		module_target.position, 0.0, 2, 3, module_target)
	_check("projectile ennemi créé", projectile != null and projectile.is_enemy)
	if projectile == null:
		_end()
		return
	_check("type ennemi", projectile.kind == "enemy_bullet")
	_check("propriétaire ennemi", projectile.owner_type == -1)
	_check("cible module", projectile.target == module_target)
	var enemy_count := controller.projectiles.count_by_kind("enemy_bullet")
	_check("comptage projectiles ennemis", enemy_count >= 1)
	controller.projectiles.update(controller.weapons.targets)
	_check("module endommagé par tir ennemi", module_target.module.hp < hp_before,
		"%d -> %d" % [hp_before, module_target.module.hp])
	_check("résumé inclut les tirs ennemis", int(controller.projectiles.summary().get("enemyShots", 0)) >= 1)
	# Un tir du joueur touche et détruit un alien, avec recul.
	var alien := controller.enemies.spawn_alien(db.get_profile("alien_small"),
		controller.enemies.config.settings_for("small"),
		controller.ship.position + Vector2(160, 0))
	alien.velocity = Vector2.ZERO
	var velocity_before := alien.velocity
	var bullet := controller.projectiles.spawn_test_bullet(
		alien.position, 0.0, 1, 0, alien)
	_check("balle joueur", bullet != null and not bullet.is_enemy)
	controller.projectiles.update(controller.weapons.targets)
	_check("alien touché", alien.dead or alien.velocity != velocity_before)
	controller.enemies.post_projectiles(1)
	_check("score alien", controller.state.score >= 1)
	_check("champ de collision", alien.bounds == 15.0)
	_end()


func _test_lifecycle() -> void:
	_start("cycle de vie et performances")
	var controller := _controller(0)
	var created := 0
	for index in range(150):
		var alien := controller.enemies.spawn_alien(db.get_profile("alien_small"),
			controller.enemies.config.settings_for("small"),
			Vector2(index % 700, 500))
		if alien != null:
			created += 1
	_check("plafond de population", controller.enemies.enemies.size() <= 130,
		str(controller.enemies.enemies.size()))
	_check("créations comptées", created == controller.enemies.enemies.size())
	var projectiles_before := controller.projectiles.projectiles.size()
	for index in range(600):
		controller.projectiles.spawn_test_bullet(Vector2(10, 10), 0.0, 1, 0, null)
	_check("plafond projectiles", controller.projectiles.projectiles.size() <= 512,
		str(controller.projectiles.projectiles.size()))
	_check("pas de croissance illimitée", controller.projectiles.projectiles.size()
		>= projectiles_before)
	# Destruction totale : toutes les cibles doivent être retirées.
	for value in controller.enemies.enemies.duplicate():
		(value as EnemyAlien).take_damage(999)
	controller.enemies.post_projectiles(2)
	_check("ennemis nettoyés", controller.enemies.enemies.is_empty())
	_check("cibles nettoyées", controller.weapons.targets.size() == 1)
	var summary := controller.enemies.summary()
	_check("résumé sérialisable", summary.has("config") and summary.has("boss")
		and summary.has("waves"))
	_check("pas de nœud de scène par ennemi", controller.enemies.enemies is Array)
	_end()


func _test_levels_and_configs() -> void:
	_start("plusieurs niveaux et configurations")
	for level_x in [0, 2, 4, 30, 64, 127]:
		var controller := _controller(level_x)
		var ok := controller != null and controller.enemies != null
		_check("niveau %d intégré" % level_x, ok)
		if not ok:
			continue
		_check("niveau %d configuré" % level_x,
			controller.enemies.config.level_number == level_x)
		for _index in range(8):
			controller.step()
		_check("niveau %d jouable" % level_x, controller.state.is_playing()
			or controller.state.is_finished())
		_check("niveau %d caméra" % level_x, controller.camera.length() >= 0.0)
	var states := [
		ShipState.create_default(catalog),
		ShipState.create_demo(catalog),
		ShipState.create_catalog_demo(catalog),
	]
	var config_case := 0
	for source in states:
		var controller := _controller(4, source)
		_check("configuration vaisseau %d" % config_case,
			controller != null and controller.enemies != null)
		config_case += 1
	var c4 := _controller(4)
	_check("base niveau 4 construite", c4.enemies.boss.plan.get("interior", "") != "")
	_check("parties niveau 4", c4.enemies.boss.parts.size() >= 1,
		str(c4.enemies.boss.parts.size()))
	_check("ciblage du cœur enregistré", c4.weapons.targets.has(c4.objective))
	_end()


func _test_assets() -> void:
	_start("ressources graphiques ennemies")
	for animation_id in [33, 36, 38, 40, 42, 82, 83, 117, 118, 121, 122,
			123, 124, 125, 126, 127, 176, 177, 183, 184, 186, 187, 188]:
		var texture := HangarAssets.texture(animation_id, 0)
		_check("texture %d" % animation_id, texture != null)
	var alien := db.get_profile("alien_big")
	for part in alien.get("parts", []):
		_check("main animation %d" % int(part), HangarAssets.texture(int(part), 0) != null)
	for animation_id in [121, 122, 123]:
		var profile := db.get_profile("lair_egg" if animation_id == 121
			else ("lair_shoot" if animation_id == 122 else "lair_base"))
		_check("animation partie %d" % animation_id,
			HangarAssets.texture(int(profile.get("texture", 0)), 1) != null)
	_check("police de bannière", HangarAssets.font() != null)
	_end()


func _test_determinism() -> void:
	_start("déterminisme et répétabilité")
	var a := _controller(30)
	var b := _controller(30)
	_check("mêmes vagues", a.enemies.config.waves == b.enemies.config.waves)
	_check("même boss", a.enemies.config.boss == b.enemies.config.boss)
	_check("même caméra initiale", a.camera.is_equal_approx(b.camera))
	_check("même nombre de parties", a.enemies.boss.parts.size() == b.enemies.boss.parts.size())
	var alien_a := a.enemies.spawn_alien(db.get_profile("alien_small"),
		a.enemies.config.settings_for("small"), Vector2(100, a.camera.y + 100))
	var alien_b := b.enemies.spawn_alien(db.get_profile("alien_small"),
		b.enemies.config.settings_for("small"), Vector2(100, b.camera.y + 100))
	_check("mêmes paramètres alien", alien_a != null and alien_b != null
		and alien_a.hp == alien_b.hp and alien_a.speed == alien_b.speed
		and alien_a.attack_speed == alien_b.attack_speed
		and alien_a.delay == alien_b.delay)
	_check("seed fixe", a.enemies.config.seed_value == b.enemies.config.seed_value)
	_end()


func _has_event(events: Array, kind: String) -> bool:
	for value in events:
		if value is Dictionary and str((value as Dictionary).get("type", "")) == kind:
			return true
	return false
