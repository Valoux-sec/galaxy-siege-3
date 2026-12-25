extends "res://scripts/game/game_weapon_tests.gd"


func _test_projectile_lifecycle() -> void:
	_start("cycle de vie des projectiles")
	var controller := _controller(_default_state())
	controller.projectiles.clear()
	for _index in range(700):
		controller.projectiles.spawn_test_bullet(
			controller.ship.position + Vector2(0, -100), -PI / 2.0,
			1, 0, null)
	_check("plafond de projectiles", controller.projectiles.projectiles.size() == 512,
		str(controller.projectiles.projectiles.size()))
	for _index in range(15):
		controller.projectiles.update([], [])
	_check("projectiles sans cible supprimés",
		controller.projectiles.projectiles.is_empty(),
		str(controller.projectiles.projectiles.size()))
	_check("compteur de suppression", controller.projectiles.removed_total >= 512)
	controller.projectiles.clear()
	var out := controller.projectiles.spawn_test_bullet(Vector2(-1000, -1000), 0.0, 1, 0, null)
	_check("projectile hors monde créé", out != null)
	controller.projectiles.update([], [])
	_check("projectile hors monde supprimé", controller.projectiles.projectiles.is_empty())
	_check("aucune accumulation d'effets", controller.projectiles.effects.size() < 32)
	_end()


func _test_collisions_and_damage() -> void:
	_start("collisions et dégâts")
	var target := CombatTarget.new()
	target.configure("test", Vector2(200, 200), 17.0, 20, true, false, "test")
	_check("cible active", target.is_targetable())
	var controller := _controller(_default_state())
	controller.objective.position = Vector2(200, 200)
	controller.projectiles.clear()
	var projectile := controller.projectiles.spawn_test_bullet(
		Vector2(170, 200), 0.0, 6, 0, target)
	_check("balle de test créée", projectile != null)
	for _index in range(12):
		controller.projectiles.update([target], [])
	_check("dégâts appliqués", target.hp == 14, str(target.hp))
	_check("projectile retiré après impact", controller.projectiles.projectiles.is_empty())
	_check("effet d'impact créé", controller.projectiles.effects.size() > 0)
	# Les impacts utilisent les deux animations du pack VFX : SmallHit pour les
	# tirs faibles, BigHit à partir de 3 dégâts. Chaque image dure un pas de jeu
	# et l'effet s'arrête à la dernière image de la feuille.
	var small_hit := GameEffect.create_hit(Vector2.ZERO, 2, Vector2.UP)
	var big_hit := GameEffect.create_hit(Vector2.ZERO, 3, Vector2.UP)
	_check("impact faible : SmallHit",
		small_hit.vfx == VFX.SMALL_HIT
		and small_hit.frame_count == 28 and small_hit.max_life > 0.0)
	_check("impact lourd : BigHit",
		big_hit.vfx == VFX.BIG_HIT
		and big_hit.frame_count == 22 and big_hit.max_life > 0.0)
	# Troisième palier : Effect_Impact, la feuille la plus longue du pack.
	var heavy_hit := GameEffect.create_hit(Vector2.ZERO, 8, Vector2.UP)
	_check("impact très lourd : Impact",
		heavy_hit.vfx == VFX.IMPACT
		and heavy_hit.frame_count == 60 and heavy_hit.max_life > 0.0)
	for _step in range(heavy_hit.frame_count):
		heavy_hit.update()
	_check("Impact terminé après sa dernière image", heavy_hit.finished)
	for _step in range(small_hit.frame_count):
		small_hit.update()
	for _step in range(big_hit.frame_count):
		big_hit.update()
	_check("SmallHit et BigHit terminés après leur dernière image",
		small_hit.finished and big_hit.finished)
	# Les explosions du pack remplacent les petites animations d'alien :
	# Explosion2 pour les ennemis faibles, Explosion1 pour les gros et le cœur.
	var small_explosion := GameEffect.create_enemy_explosion(Vector2.ZERO, false)
	var large_explosion := GameEffect.create_enemy_explosion(Vector2.ZERO, true)
	var final_explosion := GameEffect.create_explosion(Vector2.ZERO, 1.15)
	_check("petite explosion : Explosion2",
		small_explosion.vfx == VFX.EXPLOSION_2
		and small_explosion.frame_count == 52)
	_check("grande explosion : Explosion1",
		large_explosion.vfx == VFX.EXPLOSION_1
		and large_explosion.frame_count == 52)
	_check("explosion du cœur : Explosion1",
		final_explosion.vfx == VFX.EXPLOSION_1
		and final_explosion.frame_count == 52)
	for effect in [small_explosion, large_explosion, final_explosion]:
		for _step in range(effect.frame_count):
			effect.update()
	_check("explosions VFX terminées après leur dernière image",
		small_explosion.finished and large_explosion.finished
		and final_explosion.finished)
	var inactive := ObjectiveTarget.new()
	inactive.setup(Vector2(10, 10))
	var ignored := inactive.take_damage(5)
	_check("cœur inactif immune", ignored == 0 and inactive.hp == 25)
	inactive.activated = true
	inactive.active = true
	_check("cœur activé blessable", inactive.take_damage(5) == 5 and inactive.hp == 20)
	_end()


func _test_shields() -> void:
	_start("boucliers et PV des modules")
	var state := _default_state()
	state.add_module(2, 1, "ship", Vector2i(3, 2))
	var shield_source := state.add_module(20, 1, "ship", Vector2i(5, 2))
	var controller := _controller(state)
	_check("cabine 2 améliore le bouclier", controller.ship.improve_shield == 1)
	var shield_module := _module_of_type(controller, 20)
	_check("module bouclier présent", shield_module != null)
	if shield_module != null:
		_check("PV bouclier initiaux", shield_module.hp == 25, str(shield_module.hp))
		var shield_target := controller.enemies.module_targets_by_id.get(
			shield_module.id) as ShipModuleTarget
		_check("rayon de collision du bouclier", shield_target != null
			and is_equal_approx(shield_target.bounds, shield_module.weapon_range)
			and shield_target.bounds > ShipModuleTarget.DEFAULT_BOUNDS,
			"%s px" % (shield_target.bounds if shield_target != null else -1.0))
		var result := controller.health.damage_module(
			controller.ship, shield_module, 4, controller.state)
		_check("dégâts réduits de 25 %", int(result.get("applied", 0)) == 3,
			str(result))
		_check("PV bouclier après dégâts", shield_module.hp == 22, str(shield_module.hp))
		var effects_before := controller.projectiles.effects.size()
		var via_controller := controller.damage_ship_module(shield_module.id, 4)
		_check("impact bouclier via contrôleur",
			int(via_controller.get("applied", 0)) == 3, str(via_controller))
		_check("effet de bouclier créé",
			controller.projectiles.effects.size() > effects_before)
		var shield_arc := GameEffect.create_shield_hit(Vector2(100, 200), 40.0)
		_check("arc de bouclier tourné vers la gauche de 90°",
			is_equal_approx(shield_arc.rotation, GameEffect.SHIELD_ARC_ROTATION)
			and is_equal_approx(shield_arc.rotation, -PI / 2.0))
		_check("arc de bouclier placé sur le rayon",
			shield_arc.position.is_equal_approx(Vector2(100, 160)),
			str(shield_arc.position))
		var aimed_arc := GameEffect.create_shield_hit(
			Vector2(100, 200), 40.0, Vector2.RIGHT)
		_check("arc de bouclier orienté vers l'attaquant",
			is_equal_approx(aimed_arc.rotation, 0.0)
			and aimed_arc.position.is_equal_approx(Vector2(140, 200)),
			"rotation %.2f, %s" % [aimed_arc.rotation, aimed_arc.position])
		var arc_position := shield_arc.position
		shield_arc.update()
		_check("arc de bouclier animé (midX et contraction)",
			not shield_arc.position.is_equal_approx(arc_position)
			and shield_arc.scale_x < 1.0 and shield_arc.scale_y < 1.0,
			"%s -> %s, %.3f x %.3f" % [arc_position, shield_arc.position,
				shield_arc.scale_x, shield_arc.scale_y])
		for _step in range(21):
			shield_arc.update()
		_check("arc de bouclier retiré après 21 frames", shield_arc.finished)
		shield_module.hp = 10
		var heat := controller.health.regen_shields(controller.ship, 30)
		_check("régénération à la frame 30", heat > 0 and shield_module.hp > 10,
			"%d PV" % shield_module.hp)
		var cabin := controller.ship.first_cabin()
		var cabin_hp_before := cabin.hp
		# Le champ de force couvre tout le disque : un tir ennemi qui entre
		# dans le rond est arrêté sur le cercle puis renvoyé vers l'extérieur,
		# et c'est le bouclier qui encaisse, pas le module visé.
		controller.projectiles.clear()
		var enemy_bullet := controller.projectiles.spawn_enemy_projectile(
			shield_module.position + Vector2(0, -120), PI / 2.0, 4, 0, shield_target)
		_check("balle ennemie sur le bouclier créée", enemy_bullet != null)
		if enemy_bullet != null:
			var shield_hp_before := shield_module.hp
			for _step in range(40):
				controller.projectiles.update([shield_target], [shield_target])
				if enemy_bullet.reflected:
					break
			_check("balle ennemie bloquée par le champ", enemy_bullet.reflected)
			_check("blocage attribué au bon bouclier",
				enemy_bullet.deflected_by == shield_module.id,
				enemy_bullet.deflected_by)
			_check("balle renvoyée hors du rond",
				enemy_bullet.velocity.y < 0.0
				and is_equal_approx(enemy_bullet.position.distance_to(
					shield_module.position), shield_target.bounds + 0.5),
				"%s / %s" % [enemy_bullet.position, enemy_bullet.velocity])
			_check("PV du bouclier consommés par le blocage",
				shield_module.hp < shield_hp_before, str(shield_module.hp))
			_check("cabine intacte derrière le champ",
				cabin.hp == cabin_hp_before,
				"%d/%d" % [cabin.hp, cabin_hp_before])
			_check("balle conservée après le blocage",
				not controller.projectiles.projectiles.is_empty())
			var shield_hp_after_block := shield_module.hp
			for _step in range(20):
				controller.projectiles.update([shield_target], [shield_target])
			_check("même tir non bloqué deux fois",
				shield_module.hp == shield_hp_after_block,
				str(shield_module.hp))
		# Un tir qui vise un autre module mais traverse le rond est
		# intercepté : le grappin voisin reste intact.
		var grabbers := controller.ship.grabbers()
		var grabber: GameShipModule = null
		if not grabbers.is_empty():
			grabber = grabbers[0] as GameShipModule
		var grabber_target: ShipModuleTarget = null
		if grabber != null:
			grabber_target = controller.enemies.module_targets_by_id.get(
				grabber.id) as ShipModuleTarget
		_check("cible grappin disponible", grabber_target != null)
		if grabber != null and grabber_target != null:
			controller.projectiles.clear()
			var origin := shield_module.position + Vector2(0, -150)
			var crossing := controller.projectiles.spawn_enemy_projectile(
				origin, (grabber.position - origin).angle(), 4, 0, grabber_target)
			_check("tir vers un autre module créé", crossing != null)
			if crossing != null:
				var grabber_hp := grabber.hp
				var field_hp := shield_module.hp
				for _step in range(60):
					controller.projectiles.update([grabber_target], [shield_target])
					if crossing.reflected:
						break
				_check("tir vers un autre module intercepté", crossing.reflected)
				_check("grappin protégé par le rond", grabber.hp == grabber_hp,
					"%d -> %d" % [grabber_hp, grabber.hp])
				_check("bouclier blessé à la place du grappin",
					shield_module.hp < field_hp, str(shield_module.hp))
			# Contrôle : un tir qui passe à côté du rond touche le module.
			controller.projectiles.clear()
			var side := controller.projectiles.spawn_enemy_projectile(
				grabber.position + Vector2(-200, 0), 0.0, 2, 0, grabber_target)
			_check("tir hors du rond créé", side != null)
			if side != null:
				var grabber_hp_before := grabber.hp
				for _step in range(60):
					controller.projectiles.update([grabber_target], [shield_target])
					if controller.projectiles.projectiles.is_empty():
						break
				_check("tir hors du rond touche le grappin",
					grabber.hp < grabber_hp_before,
					"%d -> %d" % [grabber_hp_before, grabber.hp])
		# Un tir qui entre de biais dans le rond est bloqué au contact.
		controller.projectiles.clear()
		var oblique_origin := shield_module.position + Vector2(-90, -90)
		var oblique_aim := shield_module.position + Vector2(20, 0)
		var oblique := controller.projectiles.spawn_enemy_projectile(
			oblique_origin, (oblique_aim - oblique_origin).angle(), 3, 0, shield_target)
		_check("tir oblique créé", oblique != null)
		if oblique != null:
			for _step in range(40):
				controller.projectiles.update([shield_target], [shield_target])
				if oblique.reflected:
					break
			_check("tir oblique bloqué par le champ", oblique.reflected)
			_check("contact oblique sur le cercle", is_equal_approx(
				oblique.position.distance_to(shield_module.position),
				shield_target.bounds + 0.5), "%s" % oblique.position)
			var arc := _shield_arc(controller, shield_module.position)
			var contact_normal := (oblique.position - shield_module.position).normalized()
			_check("arc de bouclier au point de contact",
				arc != null
				and arc.anchor.distance_to(shield_module.position) < 0.5
				and arc.direction.dot(contact_normal) > 0.99,
				str(arc.direction) if arc != null else "aucun arc")
		# Un tir du joueur n'est pas intercepté par son propre champ.
		controller.projectiles.clear()
		var friendly := controller.projectiles.spawn_test_bullet(
			shield_module.position + Vector2(0, -120), PI / 2.0, 1, 0, shield_target)
		_check("tir joueur vers le bouclier créé", friendly != null)
		if friendly != null:
			var friendly_shield_hp := shield_module.hp
			for _step in range(40):
				controller.projectiles.update([shield_target], [shield_target])
				if controller.projectiles.projectiles.is_empty():
					break
			_check("tir joueur non bloqué par le champ", not friendly.reflected)
			_check("tir joueur touche le bouclier",
				shield_module.hp < friendly_shield_hp, str(shield_module.hp))
		controller.projectiles.clear()
		var step_bullet := controller.projectiles.spawn_enemy_projectile(
			shield_module.position + Vector2(0, -140), PI / 2.0, 2, 0, shield_target)
		_check("tir du pas de jeu créé", step_bullet != null)
		if step_bullet != null:
			var step_hp := shield_module.hp
			for _index in range(50):
				controller.step()
				if step_bullet.reflected:
					break
			_check("pas de jeu : tir bloqué", step_bullet.reflected)
			_check("pas de jeu : bouclier blessé", shield_module.hp < step_hp)
		# Un bouclier détruit ne bloque plus : le champ disparaît avec lui.
		controller.projectiles.clear()
		controller.damage_ship_module(shield_module.id, 100)
		shield_target.sync()
		_check("bouclier détruit", not shield_target.is_targetable())
		if grabber != null and grabber_target != null:
			var broken_origin := shield_module.position + Vector2(0, -150)
			var through := controller.projectiles.spawn_enemy_projectile(
				broken_origin, (grabber.position - broken_origin).angle(), 1, 0,
				grabber_target)
			_check("tir après destruction créé", through != null)
			if through != null:
				var grabber_hp := grabber.hp
				for _step in range(60):
					controller.projectiles.update([grabber_target], [shield_target])
					if controller.projectiles.projectiles.is_empty():
						break
				_check("champ mort ne bloque plus", not through.reflected)
				_check("grappin touché sans champ", grabber.hp < grabber_hp,
					"%d -> %d" % [grabber_hp, grabber.hp])
		var hp_before := cabin.hp
		controller.damage_ship(4)
		_check("cabine blessée", cabin.hp < hp_before, str(cabin.hp))
	_check("barres de PV par module", controller.ship.modules.size() >= 5)
	_end()


func _test_ignored_hit_consumes_projectile() -> void:
	_start("tir ignoré par CABIN_2")
	var state := _default_state()
	state.add_module(2, 1, "ship", Vector2i(3, 2))
	var controller := _controller(state)
	var cabin := controller.ship.first_cabin()
	var target := controller.enemies.module_targets_by_id.get(
		cabin.id) as ShipModuleTarget if cabin != null else null
	_check("cible cabine disponible", cabin != null and target != null)
	if cabin == null or target == null:
		_end()
		return
	# Première graine dont le premier tirage déclenche l'ignorance à 1 dégât.
	var ignore_seed := -1
	for seed_value in range(1, 400):
		if AS3Random.new(seed_value).rnd() < 0.25:
			ignore_seed = seed_value
			break
	_check("graine d'ignorance trouvée", ignore_seed >= 0)
	var hp_before := cabin.hp
	controller.projectiles.clear()
	controller.state.rng = AS3Random.new(ignore_seed)
	var bullet := controller.projectiles.spawn_enemy_projectile(
		cabin.position + Vector2(0.0, -80.0), PI / 2.0, 1, 0, target)
	var hit_bullet := false
	for _step in range(40):
		controller.projectiles.update([target], [])
		if bullet.finished:
			hit_bullet = true
			break
	_check("balle ignorée consommée au contact",
		hit_bullet and cabin.hp == hp_before
		and controller.projectiles.projectiles.is_empty()
		and controller.projectiles.hits.is_empty(),
		"%d PV, %d projectiles" % [cabin.hp,
			controller.projectiles.projectiles.size()])
	controller.state.rng = AS3Random.new(ignore_seed)
	var rocket := GameProjectile.new()
	rocket.setup_rocket(cabin.position + Vector2(0.0, -80.0), 0.0, 1, 1, target,
		cabin, controller.level.terrain.world_size())
	var hit_rocket := false
	for _step in range(40):
		rocket.update_logic(controller.level.terrain.world_size(), [target], [])
		if rocket.finished:
			hit_rocket = true
			break
	_check("roquette ignorée consommée au contact",
		hit_rocket and cabin.hp == hp_before, "%d PV" % cabin.hp)
	_end()


func _test_hd_shields() -> void:
	## Les dix PNG fournis remplacent le SHIELD (type 20) ; le PROTOSHIELD
	## (type 40) a son propre art, testé séparément.
	_start("boucliers HD fournis")
	var signatures: Dictionary = {}
	var structure_ok := true
	var scale_ok := true
	var rotation_ok := true
	for level in range(1, 11):
		var module := catalog.make_module(20, level)
		var texture := HangarAssets.shield_art(level)
		_check("bouclier niveau %d chargé" % level,
			module != null and texture != null,
			"module=%s texture=%s" % [module != null, texture != null])
		if texture == null:
			continue
		_check("bouclier niveau %d : image 1024 px" % level,
			texture.get_width() == 1024 and texture.get_height() == 1024,
			str(texture.get_size()))
		_check("bouclier niveau %d : chemin fourni" % level,
			HangarAssets.shield_art_path(level)
				== "res://assets/sprites/shield%d.png" % level)
		var signature := _texture_signature(texture)
		if signature.is_empty() or signatures.has(signature):
			structure_ok = false
		signatures[signature] = level
		var expected_scale := HangarAssets.SHIELD_DRAW_SIZE \
			/ float(texture.get_width())
		var layer_found := false
		for value in HangarAssets.module_layers(module, level):
			var layer := value as Dictionary
			if layer.get("texture", null) != texture:
				continue
			layer_found = true
			var scale_value: Vector2 = layer.get("scale", Vector2.ONE)
			if not is_equal_approx(scale_value.x, expected_scale) \
					or not is_equal_approx(scale_value.y, expected_scale):
				scale_ok = false
			if not is_equal_approx(float(layer.get("rotation", 0.0)),
					HangarAssets.SHIELD_ART_ROTATION):
				rotation_ok = false
		if not layer_found:
			structure_ok = false
	_check("les dix boucliers ont chacun leur image", structure_ok)
	_check("échelle des boucliers fournis", scale_ok)
	_check("rotation droite des boucliers fournis", rotation_ok)
	# Le PROTOSHIELD est le type 40 : il ne doit jamais reprendre ces PNG.
	var proto_uses_shield := false
	for level in [1, 10]:
		var proto := catalog.make_module(40, level)
		var art := HangarAssets.shield_art(level)
		for value in HangarAssets.module_layers(proto, level):
			if (value as Dictionary).get("texture", null) == art:
				proto_uses_shield = true
	_check("le PROTOSHIELD n'emprunte pas l'art du SHIELD", not proto_uses_shield)
	_check("aucun bouclier hors niveaux 1 à 10",
		HangarAssets.shield_art(0) == null and HangarAssets.shield_art(11) == null
		and HangarAssets.shield_art_path(11).is_empty())
	_end()


func _test_hd_protoshields() -> void:
	## Les dix PNG fournis remplacent le PROTOSHIELD (type 40) aux niveaux 1
	## à 10 ; aucun ne reprend l'art généré ni le SHIELD (type 20).
	_start("protoshields HD fournis")
	var signatures: Dictionary = {}
	var proto_textures: Dictionary = {}
	var structure_ok := true
	var scale_ok := true
	var rotation_ok := true
	var base_ok := true
	for level in range(1, 11):
		var module := catalog.make_module(40, level)
		var texture := HangarAssets.protoshield_art(level)
		_check("protoshield niveau %d chargé" % level,
			module != null and texture != null,
			"module=%s texture=%s" % [module != null, texture != null])
		if texture == null:
			continue
		proto_textures[texture] = true
		_check("protoshield niveau %d : image 1024 px" % level,
			texture.get_width() == 1024 and texture.get_height() == 1024,
			str(texture.get_size()))
		_check("protoshield niveau %d : chemin fourni" % level,
			HangarAssets.protoshield_art_path(level)
				== "res://assets/sprites/protoshield%d.png" % level)
		var signature := _texture_signature(texture)
		if signature.is_empty() or signatures.has(signature):
			structure_ok = false
		signatures[signature] = level
		var expected_scale := HangarAssets.PROTOSHIELD_DRAW_SIZE \
			/ float(texture.get_width())
		var layer_found := false
		var layers: Array = HangarAssets.module_layers(module, level)
		# Châssis + art fourni + diodes : sans _add_module_base(),
		# il n'en resterait que deux.
		if layers.size() < 3:
			base_ok = false
		for value in layers:
			var layer := value as Dictionary
			if layer.get("texture", null) != texture:
				continue
			layer_found = true
			var scale_value: Vector2 = layer.get("scale", Vector2.ONE)
			if not is_equal_approx(scale_value.x, expected_scale) \
					or not is_equal_approx(scale_value.y, expected_scale):
				scale_ok = false
			if not is_equal_approx(float(layer.get("rotation", 0.0)),
					HangarAssets.PROTOSHIELD_ART_ROTATION):
				rotation_ok = false
		if not layer_found:
			structure_ok = false
	_check("les dix protoshields ont chacun leur image", structure_ok)
	_check("échelle des protoshields fournis", scale_ok)
	_check("rotation droite des protoshields fournis", rotation_ok)
	_check("les protoshields gardent le châssis de base", base_ok)
	var shield_leak := false
	for level in [1, 5]:
		var proto := catalog.make_module(40, level)
		var shield := HangarAssets.shield_art(level)
		if proto == null or shield == null:
			shield_leak = true
			continue
		for value in HangarAssets.module_layers(proto, level):
			if (value as Dictionary).get("texture", null) == shield:
				shield_leak = true
	_check("les protoshields n'empruntent pas l'art du SHIELD", not shield_leak)
	# Symétrique : les couches SHIELD ne doivent jamais recevoir un PNG proto.
	var proto_leak := false
	for level in [1, 10]:
		var shield_module := catalog.make_module(20, level)
		if shield_module == null:
			proto_leak = true
			continue
		for value in HangarAssets.module_layers(shield_module, level):
			if proto_textures.has((value as Dictionary).get("texture", null)):
				proto_leak = true
	_check("le SHIELD n'emprunte pas l'art du PROTOSHIELD", not proto_leak)
	_check("aucun protoshield hors niveaux 1 à 10",
		HangarAssets.protoshield_art(0) == null
		and HangarAssets.protoshield_art(11) == null
		and HangarAssets.protoshield_art_path(11).is_empty())
	_end()


func _test_special_modules() -> void:
	_start("modules à bouton 55/56/57")
	var state := _default_state()
	var nuke_source := _place(state, 55, Vector2i(3, 2))
	var heal_source := _place(state, 56, Vector2i(5, 2))
	var call_source := _place(state, 57, Vector2i(3, 3))
	_check("boutons installés sur le vaisseau", nuke_source != null
		and heal_source != null and call_source != null)
	var controller := _controller(state)
	var nuke := _module_of_type(controller, 55)
	var heal := _module_of_type(controller, 56)
	var call := _module_of_type(controller, 57)
	_check("modules à bouton présents", nuke != null and heal != null and call != null)
	if nuke == null or heal == null or call == null:
		_end()
		return
	_check("types 55/56/57 marqués boutons", nuke.is_button
		and heal.is_button and call.is_button)
	_check("couche de bouton dans l'art", _button_layer_count(nuke) == 1
		and _button_layer_count(heal) == 1 and _button_layer_count(call) == 1)
	# Les PNG HD des boutons font 328 x 328 (et 416 x 400 pour le châssis) :
	# dessinés à la taille du fichier, ils recouvraient tout le module. Le
	# contrôle verrouille la taille logique réellement dessinée.
	_check("boutons 55/56/57 tenus dans la cellule du module",
		_button_layers_fit(nuke) and _button_layers_fit(heal)
		and _button_layers_fit(call),
		"bombe %s · réparation %s · appel %s" % [
			str(_drawn_size(nuke, true)), str(_drawn_size(heal, true)),
			str(_drawn_size(call, true))])
	_check("clic sur le bouton détecté",
		controller.pressed_module_button(nuke.position) == nuke)
	_check("clic hors du bouton ignoré",
		controller.pressed_module_button(nuke.position + Vector2(160, 0)) == null)

	# ATOMIC BOMB : dégâts répétés dans l'onde et recul des ennemis.
	var enemy := controller.enemies.debug_spawn_wave_at(
		"small", nuke.position + Vector2(70, 0))
	_check("ennemi de test créé", enemy != null)
	var enemy_hp := enemy.hp if enemy != null else 0
	var blast_result := controller.activate_module_button(nuke.id)
	_check("bombe atomique activée", bool(blast_result.get("ok", false)))
	_check("son 26 associé", int(blast_result.get("sound", 0)) == 26)
	_check("une onde atomique active", controller.nuclear_blasts.size() == 1)
	_check("bouton bombe consommé", nuke.button_used)
	_check("bouton bombe non réutilisable",
		not bool(controller.activate_module_button(nuke.id).get("ok", true)))
	for _index in range(10):
		controller.step()
	var enemy_hp_after := enemy.hp if enemy != null else -1
	_check("ennemi touché par l'onde",
		enemy != null and (enemy_hp_after < enemy_hp or not enemy.alive()),
		"%d -> %d" % [enemy_hp, enemy_hp_after])
	_check("ennemi repoussé par l'onde",
		enemy != null and enemy.velocity.length() > 0.0001,
		str(enemy.velocity if enemy != null else Vector2.ZERO))
	_check("onde toujours active", controller.nuclear_blasts.size() == 1)
	for _index in range(30):
		controller.step()
	_check("onde atomique terminée", controller.nuclear_blasts.is_empty())

	# REPAIR MODULE : moitié des PV maximaux, plafonnée, pour chaque module.
	var cabin := controller.ship.first_cabin()
	cabin.hp = 1
	var expected_cabin := mini(cabin.max_hp,
		int(floor(1.0 + float(cabin.max_hp) * 0.5)))
	var repair_result := controller.activate_module_button(heal.id)
	_check("vague de réparation activée",
		bool(repair_result.get("ok", false)))
	_check("son 38 associé", int(repair_result.get("sound", 0)) == 38)
	_check("vague de réparation active", controller.repair_waves.size() == 1)
	_check("bouton réparation consommé", heal.button_used)
	for _index in range(40):
		controller.step()
	_check("cabine réparée de la moitié", cabin.hp == expected_cabin,
		"%d / %d" % [cabin.hp, expected_cabin])
	var overhealed := false
	for value in controller.ship.modules:
		var module := value as GameShipModule
		if module.alive and module.hp > module.max_hp:
			overhealed = true
	_check("aucun module sursoigné", not overhealed)
	_check("vague de réparation terminée", controller.repair_waves.is_empty())

	# SUPPORT CALL : formation de cinq modules, tirs automatiques, retrait.
	var call_result := controller.activate_module_button(call.id)
	_check("appel support activé", bool(call_result.get("ok", false)))
	_check("son 56 associé", int(call_result.get("sound", 0)) == 56)
	_check("formation de cinq modules", int(call_result.get("units", 0)) == 5)
	_check("bouton appel consommé", call.button_used)
	var wing: SupportWing = null
	if not controller.support_wings.is_empty():
		wing = controller.support_wings[0] as SupportWing
	_check("vaisseau support présent", wing != null and wing.units.size() == 5)
	if wing != null:
		_check("quatre tourelles support", wing.guns.size() == 4)
		var support_target := controller.enemies.debug_spawn_wave_at(
			"small", controller.ship.position + Vector2(0, -250))
		_check("cible du support créée", support_target != null)
		for _index in range(180):
			controller.step()
		_check("le support tire sur les ennemis", wing.shots_fired > 0,
			str(wing.shots_fired))
		wing.exit_frames = SupportWing.EXIT_FRAMES
		controller.step()
		_check("le support repart après son service",
			controller.support_wings.is_empty())

	# Terrain : l'anneau de la bombe creuse bien une case, comme Galaxy.clearTile.
	var terrain := controller.level.terrain
	var crater_cell := Vector2i(-1, -1)
	for cell_x in range(terrain.width):
		for cell_y in range(int(terrain.height / 2.0), terrain.height):
			if terrain.is_ground_cell(cell_x, cell_y):
				crater_cell = Vector2i(cell_x, cell_y)
				break
		if crater_cell.x >= 0:
			break
	_check("cellule de terrain pour le cratère", crater_cell.x >= 0)
	if crater_cell.x >= 0:
		var crater_blast := NuclearBlast.new()
		crater_blast.setup(terrain.cell_center(crater_cell.x, crater_cell.y), 1)
		crater_blast.update([], [], [], terrain)
		_check("la bombe creuse le terrain",
			not terrain.is_ground_cell(crater_cell.x, crater_cell.y))
	_end()


func _button_layer_count(module: GameShipModule) -> int:
	if module == null:
		return 0
	var count := 0
	for value in HangarAssets.module_layers(module.source, module.source.level):
		var layer := value as Dictionary
		if bool(layer.get("button", false)):
			count += 1
	return count


func _drawn_size(module: GameShipModule, button_only: bool) -> Vector2:
	## Taille réellement dessinée d'une couche d'art : `display_size` (la taille
	## logique du sprite) fois l'échelle de la couche. C'est la seule mesure
	## juste pour un PNG HD, dont la taille de fichier ne veut rien dire.
	if module == null:
		return Vector2.ZERO
	for value in HangarAssets.module_layers(module.source, module.source.level):
		var layer := value as Dictionary
		if button_only != bool(layer.get("button", false)):
			continue
		var texture: Texture2D = layer.get("texture", null)
		if texture == null:
			continue
		return HangarAssets.display_size(texture) \
			* (layer.get("scale", Vector2.ONE) as Vector2)
	return Vector2.ZERO


func _button_layers_fit(module: GameShipModule) -> bool:
	## Le bouton et son châssis sont rendus en haute définition. Une
	## fois ramenés à leur empreinte d'origine ils tiennent dans la cellule du
	## module (52 x 50) ; affichés à la taille du fichier, ils le recouvraient.
	var button := _drawn_size(module, true)
	var chassis := _drawn_size(module, false)
	return button.x > 8.0 and button.y > 8.0 \
		and button.x <= 52.0 and button.y <= 52.0 \
		and chassis.x <= 52.0 and chassis.y <= 50.0


func _test_defeat() -> void:
	_start("défaite et dernière cabine")
	var controller := _controller(_default_state())
	var cabin := controller.ship.first_cabin()
	_check("cabine initiale", cabin != null)
	controller.set_input({"up": true})
	controller.step()
	var result := controller.damage_ship(25)
	_check("cabine détruite", bool(result.get("destroyed", false)), str(result))
	_check("phase perdue", controller.state.phase == GameState.Phase.LOST
		and not GameView.engine_flame_visible(controller.ship),
		controller.state.phase_name())
	_check("raison de défaite", controller.state.reason == "ship_destroyed")
	_check("plus de cabine", controller.ship.total_cabins <= 0)
	var time_after := controller.state.time_frames
	controller.step()
	_check("temps figé après défaite", controller.state.time_frames == time_after)
	_check("pas de victoire après défaite", controller.state.phase == GameState.Phase.LOST)
	_end()


func _test_victory() -> void:
	_start("victoire par le cœur alien")
	var controller := _controller(_demo_state())
	var base_reward := controller.state.reward_crystals
	controller.debug_place_ship(controller.level.lair_position() + Vector2(0, 160))
	controller.debug_activate_objective()
	_check("objectif activé", controller.objective.activated)
	var hp_before := controller.objective.hp
	controller.projectiles.clear()
	var projectile := controller.projectiles.spawn_test_bullet(
		controller.objective.position + Vector2(-40, 0), 0.0, 6, 0,
		controller.objective)
	_check("projectile vers le cœur", projectile != null)
	for _index in range(20):
		controller.step()
	_check("cœur endommagé", controller.objective.hp < hp_before,
		"%d -> %d" % [hp_before, controller.objective.hp])
	controller.set_input({"up": true})
	controller.step()
	controller.objective.take_damage(controller.objective.max_hp)
	controller.step()
	_check("phase gagnée", controller.state.phase == GameState.Phase.WON
		and not GameView.engine_flame_visible(controller.ship),
		controller.state.phase_name())
	_check("objectif détruit", controller.state.objective_destroyed)
	_check("récompense positive", controller.state.reward_crystals > 0,
		str(controller.state.reward_crystals))
	_check("récompense de boss adaptée créditée",
		controller.state.boss_reward_bonus > 0
			and controller.state.boss_stage_reached == 1
			and controller.state.boss_reward_base == controller.state.boss_reward_bonus
			and controller.state.boss_stage_bonus == 0
			and controller.state.reward_crystals == base_reward + controller.state.boss_reward_bonus,
		"base %d + bonus %d -> %d" % [base_reward,
			controller.state.boss_reward_bonus, controller.state.reward_crystals])
	_check("instantané : récompense de boss exposée",
		int(controller.state.snapshot().get("bossRewardBonus", 0))
			== controller.state.boss_reward_bonus
			and int(controller.state.snapshot().get("bossStageReached", 0)) == 1)
	var time_after := controller.state.time_frames
	controller.step()
	_check("temps figé après victoire", controller.state.time_frames == time_after)
	_check("résultat transmis", controller.state.snapshot().has("rewardCrystals"))
	_end()


func _test_battle_report() -> void:
	_start("rapport de combat et records personnels")
	var profile := _default_state()
	var combat := GameState.new()
	combat.configure({"x": 0, "y": 0, "number": 3}, 123, 20)
	combat.begin()
	combat.record_player_shots(12)
	combat.record_player_hit(15, 30, 1)
	combat.record_player_hit(15, 20, 1)
	combat.record_player_hit(10, 40, 2)
	combat.record_player_hit(10, 10, 3)
	combat.enemies_destroyed = 2
	combat.record_kill("alien")
	combat.record_kill("shooter")
	combat.record_damage_received(7)
	combat.time_frames = 300
	combat.modules_lost = 0
	_check("télémétrie : dégâts par arme et par rôle",
		combat.damage_dealt == 100 and combat.damage_received == 7
		and combat.shots_fired == 12 and combat.shots_hit == 3
		and int((combat.damage_by_weapon["10"] as Dictionary)["damage"]) == 50
		and int((combat.damage_by_weapon["15"] as Dictionary)["damage"]) == 50
		and int(combat.kills_by_role.get("alien", 0)) == 1
		and int(combat.kills_by_role.get("shooter", 0)) == 1,
		"dégâts %d / tirs touchés %d" % [combat.damage_dealt, combat.shots_hit])
	# Un même projectile (faisceau, rail, éclair) ne compte qu'une fois touché.
	combat.record_player_hit(15, 1, 4)
	combat.record_player_hit(15, 1, 5)
	combat.record_player_hit(15, 1, 6)
	_check("télémétrie : précision 50 % pour 6 tirs touchés sur 12",
		BATTLE_REPORT.accuracy_percent(combat) == 50
		and BATTLE_REPORT.objective_keys(combat).size() == 3,
		str(BATTLE_REPORT.objective_keys(combat)))
	var report: Dictionary = BATTLE_REPORT.build(combat, profile, true)
	_check("rapport : objectifs, bonus et meilleure arme",
		int(report["bonus"]) == 7 and (report["objectives"] as Array).has("no_loss")
		and (report["objectives"] as Array).has("swift")
		and (report["objectives"] as Array).has("accurate")
		and int(report["bestWeaponType"]) == 15 and int(report["bestWeaponDamage"]) == 53
		and int(report["rating"]) == 113 and bool(report["newRecord"])
		and int(report.get("bossBonus", -1)) == 0
		and int(report.get("bossStages", -1)) == 0,
		str(report))
	profile.record_battle(0, 0, report)
	var record: Dictionary = profile.level_record(0, 0)
	_check("record personnel : premier combat enregistré",
		int(record.get("bestRating", 0)) == 113 and int(record.get("clears", 0)) == 1
		and int(record.get("levelNumber", 0)) == 3 and int(record.get("bestTime", 0)) == 300
		and int(record.get("bestBonus", 0)) == 7
		and profile.career_wins == 1 and profile.career_battles == 1
		and profile.career_damage_dealt == 103 and profile.career_kills == 2
		and profile.career_bonus_crystals == 7, str(record))
	var weaker := GameState.new()
	weaker.configure({"x": 0, "y": 0, "number": 3}, 123, 20)
	weaker.begin()
	weaker.record_player_shots(4)
	weaker.record_player_hit(10, 10, 1)
	weaker.time_frames = 5000
	weaker.modules_lost = 1
	var second: Dictionary = BATTLE_REPORT.build(weaker, profile, true)
	_check("record personnel : comparaison au meilleur résultat",
		not bool(second["newRecord"]) and int(second["bestRating"]) == 113
		and int(second["previousBest"]) == 113 and int(second["bonus"]) == 0,
		str(second))
	profile.record_battle(0, 0, second)
	record = profile.level_record(0, 0)
	_check("record personnel : record conservé après un combat plus faible",
		int(record.get("bestRating", 0)) == 113 and int(record.get("clears", 0)) == 2
		and profile.career_wins == 2 and profile.career_damage_dealt == 113, str(record))
	var lost: Dictionary = BATTLE_REPORT.build(weaker, profile, false)
	profile.record_battle(0, 0, lost)
	_check("défaite : comptée en carrière sans bonus ni record",
		profile.career_losses == 1 and profile.career_battles == 3
		and int(lost["bonus"]) == 0 and int(profile.level_record(0, 0).get("bestRating", 0)) == 113)
	# Sauvegarde : records, carrière et rapport en attente de récompense.
	profile.pending_reward = {
		"levelX": 0, "levelY": 0, "crystals": 27, "baseCrystals": 20,
		"performanceBonus": 7, "report": report.duplicate(true),
		"options": [], "returnRoute": "hangar", "stored": 0, "grabber": 0,
	}
	var reloaded := ShipState.new(catalog)
	var restored := reloaded.from_dict(profile.to_dict())
	var saved_report: Dictionary = reloaded.pending_reward.get("report", {})
	_check("sauvegarde : records, carrière et rapport relus",
		restored and int(reloaded.level_record(0, 0).get("bestRating", 0)) == 113
		and reloaded.career_battles == 3 and reloaded.career_losses == 1
		and reloaded.career_damage_dealt == 123
		and int(reloaded.pending_reward.get("crystals", 0)) == 27
		and int(reloaded.pending_reward.get("performanceBonus", 0)) == 7
		and int(saved_report.get("bonus", 0)) == 7
		and (saved_report.get("objectives", []) as Array).size() == 3,
		reloaded.error)
	# Télémétrie réelle : les armes du vaisseau tirent sur une cible immobile.
	var live := _controller(_demo_state())
	var dummy := CombatTarget.new()
	dummy.configure("dummy_report", live.ship.position + Vector2(0, -70),
		24.0, 400, true, false, "alien")
	live.weapons.register_target(dummy)
	var shots_before := live.state.shots_fired
	for _index in range(90):
		live.step()
	_check("télémétrie réelle : tirs et dégâts du vaisseau comptés",
		live.state.shots_fired > shots_before and live.state.damage_dealt > 0
		and live.state.shots_hit > 0 and dummy.hp < dummy.max_hp,
		"tirs %d → %d / dégâts %d / touchés %d / PV cible %d" % [shots_before,
			live.state.shots_fired, live.state.damage_dealt, live.state.shots_hit, dummy.hp])
	var cabin := live.ship.first_cabin()
	var taken_before := live.state.damage_received
	if cabin != null:
		live.damage_ship_module(cabin.id, 2)
	_check("télémétrie réelle : dégâts reçus comptés",
		cabin != null and live.state.damage_received > taken_before,
		"%d → %d" % [taken_before, live.state.damage_received])
	# Panneau de fin : le rapport détaillé est réellement dessiné.
	live.state.level_number = 3
	live.state.time_frames = 300
	live.state.phase = GameState.Phase.WON
	live.state.reward_crystals = 27
	live.state.battle_report = BATTLE_REPORT.build(live.state, live.ship.source_state, true)
	var panel := HudDrawRecorder.new()
	GAME_HUD_SKIN._draw_end_panel(panel, panel, live, Vector2(8, 8), 0.0, [], "", null)
	var panel_texts: Array = []
	for entry in panel.strings:
		panel_texts.append(str((entry as Dictionary).get("text", "")))
	var joined := " | ".join(panel_texts)
	var report_live := BATTLE_REPORT.build(live.state, live.ship.source_state, true)
	var weapon_live := BATTLE_REPORT.weapon_name(int(report_live.get("bestWeaponType", 0)))
	_check("panneau de fin : rapport de combat détaillé dessiné",
		joined.contains(DataStore.get_text("UI_WIN_STAT_DURATION", "default"))
		and joined.contains(str(WIN_MODEL.format_duration(int(report_live["frames"]))))
		and joined.contains(DataStore.get_text("UI_WIN_STAT_DEALT", "default"))
		and joined.contains(str(live.state.damage_dealt))
		and joined.contains(DataStore.get_text("UI_WIN_STAT_TAKEN", "default"))
		and joined.contains(str(live.state.damage_received))
		and joined.contains(DataStore.get_text("UI_WIN_STAT_KILLS", "default"))
		and joined.contains(DataStore.get_text("UI_WIN_STAT_SHOTS", "default"))
		and joined.contains(DataStore.get_text("UI_WIN_STAT_ACCURACY", "default"))
		and joined.contains("%d%%" % BATTLE_REPORT.accuracy_percent(live.state))
		and joined.contains(DataStore.get_text("UI_WIN_BEST", "default"))
		and joined.contains(weapon_live)
		and joined.contains(DataStore.get_text("UI_WIN_BEST_DAMAGE", "default")
			% int(report_live.get("bestWeaponDamage", 0)))
		and joined.contains(DataStore.get_text("UI_WIN_RECORD", "default")
			% BATTLE_REPORT.rating_for(live.state))
		and joined.contains(DataStore.get_text("UI_WIN_SECTION_OBJECTIVES", "default")),
		joined)
	var panel_geom_report = WIN_PANEL.defaults()
	var stats_rect: Rect2 = panel_geom_report.lines
	var pick_rect_report: Rect2 = panel_geom_report.pick
	var cards_ok: bool = panel_geom_report.slots.size() >= 2 \
		and panel_geom_report.panel.encloses(panel_geom_report.slots[0]["button"] as Rect2) \
		and panel_geom_report.panel.encloses(panel_geom_report.slots[1]["button"] as Rect2) \
		and not (panel_geom_report.slots[0]["button"] as Rect2).intersects(
			panel_geom_report.slots[1]["button"] as Rect2) \
		and panel_geom_report.panel.encloses(panel_geom_report.ok) \
		and panel_geom_report.panel.encloses(panel_geom_report.error)
	_check("panneau de fin : colonne statistiques et cartes séparées",
		stats_rect.end.x < pick_rect_report.position.x
		and stats_rect.end.y <= 190.0
		and pick_rect_report.position.y + 8.0 <= (panel_geom_report.slots[0]["button"] as Rect2).position.y
		and cards_ok,
		"stats %s / choix %s" % [stats_rect, pick_rect_report])
	live.state.phase = GameState.Phase.LOST
	var lost_panel := HudDrawRecorder.new()
	GAME_HUD_SKIN._draw_end_panel(lost_panel, lost_panel, live, Vector2(8, 8), 0.0, [], "", null)
	var lost_joined := ""
	for entry in lost_panel.strings:
		lost_joined += str((entry as Dictionary).get("text", "")) + " | "
	_check("panneau de défaite : rapport de combat dessiné",
		lost_joined.contains(DataStore.get_text("UI_WIN_TITLE_LOST", "default"))
		and lost_joined.contains(DataStore.get_text("UI_WIN_DEFEAT_INFO", "default"))
		and lost_joined.contains(DataStore.get_text("UI_WIN_STAT_DEALT", "default"))
		and lost_joined.contains(str(live.state.damage_dealt))
		and lost_joined.contains(DataStore.get_text("UI_WIN_STAT_TAKEN", "default"))
		and lost_joined.contains(str(live.state.damage_received))
		and lost_joined.contains(DataStore.get_text("UI_WIN_BACK_HANGAR", "default")),
		lost_joined)
	# Récompense migrée sans rapport : aucun objectif ni bonus inventés.
	var legacy := BATTLE_REPORT.from_saved({}, combat, profile, true)
	_check("rapport hérité sans données : ni objectif ni bonus ni record",
		bool(legacy.get("legacy", false)) and (legacy["objectives"] as Array).is_empty()
		and int(legacy["bonus"]) == 0 and int(legacy["bestRating"]) == 0
		and int(legacy["levelNumber"]) == 3 and bool(legacy["won"]), str(legacy))
	var renamed := report.duplicate(true)
	renamed["bestWeaponType"] = 10
	renamed["bestWeaponName"] = "ANCIEN NOM"
	var renamed_report := BATTLE_REPORT.from_saved(renamed, combat, profile, true)
	_check("rapport relu : nom d'arme dans la langue courante",
		str(renamed_report["bestWeaponName"]) == BATTLE_REPORT.weapon_name(10)
		and str(renamed_report["bestWeaponName"]) != "ANCIEN NOM",
		str(renamed_report["bestWeaponName"]))
	# Canon à plomb : des plombs qui dépassent leur portée sans toucher
	# n'émettent aucun impact (pas de dégâts ni de tirs touchés fantômes).
	var weapon_ctrl := _controller(_catalog_state())
	weapon_ctrl.debug_activate_objective()
	var scatter := _module_of_type(weapon_ctrl, 61)
	weapon_ctrl.projectiles.clear()
	var miss_target := CombatTarget.new()
	miss_target.configure("loin_report", Vector2(720, 700), 15.0, 500)
	var volley := weapon_ctrl.projectiles.spawn_scatter_volley(
		scatter, Vector2(200, 400), -PI / 2.0, miss_target)
	for _miss_step in range(120):
		weapon_ctrl.projectiles.update([miss_target], [])
	_check("plombs manqués : aucun impact fantôme", not volley.is_empty()
		and weapon_ctrl.projectiles.hits.is_empty()
		and miss_target.hp == 500,
		"impacts %d / PV %d" % [weapon_ctrl.projectiles.hits.size(), miss_target.hp])
	# Bobine Tesla : chaque événement de chaîne porte le numéro du tir.
	var tesla := _module_of_type(weapon_ctrl, 62)
	weapon_ctrl.projectiles.clear()
	var tesla_a := CombatTarget.new()
	tesla_a.configure("rapport-tesla-a", Vector2(300, 300), 10.0, 60)
	var tesla_b := CombatTarget.new()
	tesla_b.configure("rapport-tesla-b", Vector2(340, 300), 10.0, 60)
	var arc := weapon_ctrl.projectiles.spawn_tesla_arc(
		tesla, Vector2(260, 300), 0.0, tesla_a, [tesla_a, tesla_b])
	var arc_ids_ok := arc != null and arc.shot_id > 0 and arc.arc_hit_events.size() == 2
	if arc_ids_ok:
		for entry in arc.arc_hit_events:
			if int((entry as Dictionary).get("shotId", 0)) != arc.shot_id:
				arc_ids_ok = false
	_check("tesla : tirs de chaîne numérotés pour un seul tir touché", arc_ids_ok,
		"shot %d / événements %s" % [arc.shot_id if arc != null else -1,
			str(arc.arc_hit_events) if arc != null else "—"])
	# Victoire par projectile : les tirs créés dans la frame du coup fatal
	# sont enregistrés avant la phase WON (donc dans le rapport).
	var timing := _controller(_demo_state())
	timing.start()
	timing.debug_activate_objective()
	timing.objective.hp = 0
	var timing_dummy := CombatTarget.new()
	timing_dummy.configure("timing_dummy", timing.ship.position + Vector2(0, -70),
		24.0, 100000, true, false, "alien")
	timing.weapons.register_target(timing_dummy)
	var shots_before_win := timing.state.shots_fired
	for step_index in range(240):
		timing.weapons.update(timing.state.time_frames + step_index)
		if timing.projectiles.player_shots_total > 0:
			break
	var won_shots := [-1]
	timing.state.phase_changed.connect(func(phase: int) -> void:
		if phase == GameState.Phase.WON:
			won_shots[0] = timing.state.shots_fired)
	timing.step()
	_check("victoire par projectile : tirs de la frame comptés avant WON",
		timing.state.phase == GameState.Phase.WON
		and won_shots[0] == timing.state.shots_fired
		and won_shots[0] > shots_before_win,
		"capturés %d / finaux %d / avant %d" % [won_shots[0],
			timing.state.shots_fired, shots_before_win])
	_end()


func _win_text(key: String) -> String:
	return DataStore.get_text(key, "default")


func _win_recorder(controller, options: Array = [], selected: int = -1,
		win_time: float = 1.5) -> HudDrawRecorder:
	var recorder := HudDrawRecorder.new()
	GAME_HUD_SKIN.draw(recorder, controller, Vector2(-200, -200), 0.0, 0.0,
		win_time, options, "", false, null, Vector2(App.STAGE_SIZE), selected)
	return recorder


func _win_strings(recorder: HudDrawRecorder) -> Array:
	var result: Array = []
	for entry in recorder.strings:
		result.append(str((entry as Dictionary).get("text", "")))
	return result


func _win_has(recorder: HudDrawRecorder, text: String) -> bool:
	return _win_strings(recorder).has(text)


func _win_joined(recorder: HudDrawRecorder) -> String:
	return " | ".join(_win_strings(recorder))


func _test_win_panel_validation() -> void:
	## Validation des neuf cas de la refonte de l'écran de fin : télémétrie
	## réelle, ventilation exacte des ressources, états des cartes, héritage,
	## reprise en attente, HUD masqué et cadrage mobile.
	_start("refonte de l'écran de fin : validation")
	var ctl := _controller(_demo_state(), 0, 0, false)
	var profile: ShipState = ctl.ship.source_state
	ctl.state.level_number = 3
	ctl.state.phase = GameState.Phase.WON
	profile.pending_reward = {}
	profile.crystals = 0
	profile.unlocked_modules = []
	ProgressRules.unlock_module(profile, 10, 1)
	# Mission avec 20 tirs, 11 touchés, 87 éliminations, 52 s, sans dégâts.
	var run_state := GameState.new()
	run_state.configure({"x": 0, "y": 0, "number": 3}, 123, 20)
	run_state.begin()
	run_state.record_player_shots(20)
	for shot in range(1, 12):
		run_state.record_player_hit(10, 15, shot)
	run_state.enemies_destroyed = 87
	run_state.time_frames = 3120
	run_state.modules_lost = 0
	var clean_report: Dictionary = BATTLE_REPORT.build(run_state, profile, true)
	var clean_metrics := WIN_MODEL.metrics(ctl, clean_report)
	_check("mission gagnée sans dégâts : statistiques réelles exactes",
		str(clean_metrics.duration) == "00:52"
		and str(clean_metrics.damage_dealt) == "165"
		and str(clean_metrics.damage_taken) == "0"
		and str(clean_metrics.kills) == "87"
		and str(clean_metrics.shots) == "20"
		and int(clean_metrics.accuracy) == 55
		and bool(clean_metrics.has_weapon) and int(clean_metrics.best_damage) == 165
		and str(clean_metrics.best_weapon) != "—", str(clean_metrics))
	var objectives := WIN_MODEL.objectives(clean_report)
	var no_loss_earned := false
	for item_value in objectives.get("items", []):
		var item: Dictionary = item_value
		if str(item.get("key", "")) == BATTLE_REPORT.OBJ_NO_LOSS:
			no_loss_earned = bool(item.get("earned", false))
	_check("objectifs réels dessinés",
		not bool(objectives.legacy) and no_loss_earned
		and int(objectives.bonus) == int(clean_report.get("bonus", 0)), str(objectives))
	profile.pending_reward = {"levelX": 0, "levelY": 0, "crystals": 10,
		"baseCrystals": 10, "performanceBonus": 0, "bossBonus": 0,
		"options": [], "returnRoute": "hangar", "grabber": 0}
	ctl.state.battle_report = clean_report
	ctl.state.reward_crystals = 10
	var clean_rec := _win_recorder(ctl, [], -1, 1.5)
	_check("nombreuses éliminations et dégâts nuls : tuiles réelles dessinées",
		_win_has(clean_rec, "00:52") and _win_has(clean_rec, "165")
		and _win_has(clean_rec, "87") and _win_has(clean_rec, "55%")
		and _win_has(clean_rec, "0")
		and _win_has(clean_rec, _win_text("UI_WIN_STAT_TAKEN")),
		_win_joined(clean_rec))
	run_state.record_damage_received(27)
	var damaged_report: Dictionary = BATTLE_REPORT.build(run_state, profile, true)
	var damaged_metrics := WIN_MODEL.metrics(ctl, damaged_report)
	_check("mission gagnée avec dégâts : 27 dégâts reçus",
		str(damaged_metrics.damage_taken) == "27"
		and str(damaged_metrics.damage_dealt) == "165"
		and str(damaged_metrics.kills) == "87", str(damaged_metrics))
	# Mission sans tir : précision non applicable, aucune arme inventée.
	var no_shot_state := GameState.new()
	no_shot_state.configure({"x": 0, "y": 0, "number": 3}, 124, 20)
	no_shot_state.begin()
	no_shot_state.enemies_destroyed = 3
	no_shot_state.record_damage_received(4)
	no_shot_state.time_frames = 600
	var no_shot_report: Dictionary = BATTLE_REPORT.build(no_shot_state, profile, true)
	var no_shot_metrics := WIN_MODEL.metrics(ctl, no_shot_report)
	_check("mission sans tir : 0 tir, précision non applicable, arme absente",
		str(no_shot_metrics.shots) == "0" and int(no_shot_metrics.shots_value) == 0
		and not bool(no_shot_metrics.has_weapon)
		and str(no_shot_metrics.best_weapon) == "—", str(no_shot_metrics))
	profile.pending_reward = {"levelX": 0, "levelY": 0, "crystals": 10,
		"baseCrystals": 10, "performanceBonus": 0, "bossBonus": 0,
		"options": [], "returnRoute": "hangar", "grabber": 0}
	ctl.state.battle_report = no_shot_report
	ctl.state.reward_crystals = 10
	var no_shot_strings := _win_strings(_win_recorder(ctl, [], -1, 1.5))
	_check("panneau sans tir : N/A dessiné à la place de 0 %",
		no_shot_strings.has(_win_text("UI_WIN_NA"))
		and not no_shot_strings.has("0%"), str(no_shot_strings))
	# Grosse récompense : ventilation complète et animation d'attribution.
	profile.crystals = 265
	ctl.state.reward_crystals = 500000
	ctl.state.boss_reward_bonus = 5000
	ctl.state.battle_report = damaged_report
	profile.pending_reward = {
		"levelX": 0, "levelY": 0, "crystals": 500000,
		"baseCrystals": 494000, "performanceBonus": 1000, "bossBonus": 5000,
		"crystalsBefore": 250, "lootCrystals": 15,
		"modulesAlive": 7, "modulesTotal": 9, "stored": 12,
		"report": damaged_report.duplicate(true), "options": [],
		"returnRoute": "hangar", "grabber": 0,
	}
	var breakdown := WIN_MODEL.rewards(ctl, damaged_report)
	_check("ventilation exacte des récompenses",
		bool(breakdown.known_before) and int(breakdown.before) == 250
		and int(breakdown.loot) == 15 and int(breakdown.base) == 494000
		and int(breakdown.bonus) == 1000 and int(breakdown.boss) == 5000
		and int(breakdown.total) == 500000 and int(breakdown.final) == 500265,
		str(breakdown))
	var ship := WIN_MODEL.ship_info(ctl, damaged_report)
	_check("modules et ressources récupérées exacts",
		bool(ship.known_modules) and int(ship.alive) == 7 and int(ship.total) == 9
		and int(ship.stored) == 12, str(ship))
	var gain_format := _win_text("UI_WIN_REWARD_GAIN")
	var big_rec := _win_recorder(ctl, [], -1, 1.5)
	_check("panneau grosse récompense : montants et ventilation dessinés",
		_win_has(big_rec, "250") and _win_has(big_rec, gain_format % 15)
		and _win_has(big_rec, gain_format % 494000)
		and _win_has(big_rec, gain_format % 1000)
		and _win_has(big_rec, gain_format % 5000)
		and _win_has(big_rec, "500265")
		and _win_has(big_rec, "7 / 9") and _win_has(big_rec, "12")
		and _win_has(big_rec, _win_text("UI_WIN_STAT_TAKEN")), _win_joined(big_rec))
	var early_rec := _win_recorder(ctl, [], -1, 0.12)
	_check("attribution des récompenses animée",
		_win_has(early_rec, "250") and not _win_has(early_rec, "500265")
		and not _win_has(early_rec, gain_format % 494000)
		and _win_has(big_rec, "500265"), _win_joined(early_rec))
	# Cartes : disponible, trop chère, déjà possédée, indisponible, unique,
	# aucune option et liste mixte.
	var card_ctl := _controller(_default_state(), 0, 0, false)
	var card_profile: ShipState = card_ctl.ship.source_state
	card_ctl.state.level_number = 3
	card_ctl.state.phase = GameState.Phase.WON
	card_ctl.state.battle_report = damaged_report
	card_profile.pending_reward = {}
	card_profile.crystals = 10000
	card_profile.unlocked_modules = []
	ProgressRules.unlock_module(card_profile, 10, 1)
	var rifle_option := {"type": 10, "level": 2}
	var fuel_option := {"type": 5, "level": 2}
	var available_card := WIN_MODEL.card(card_ctl, rifle_option, 0, 10000)
	var stat_changed := false
	for row_value in available_card.get("stats", []):
		var row: Dictionary = row_value
		if not str(row.get("before", "")).is_empty() \
				and str(row.get("after", "")) != str(row.get("before", "")):
			stat_changed = true
	_check("carte disponible : nom, niveaux avant/après, stats et coût",
		str(available_card.state) == "available" and bool(available_card.selectable)
		and int(available_card.current_level) == 1 and int(available_card.level) == 2
		and int(available_card.price) > 0 and stat_changed
		and not (available_card.stats_before as Dictionary).is_empty()
		and not (available_card.stats_after as Dictionary).is_empty()
		and str(available_card.name) == ProgressRules.module_name(10, 2),
		str(available_card))
	_check("carte disponible : sélectionnable seule",
		WIN_MODEL.selectable_indices(card_ctl, [rifle_option]) == [0])
	_check("cartes : zone tactile égale à la carte dessinée",
		WIN_PANEL.card_rect(0) == WIN_PANEL.defaults().slots[0]["button"]
		and WIN_PANEL.card_rect(1) == WIN_PANEL.defaults().slots[1]["button"]
		and GameUI.reward_card_rect(0, 2) == WIN_PANEL.card_rect(0)
		and GameUI.reward_card_rect(1, 2) == WIN_PANEL.card_rect(1)
		and WIN_PANEL.card_rect(0).size.y >= 44.0
		and GameUI.WIN_OK_RECT.size.y >= 44.0)
	var two_options := [rifle_option, fuel_option]
	var two_rec := _win_recorder(card_ctl, two_options, 0, 1.5)
	var two_joined := _win_joined(two_rec)
	_check("cartes réelles : titre et noms alignés sur les options",
		WIN_MODEL.selectable_indices(card_ctl, two_options) == [0, 1]
		and _win_has(two_rec, _win_text("UI_WIN_PICK"))
		and two_joined.contains(ProgressRules.module_name(10, 2))
		and two_joined.contains(ProgressRules.module_name(5, 2))
		and _win_has(two_rec, _win_text("UI_WIN_CARD_STATE_SELECTED"))
		and _win_has(two_rec, _win_text("UI_WIN_CARD_STATE_AVAILABLE"))
		and _win_has(two_rec, _win_text("UI_WIN_CARD_HINT_UNLOCK"))
		and _win_has(two_rec, _win_text("UI_WIN_CONFIRM")), two_joined)
	var one_rec := _win_recorder(card_ctl, [rifle_option], 0, 1.5)
	_check("une seule option : titre singulier et une carte sélectionnée",
		WIN_MODEL.selectable_indices(card_ctl, [rifle_option]) == [0]
		and _win_has(one_rec, _win_text("UI_WIN_PICK_ONE"))
		and _win_has(one_rec, _win_text("UI_WIN_CARD_STATE_SELECTED")))
	card_profile.crystals = 0
	card_ctl.state.reward_crystals = 0
	var expensive_card := WIN_MODEL.card(card_ctl, rifle_option, 0, 0)
	_check("carte trop chère : sélectionnable avec état et hint distincts",
		str(expensive_card.state) == "expensive"
		and bool(expensive_card.selectable) and int(expensive_card.price) > 0
		and WIN_MODEL.selectable_indices(card_ctl, [rifle_option]) == [0],
		str(expensive_card))
	var expensive_rec := _win_recorder(card_ctl, [rifle_option], -1, 1.5)
	_check("carte trop chère : badge, hint et confirmation dessinés",
		_win_has(expensive_rec, _win_text("UI_WIN_CARD_STATE_EXPENSIVE"))
		and _win_has(expensive_rec, _win_text("UI_WIN_CARD_HINT_EXPENSIVE"))
		and _win_has(expensive_rec, _win_text("UI_WIN_CONFIRM")))
	var expensive_selected_rec := _win_recorder(card_ctl, [rifle_option], 0, 1.5)
	_check("carte trop chère sélectionnée : badge sélection distinct",
		_win_has(expensive_selected_rec, _win_text("UI_WIN_CARD_STATE_SELECTED"))
		and _win_has(expensive_selected_rec, _win_text("UI_WIN_CARD_HINT_EXPENSIVE")))
	ProgressRules.unlock_module(card_profile, 10, 2)
	var owned_card := WIN_MODEL.card(card_ctl, rifle_option, 0, 0)
	var owned_after: Dictionary = card_profile.catalog.stats_for(10, 2)
	var owned_price := int(owned_after.get("price", -1))
	var owned_rows: Array = owned_card.get("stats", []) \
		if typeof(owned_card.get("stats", [])) == TYPE_ARRAY else []
	var owned_stats_ok := not owned_rows.is_empty() and owned_price > 0 \
		and int(owned_card.price) == owned_price \
		and not (owned_card.stats_before as Dictionary).is_empty() \
		and not (owned_card.stats_after as Dictionary).is_empty()
	var owned_damage := ""
	for row_value in owned_rows:
		var row: Dictionary = row_value
		if bool(row.get("changed", true)) \
				or str(row.get("before", "")) != str(row.get("after", "")) \
				or str(row.get("after", "")).is_empty():
			owned_stats_ok = false
		if str(row.get("key", "")) == "damage":
			owned_damage = str(row.get("after", ""))
	if not owned_after.has("damage") \
			or owned_damage != str(int(owned_after.get("damage", 0))):
		owned_stats_ok = false
	_check("carte déjà possédée : non sélectionnable, prix et statistiques réels",
		str(owned_card.state) == "owned" and not bool(owned_card.selectable)
		and WIN_MODEL.selectable_indices(card_ctl, [rifle_option]).is_empty()
		and owned_stats_ok, str(owned_card))
	var owned_rec := _win_recorder(card_ctl, [rifle_option], 0, 1.5)
	_check("carte possédée : état, hint, titre aucun, prix et stats réels dessinés",
		_win_has(owned_rec, _win_text("UI_WIN_CARD_STATE_OWNED"))
		and _win_has(owned_rec, _win_text("UI_WIN_CARD_HINT_OWNED"))
		and _win_has(owned_rec, _win_text("UI_WIN_PICK_NONE"))
		and _win_has(owned_rec, _win_text("UI_WIN_CONTINUE"))
		and _win_has(owned_rec, _win_text("UI_WIN_CARD_COST") % owned_price)
		and not _win_strings(owned_rec).has("No stat change")
		and not _win_strings(owned_rec).has("Aucune statistique modifiée")
		and _win_joined(owned_rec).contains(_win_text("UI_SHOP_STAT_HP"))
		and not _win_has(owned_rec, _win_text("UI_WIN_CARD_STATE_SELECTED")),
		_win_joined(owned_rec))
	ProgressRules.unlock_module(card_profile, 10, 3)
	var stale_owned := WIN_MODEL.card(card_ctl, {"type": 10, "level": 1}, 0, 0)
	var stale_expected: Dictionary = card_profile.catalog.stats_for(10, 3)
	var stale_damage_ok := false
	for row_value in stale_owned.get("stats", []):
		var row: Dictionary = row_value
		if str(row.get("key", "")) == "damage":
			stale_damage_ok = str(row.get("after", "")) \
				== str(int(stale_expected.get("damage", 0)))
	_check("carte possédée obsolète : niveau affiché, prix et stats alignés",
		str(stale_owned.state) == "owned" and int(stale_owned.level) == 3
		and int(stale_owned.current_level) == 3
		and int(stale_owned.price) == int(stale_expected.get("price", -1))
		and int(stale_owned.price) > 0 and stale_damage_ok, str(stale_owned))
	var missing_option := {"type": 99999, "level": 1}
	var missing_card := WIN_MODEL.card(card_ctl, missing_option, 0, 10000)
	_check("carte absente du catalogue : aucun prix, niveau ni statistique inventés",
		str(missing_card.state) == "missing" and not bool(missing_card.selectable)
		and int(missing_card.price) < 0 and int(missing_card.level) == 0
		and int(missing_card.current_level) == 0
		and (missing_card.stats as Array).is_empty()
		and (missing_card.stats_before as Dictionary).is_empty()
		and (missing_card.stats_after as Dictionary).is_empty()
		and WIN_MODEL.selectable_indices(card_ctl, [missing_option]).is_empty(),
		str(missing_card))
	var missing_rec := _win_recorder(card_ctl, [missing_option], 0, 1.5)
	var missing_strings := _win_strings(missing_rec)
	_check("carte indisponible : badge, hint et tirets dessinés sans prix ni niveau",
		_win_has(missing_rec, _win_text("UI_WIN_CARD_STATE_MISSING"))
		and _win_has(missing_rec, _win_text("UI_WIN_CARD_HINT_MISSING"))
		and missing_strings.has("—")
		and not _win_has(missing_rec, _win_text("UI_WIN_CARD_COST") % 0)
		and not _win_has(missing_rec, _win_text("UI_WIN_CARD_LEVEL_FIRST") % 1)
		and not _win_strings(missing_rec).has("No stat change")
		and not _win_strings(missing_rec).has("Aucune statistique modifiée")
		and not _win_has(missing_rec, _win_text("UI_WIN_CARD_STATE_SELECTED"))
		and _win_has(missing_rec, _win_text("UI_WIN_CONTINUE")), _win_joined(missing_rec))
	var out_option := {"type": 10, "level": 99}
	var out_card := WIN_MODEL.card(card_ctl, out_option, 0, 10000)
	var missing_dashes := 0
	for shown in missing_strings:
		if shown == "—":
			missing_dashes += 1
	_check("carte indisponible hors catalogue : trois tirets, aucun prix ni niveau",
		str(out_card.state) == "missing" and not bool(out_card.selectable)
		and int(out_card.price) < 0 and int(out_card.level) == 0
		and (out_card.stats as Array).is_empty()
		and WIN_MODEL.selectable_indices(card_ctl, [out_option]).is_empty()
		and GAME_HUD_SKIN.WIN_SKIN._card_level_text(missing_card, "missing") == "—"
		and GAME_HUD_SKIN.WIN_SKIN._card_cost_text(missing_card) == "—"
		and GAME_HUD_SKIN.WIN_SKIN._card_stats_text(missing_card) == "—"
		and missing_dashes >= 3, str(out_card))
	var empty_rec := _win_recorder(card_ctl, [], -1, 1.5)
	_check("aucune amélioration : message dédié et bouton continuer",
		WIN_MODEL.selectable_indices(card_ctl, []).is_empty()
		and _win_has(empty_rec, _win_text("UI_WIN_NO_UPGRADE_BODY"))
		and _win_has(empty_rec, _win_text("UI_WIN_PICK_NONE"))
		and _win_has(empty_rec, _win_text("UI_WIN_CONTINUE")))
	card_profile.unlocked_modules = []
	ProgressRules.unlock_module(card_profile, 10, 1)
	card_profile.crystals = 10000
	var mixed_options := [{"type": 10, "level": 1}, fuel_option]
	_check("liste mixte : seule la carte déblocable est sélectionnable",
		WIN_MODEL.selectable_indices(card_ctl, mixed_options) == [1])
	var mixed_rec := _win_recorder(card_ctl, mixed_options, 1, 1.5)
	_check("liste mixte : titre singulier pour une seule carte sélectionnable",
		_win_has(mixed_rec, _win_text("UI_WIN_PICK_ONE"))
		and not _win_has(mixed_rec, _win_text("UI_WIN_PICK"))
		and _win_has(mixed_rec, _win_text("UI_WIN_CARD_STATE_OWNED"))
		and _win_has(mixed_rec, _win_text("UI_WIN_CARD_STATE_SELECTED"))
		and _win_has(mixed_rec, _win_text("UI_WIN_CARD_HINT_UNLOCK")),
		_win_joined(mixed_rec))
	var hint_locales_ok := true
	var parsed_hints: Variant = JSON.parse_string(
		FileAccess.get_file_as_string("res://Data/ui_texts.json"))
	var hint_locales: Dictionary = parsed_hints as Dictionary \
		if typeof(parsed_hints) == TYPE_DICTIONARY else {}
	var forbidden_hints := ["unlocked now", "unlock now", "débloquée maintenant",
		"débloquée, achat", "открыто сейчас", "откроется, покупка"]
	var confirm_words := {"default": "confirm", "fr": "confirmer", "ru": "подтвер"}
	var hint_detail: Array = []
	for lang in ["default", "fr", "ru"]:
		var locale: Dictionary = hint_locales.get(lang, {}) \
			if typeof(hint_locales.get(lang, {})) == TYPE_DICTIONARY else {}
		var unlock_hint := str(locale.get("UI_WIN_CARD_HINT_UNLOCK", "")).to_lower()
		var expensive_hint := str(locale.get("UI_WIN_CARD_HINT_EXPENSIVE", "")).to_lower()
		if unlock_hint.is_empty() or expensive_hint.is_empty() \
				or not unlock_hint.contains(str(confirm_words[lang])) \
				or not expensive_hint.contains(str(confirm_words[lang])):
			hint_locales_ok = false
		for forbidden in forbidden_hints:
			if unlock_hint.contains(forbidden) or expensive_hint.contains(forbidden):
				hint_locales_ok = false
		hint_detail.append("%s: %s / %s" % [lang, unlock_hint, expensive_hint])
	_check("hints de déblocage : formulation avant confirmation en trois langues",
		hint_locales_ok, " | ".join(hint_detail))
	# Ancien rapport migré : aucun zéro ni durée inventés.
	var legacy_ctl := _controller(_default_state(), 0, 0, false)
	var legacy_profile: ShipState = legacy_ctl.ship.source_state
	legacy_ctl.state.level_number = 3
	legacy_ctl.state.phase = GameState.Phase.WON
	legacy_ctl.state.time_frames = 0
	legacy_ctl.state.reward_crystals = 27
	legacy_profile.crystals = 11
	legacy_profile.pending_reward = {"levelX": 0, "levelY": 0, "crystals": 27,
		"options": [], "returnRoute": "hangar", "grabber": 0}
	var legacy_report: Dictionary = BATTLE_REPORT.from_saved({},
		legacy_ctl.state, legacy_profile, true)
	legacy_ctl.state.battle_report = legacy_report
	var legacy_metrics := WIN_MODEL.metrics(legacy_ctl, legacy_report)
	var legacy_objectives := WIN_MODEL.objectives(legacy_report)
	var legacy_rewards := WIN_MODEL.rewards(legacy_ctl, legacy_report)
	_check("rapport hérité : tirets, aucun zéro ni bonus inventé",
		bool(legacy_metrics.legacy) and str(legacy_metrics.duration) == "—"
		and str(legacy_metrics.damage_dealt) == "—"
		and str(legacy_metrics.damage_taken) == "—"
		and str(legacy_metrics.kills) == "—" and str(legacy_metrics.shots) == "—"
		and not bool(legacy_metrics.has_weapon)
		and str(legacy_metrics.best_weapon) == "—"
		and bool(legacy_objectives.legacy) and not bool(legacy_rewards.known_before)
		and int(legacy_rewards.before) == 0 and int(legacy_rewards.loot) == 0
		and int(legacy_rewards.base) == 27 and int(legacy_rewards.total) == 27
		and int(legacy_rewards.final) == 38, str(legacy_rewards))
	var legacy_strings := _win_strings(_win_recorder(legacy_ctl, [], -1, 1.5))
	_check("panneau hérité : tirets dessinés, pas de 00:00",
		legacy_strings.has("—") and not legacy_strings.has("00:00"),
		str(legacy_strings))
	# Reprise d'une récompense en attente : durée lue dans le rapport.
	var restored_ctl := _controller(_default_state(), 0, 0, false)
	var restored_profile: ShipState = restored_ctl.ship.source_state
	restored_profile.crystals = 105
	restored_ctl.state.level_number = 3
	restored_ctl.state.phase = GameState.Phase.WON
	restored_ctl.state.time_frames = 0
	restored_ctl.state.reward_crystals = 27
	restored_profile.pending_reward = {"levelX": 0, "levelY": 0, "crystals": 27,
		"baseCrystals": 20, "performanceBonus": 7, "bossBonus": 0,
		"crystalsBefore": 100, "lootCrystals": 5, "modulesAlive": 4,
		"modulesTotal": 6, "stored": 3, "report": damaged_report.duplicate(true),
		"options": [], "returnRoute": "hangar", "grabber": 0}
	var pending_report: Dictionary = restored_profile.pending_reward.report
	var restored_report: Dictionary = BATTLE_REPORT.from_saved(pending_report,
		restored_ctl.state, restored_profile, true)
	restored_ctl.state.battle_report = restored_report
	var restored_metrics := WIN_MODEL.metrics(restored_ctl,
		WIN_MODEL.report_for(restored_ctl))
	var restored_ship := WIN_MODEL.ship_info(restored_ctl, restored_report)
	_check("reprise en attente : durée et télémétrie relues du rapport",
		int(restored_report.get("frames", 0)) == 3120
		and str(restored_metrics.duration) == "00:52"
		and str(restored_metrics.damage_taken) == "27"
		and str(restored_metrics.kills) == "87"
		and int(restored_ship.alive) == 4 and int(restored_ship.total) == 6
		and int(restored_ship.stored) == 3, str(restored_metrics))
	# HUD de combat entièrement masqué derrière la fenêtre de fin.
	var finished_rec := _win_recorder(ctl, [], -1, 1.5)
	var direct_rec := HudDrawRecorder.new()
	GAME_HUD_SKIN._draw_end_panel(direct_rec, direct_rec, ctl,
		Vector2(-200, -200), 1.5, [], "", null, Vector2(App.STAGE_SIZE), -1)
	_check("HUD de combat masqué derrière la fenêtre de fin",
		finished_rec.strings.size() == direct_rec.strings.size()
		and finished_rec.rects.size() == direct_rec.rects.size()
		and finished_rec.textures == direct_rec.textures,
		"%d/%d textes, %d/%d rects" % [finished_rec.strings.size(),
			direct_rec.strings.size(), finished_rec.rects.size(),
			direct_rec.rects.size()])
	# Plusieurs ratios : panneau, cartes et bouton contenus et assez grands.
	var geom = WIN_PANEL.defaults()
	var ratio_specs := [Vector2(1024, 768), Vector2(1280, 720),
		Vector2(1920, 1200), Vector2(720, 1280), Vector2(2400, 1080),
		Vector2(2520, 1080)]
	STAGE_LAYOUT.force_fill_width = true
	for size_value in ratio_specs:
		var screen_size: Vector2 = size_value
		var stage := Control.new()
		STAGE_LAYOUT.fit_extended(stage, Rect2(Vector2.ZERO, screen_size))
		var extra := maxf(0.0, stage.size.x - 820.0) * 0.5
		var shift := Vector2(extra, 0.0)
		var panel_local := Rect2(geom.panel.position + shift, geom.panel.size)
		var ok_local := Rect2(geom.ok.position + shift, geom.ok.size)
		var card0_local := Rect2((geom.slots[0]["button"] as Rect2).position + shift,
			(geom.slots[0]["button"] as Rect2).size)
		var card1_local := Rect2((geom.slots[1]["button"] as Rect2).position + shift,
			(geom.slots[1]["button"] as Rect2).size)
		var panel_phys := Rect2(stage.position + panel_local.position * stage.scale,
			panel_local.size * stage.scale)
		var ok_phys := Rect2(stage.position + ok_local.position * stage.scale,
			ok_local.size * stage.scale)
		var card0_phys := Rect2(stage.position + card0_local.position * stage.scale,
			card0_local.size * stage.scale)
		var card1_phys := Rect2(stage.position + card1_local.position * stage.scale,
			card1_local.size * stage.scale)
		var screen_rect := Rect2(Vector2.ZERO, screen_size)
		var inside := screen_rect.grow(0.5).encloses(panel_phys) \
			and panel_phys.encloses(ok_phys) and panel_phys.encloses(card0_phys) \
			and panel_phys.encloses(card1_phys) \
			and not ok_phys.intersects(card0_phys) \
			and not ok_phys.intersects(card1_phys)
		_check("panneau de fin contenu et tactile à %dx%d" % [int(screen_size.x),
				int(screen_size.y)],
			inside and ok_phys.size.y >= 40.0 and ok_phys.size.x >= 120.0
			and card0_phys.size.y >= 40.0 and card0_phys.size.x >= 180.0
			and minf(stage.scale.x, stage.scale.y) >= 0.85,
			"panneau %s / OK %s / carte %s / échelle %s" % [panel_phys,
				ok_phys, card0_phys, str(stage.scale)])
		stage.free()
	STAGE_LAYOUT.force_fill_width = false
	_end()


func _test_state_transitions() -> void:
	_start("transitions d'état")
	var controller := _controller(_default_state(), 0, 0, false)
	_check("état initial READY", controller.state.phase == GameState.Phase.READY)
	_check("pas de simulation en READY", not controller.state.is_playing())
	var time_before := controller.state.time_frames
	controller.step()
	_check("step ignoré en READY", controller.state.time_frames == time_before)
	controller.start()
	_check("état PLAYING", controller.state.phase == GameState.Phase.PLAYING)
	_check("begin idempotent", not controller.state.begin())
	controller.state.win(true)
	_check("victoire unique", not controller.state.win(true))
	_check("défaite refusée après victoire", not controller.state.lose("x"))
	_check("phase finale WON", controller.state.phase == GameState.Phase.WON)
	check_state_phase_name()
	_end()


func check_state_phase_name() -> void:
	_check("nom de phase", GameState.Phase.WON == 2)
