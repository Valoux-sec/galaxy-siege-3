class_name HangarAssets
extends "res://scripts/hangar/hangar_assets_layers.gd"


static func hd_turret_override_metrics(module: ShipModule) -> Dictionary:
	## Géométrie de l'art fourni pour ce niveau ; vide si aucun PNG n'est
	## déclaré dans `HD_TURRET_OVERRIDES`.
	if not uses_hd_turret_art(module):
		return {}
	return hd_turret_art_metrics(module.type_id, module.level)


static func draw_thumbnail(canvas, center: Vector2, layers: Array, max_scale: float,
		side: float, alpha: float = 1.0) -> void:
	# Le pivot de tir n'est pas le centre visuel. Calculer le rectangle de
	# toutes les couches après rotation pour cadrer aussi les canons longs.
	var bounds := Rect2()
	for layer in layers:
		var texture: Texture2D = layer.get("texture")
		if texture == null:
			continue
		var pose := layer_pose(layer.get("offset", Vector2.ZERO), layer.get("rotation", 0.0))
		var transform := Transform2D(pose.rotation, layer.get("scale", Vector2.ONE), 0.0, pose.offset)
		var size := display_size(texture)
		var rect := transform * Rect2(-size * 0.5, size)
		bounds = bounds.merge(rect) if bounds.has_area() else rect
	if bounds.has_area():
		var factor := minf(max_scale, side / maxf(bounds.size.x, bounds.size.y))
		draw_layers(canvas, center - bounds.get_center() * factor, layers, factor, alpha)


static func rocket_art(level: int, with_fire: bool) -> Texture2D:
	## Rocket.frame = (niveau - 1) * 2 + 1 pour le projectile (avec feu) ; le
	## module du hangar utilise l'image paire, sans feu. Les 20 niveaux
	## utilisent leur PNG HD fourni ; au-delà, le niveau 20 est réutilisé
	## (l'original ne génère que dix trames). La flamme des niveaux 2 à 20 est
	## un calque séparé (`rocket_flame_art`) dessiné par GameView.
	var art_level := clampi(level, ROCKET_LEVEL_MIN, ROCKET_LEVEL_MAX)
	var custom := rocket_level_art(art_level)
	if custom != null:
		return custom
	var frames := _rocket_frames()
	if frames.is_empty():
		return null
	var key := "rocket:%d:%s" % [level, with_fire]
	if _textures.has(key):
		return _textures[key] as Texture2D
	var entry: Dictionary = frames[clampi(level - 1, 0, frames.size() - 1)]
	var image: Image = entry.get("image" if with_fire else "baseImage", null)
	if image == null:
		return null
	var result := ImageTexture.create_from_image(image)
	_textures[key] = result
	return result


static func rocket_uses_hd_art(level: int) -> bool:
	## Vrai quand le PNG HD du niveau est disponible ; le repli généré
	## contient déjà sa propre flamme dans `with_fire`.
	return rocket_level_art(clampi(level, ROCKET_LEVEL_MIN,
		ROCKET_LEVEL_MAX)) != null


static func rocket_has_flame(level: int) -> bool:
	## Le PNG du niveau 1 n'a pas de flamme ; les niveaux 2 à 20 en ont une.
	## Le calque séparé n'est dessiné que pour l'art HD et si sa texture existe.
	return level > 1 and rocket_uses_hd_art(level) and rocket_flame_art() != null


static func rocket_module_size(level: int) -> Vector2:
	## Empreinte cible de l'enfant `rocket` : même image que le projectile
	## (sans feu), réduite pour tenir dans le canal du boîtier. Dans l'original,
	## Module_rock (20 px) est plus court que ModuleT_rocket (24 px) ; ici le
	## boîtier fait 32 px de long, donc la roquette fait 30 x 7 à 30 x 10 selon
	## le PNG HD (30 x 7 au niveau 1, 30 x 15 pour le repli généré).
	var full := rocket_art(level, false)
	if full == null:
		return Vector2.ZERO
	var source_size := full.get_size()
	if source_size.x <= 0.0 or source_size.y <= 0.0:
		return source_size
	var target_width := rocket_module_width()
	var target_height := maxi(1, int(round(
		float(target_width) * source_size.y / source_size.x)))
	return Vector2(target_width, target_height)


static func rocket_module_source_size(level: int) -> Vector2:
	## Taille réelle de la texture source, haute résolution comprise.
	var full := rocket_art(level, false)
	if full == null:
		return Vector2.ZERO
	return full.get_size()


static func rocket_module_draw_scale(level: int) -> Vector2:
	## Échelle qui ramène la texture HAUTE RÉSOLUTION à la largeur du module :
	## le dessin garde le détail du PNG au lieu d'une image déjà réduite.
	var source_size := rocket_module_source_size(level)
	if source_size.x <= 0.0:
		return Vector2.ONE
	return Vector2.ONE * (float(rocket_module_width()) / source_size.x)


static func rocket_hd_factor(level: int) -> float:
	## Facteur de conversion pour le projectile en vol : son échelle est
## calibrée sur la largeur de référence, or la texture est maintenant en
	## haute résolution. Sans ce facteur, une roquette HD mesurerait 996 px.
	var source_size := rocket_module_source_size(level)
	if source_size.x <= 0.0:
		return 1.0
	return float(ROCKET_PROJECTILE_REFERENCE_WIDTH) / source_size.x


static func rocket_module_art(level: int) -> Texture2D:
	## Enfant `rocket` du module : la texture source, HAUTE RÉSOLUTION. La
	## taille à l'écran est donnée par `rocket_module_draw_scale`, jamais
	## par un resize destructif au chargement.
	return rocket_art(level, false)


static func mounted_layers(module: ShipModule, base_level: int) -> Array:
	## Composition commune en vol, dans les menus et dans le laboratoire.
	## Les planches sont partagées. Le plan retourné est en lecture seule.
	if module == null:
		return []
	var k := module.type_id
	var lv := module.level
	var key := _generated_key(module,base_level)
	if _mounted.has(key):
		return _mounted[key]
	var front := EQUIPMENT.texture(k,lv)
	if front == null:
		return module_layers(module,base_level)
	var layers := []
	_add_module_base(layers,base_level,55 if k==35 else 44)
	var upright := PI/2.0
	_add(layers,front,Vector2.ZERO,upright)
	var top: Dictionary = layers.back()
	top["kind"]="mount"
	if k>=5:
		var moving := EQUIPMENT.texture(k,lv,1)
		match k:
			5:
				# Même rectangle et même taille logique pour la jauge et le verre.
				_add_fuel_fill(layers,{"fill":moving,"scale":Vector2.ONE/3.0,"top":39,"bottom":117})
				_add(layers,EQUIPMENT.texture(k,lv,2),Vector2.ZERO,upright)
			20,40:
				_add(layers,moving,Vector2.ZERO,upright)
				layers.back()["rotor"]=true
			25:
				if lv<=3:
					var offsets := grabber_claw_offsets(lv)
					for i in range(offsets.size()):
						_add(layers,moving,offsets[i],0.0,Vector2.ONE,false,true,false,false,i)
				else:
					_add(layers,moving,Vector2.ZERO,upright)
					layers.back()["rotor"]=true
			30:
				_add(layers,moving,Vector2.ZERO,0.0,Vector2.ONE,true)
				_add_rocket_child(layers,EQUIPMENT.texture(k,lv,2))
			55,56,57:
				_add(layers,moving,Vector2.ZERO,upright,Vector2.ONE,false,false,false,true)
			_:
				var muzzle := float(gun_metrics(module).get("shootPoint",GameGun.SHOOT_POINT))
				_add(layers,moving,Vector2(muzzle*0.5,0),0.0,Vector2(muzzle/42.0,1.0),true)
				layers.back()["barrel"]=true
				_add(layers,EQUIPMENT.texture(k,lv,2),Vector2.ZERO,0.0,Vector2.ONE,true)
				layers.back()["pivot"]=true
	_mounted[key]=layers
	return layers


static func module_layers(module: ShipModule, base_level: int) -> Array:
	## Composition de secours des installations sans planches, et contrôle des sources.
	## `base_level` est toujours fourni explicitement : niveau global du vaisseau
	## pour les écrans de jeu, le hangar, la boutique, l'atelier de craft et
	## l'atelier des modules. Le châssis (baseniveau2..10.png) suit ce niveau de
	## base et jamais le niveau du module : améliorer le vaisseau ne monte ni ne
	## rétrograde les modules.
	if module == null:
		return []
	var generated_key := _generated_key(module, base_level)
	if _generated.has(generated_key):
		return (_generated[generated_key] as Array).duplicate()
	var layers: Array = []
	match module.type_id:
		0:
			# Cabine personnalisée : art droit, réduit à la zone utile du sprite.
			_add(layers, texture(182, 0), Vector2.ZERO, CABIN_ART_ROTATION,
				cabin_draw_scale())
		1, 2, 3:
			var cabin_level := clampi(module.level, 1, 20)
			var slot := DataStore.find_texture_id("cabin%d_l%d" % [module.type_id, cabin_level])
			var cabin := texture(slot) if slot >= 0 else null
			_add(layers, cabin if cabin != null else texture(195 + module.type_id))
		5, 20, 40:
			var fuel: Dictionary = {}
			if module.type_id == 5:
				fuel = fuel_tank_art(module.level)
				if fuel.is_empty():
					fuel = ART.tank(module.level)
			# Chaque famille de bouclier reçoit ses propres PNG fournis :
			# SHIELD 1-10, PROTOSHIELD 1-5. Le type 40 ne reprend jamais
			# l'art du type 20, et inversement.
			var shield_texture: Texture2D = shield_art(module.level) \
				if module.type_id == 20 else null
			var protoshield_texture: Texture2D = protoshield_art(module.level) \
				if module.type_id == 40 else null
			if not fuel.is_empty():
				# Le réservoir fourni est transparent : le châssis reste derrière,
				# puis un fond sombre et le liquide ambré masqués sur le verre,
				# et enfin l'image du réservoir. Le tout est tourné de +90° pour
				# rester debout après la rotation -90° des modules.
				_add_module_base(layers, base_level)
				var fuel_scale: Vector2 = fuel.get("scale", Vector2.ONE)
				var fuel_mask_scale: Vector2 = fuel.get("mask_scale", fuel_scale)
				_add(layers, fuel["backdrop"], Vector2.ZERO,
					FUEL_TANK_ART_ROTATION, fuel_mask_scale)
				_add_fuel_fill(layers, fuel)
				_add(layers, fuel["art"], Vector2.ZERO, FUEL_TANK_ART_ROTATION, fuel_scale)
			elif shield_texture != null:
				# Bouclier fourni : même châssis que les autres modules, contenu HD
				# du niveau à la place du ModuleT_shield généré.
				_add_module_base(layers, base_level)
				_add(layers, shield_texture, Vector2.ZERO, SHIELD_ART_ROTATION,
					shield_draw_scale(module.level))
			elif protoshield_texture != null:
				# Protobouclier fourni : même principe, avec son propre art.
				_add_module_base(layers, base_level)
				_add(layers, protoshield_texture, Vector2.ZERO,
					PROTOSHIELD_ART_ROTATION, protoshield_draw_scale(module.level))
			else:
				# Émetteurs avancés à six ou quatre pôles, selon la famille.
				_add_module_base(layers, base_level)
				_add(layers, ART.field(module.type_id, module.level), Vector2.ZERO, PI / 2.0)
		25:
			_add_module_base(layers, base_level)
			_add_grabber(layers, module)
		35:
			# Module.updateView : animation = 55 (Module_alienBase).
			_add_module_base(layers, base_level, 55)
			_add_gun(layers, module)
		30:
			# Le châssis de base reste en place ; le boîtier-berceau (rails de
			# lancement) se pose dessus et sert de sur-module : c'est lui qui
			# tourne avec la roquette, avec la même logique que les canons.
			var rocket_base := rocket_base_art(module.level)
			if rocket_base != null:
				_add_module_base(layers, base_level)
				_add(layers, rocket_base, Vector2.ZERO, 0.0, Vector2.ONE, true)
				var rocket := rocket_module_art(module.level)
				if rocket != null:
					_add_rocket_child(layers, rocket, rocket_module_draw_scale(module.level))
			else:
				# Sans le boîtier fourni, on garde le châssis et la roquette, sans
				# réintroduire une tourelle générée.
				_add_module_base(layers, base_level)
				var fallback_rocket := rocket_module_art(module.level)
				if fallback_rocket != null:
					_add_rocket_child(layers, fallback_rocket,
						rocket_module_draw_scale(module.level))
		10, 15, 36, 60, 61, 62:
			_add_module_base(layers, base_level)
			_add_gun(layers, module)
		50:
			# Le canon fabriqué peut atteindre le niveau 38. Seule la couronne
			# de son socle plafonne au niveau 20, le canon conserve ses stats,
			# son pivot et son orientation dynamique.
			_add_module_base(layers, base_level)
			var crown_slot := DataStore.find_texture_id("gun50_l%d" % clampi(module.level, 1, 20))
			if crown_slot >= 0:
				_add(layers, texture(crown_slot))
			_add_gun(layers, module)
		55, 56, 57:
			_add_module_base(layers, base_level)
			_add(layers, ART.ability(module.type_id, module.level), Vector2.ZERO, PI / 2.0,
				Vector2.ONE, false, false, false, true)
		_:
			_add_module_base(layers, base_level)
	# Les panneaux et les diodes de niveau appartiennent à la coque. Ils
	# restent sous le canon orientable et ne reculent pas lors du tir.
	var trim := {"texture": ART.trim(module.type_id, module.level), "kind": "trim",
		"offset": Vector2.ZERO, "rotation": PI / 2.0, "scale": Vector2.ONE, "weapon": false}
	var index := -1
	# Les glissières du berceau encadrent la roquette par-dessus.
	if module.type_id != 30:
		index = layers.find_custom(func(layer): return layer.get("weapon", false))
	layers.insert(index if index >= 0 else layers.size(), trim)
	_generated[generated_key] = layers.duplicate()
	return layers


static func shield_draw_scale(level: int) -> Vector2:
	## Le PNG fait 1024 x 1024 : on le réduit pour que le bouclier visible
	## fasse SHIELD_DRAW_SIZE pixels, sans dépendre de la taille du fichier.
	var texture := shield_art(level)
	if texture == null or texture.get_width() <= 0:
		return Vector2.ONE
	return Vector2.ONE * (SHIELD_DRAW_SIZE / float(texture.get_width()))


static func protoshield_draw_scale(level: int) -> Vector2:
	## Le PNG fait 1024 x 1024 : on le réduit pour que le protobouclier
	## visible fasse PROTOSHIELD_DRAW_SIZE pixels.
	var texture := protoshield_art(level)
	if texture == null or texture.get_width() <= 0:
		return Vector2.ONE
	return Vector2.ONE * (PROTOSHIELD_DRAW_SIZE / float(texture.get_width()))


static func grabber_draw_scale() -> Vector2:
	## Hauteur visible de la pince : 50 px, comme la cellule du module. La
	## pince ouverte et la pince fermée partagent cette échelle.
	var art := grabber_art(true)
	if art == null or art.get_height() <= 0.0:
		return Vector2.ONE
	return Vector2.ONE * (GRABBER_DRAW_HEIGHT / float(art.get_height()))


static func grabber_claw_scale(level: int) -> Vector2:
	## Échelle de l'art de la pince, identique au hangar et en jeu : la pince
	## fournie du niveau 1 est réduite de moitié dans les deux vues. Les drones
	## HD 2-3 ont déjà une taille logique de 33 px : échelle 1. Ils étaient
	## auparavant réduits par l'échelle de la pince (≈ 0,045), ce qui les
	## rendait quasi invisibles en vol et pendant la prise d'un cristal.
	if level == 1:
		return grabber_draw_scale() * 0.5
	if grabber_uses_drone(level):
		return Vector2.ONE
	return grabber_draw_scale()


static func magnet_draw_scale(level: int) -> Vector2:
	## L'aimant garde son empreinte d'origine : 26 x 26 dans une cellule de
	## 52 x 50, comme l'animation 132 du SWF.
	var art := magnet_art(level)
	if art == null or art.get_width() <= 0.0:
		return Vector2.ONE
	return Vector2.ONE * (MAGNET_TEXTURE_SIZE.x / float(art.get_width()))


static func grabber_hold_offset(level: int) -> float:
	## Distance du centre de la pince à la ressource tenue. Taker.as plaçait
	## la cible à x = 15 pour l'art d'origine. Ici, la pince fournie du niveau 1
	## ferme ses mâchoires à 9,08 px du centre : à 15 px le cristal restait
	## ~6 px devant elles. On le tient donc à hauteur des pointes, pour qu'il
	## reste visible entre les mâchoires. C'est un choix de rendu assumé.
	if level == 1:
		var art := grabber_art(true)
		if art != null and art.get_height() > 0.0:
			# Moitié de la hauteur de dessin (25 px), fois le rapport de la
			# pointe dans le PNG (402 / 1107).
			return GRABBER_DRAW_HEIGHT * 0.5 \
				* (GRABBER_JAW_TIP_X / art.get_height())
	return 15.0


static func gun_metrics(module: ShipModule) -> Dictionary:
	# La bouche est mesurée sur la silhouette avant le choix des détails
	# (y compris les recettes). Les niveaux gardent leur portée exacte.
	if module != null and module.type_id != 30:
		var point := EQUIPMENT.metric(module.type_id, module.level)
		if point.size()==2:
			return {"midPoint":float(point[0]),"shootPoint":float(point[1])}
	return source_gun_metrics(module)


static func source_gun_metrics(module: ShipModule) -> Dictionary:
	## Valeurs de Gun.updtaeView : `midX` décale le centre de la texture du
	## canon, et `shootPoint` inclut ce même décalage. Les deux sont exprimés
	## dans le repère local du canon, orienté vers la droite.
	if uses_hd_turret_art(module):
		var hd_metrics := hd_turret_override_metrics(module)
		if not hd_metrics.is_empty():
			return {
				"midPoint": (hd_metrics["layerOffset"] as Vector2).x,
				"shootPoint": float(hd_metrics["muzzle"]),
			}
	var spec := _gun_spec(module)
	if spec.is_empty():
		return {}
	var key := Vector3i(int(spec["base"]), int(spec["seed"]), module.level)
	if _gun_geometry.has(key):
		return (_gun_geometry[key] as Dictionary).duplicate()
	var result := TG.generate_gun(key.x, key.y, key.z)
	if result.is_empty():
		return {}
	var mid_point := float(result.get("midPoint", 0.0))
	var metrics := {
		"midPoint": mid_point,
		"shootPoint": float(result.get("shootPoint", 0.0)) + mid_point,
	}
	_gun_geometry[key] = metrics
	return metrics.duplicate()


static func _add_gun(layers: Array, module: ShipModule) -> void:
	if uses_hd_turret_art(module):
		# Tourelles 60/61/62 : calques du kit visibles au niveau du module
		# (socle, canons et noyaux débloqués progressivement, énergies à leur
		# échelle de croissance). Le composite PNG du palier reste le repli.
		if TURRET_KIT.has_kit(module.type_id):
			var kit_layers := TURRET_KIT.static_layers(module.type_id, module.level)
			if not kit_layers.is_empty():
				layers.append_array(kit_layers)
				return
		var hd_metrics := hd_turret_override_metrics(module)
		if not hd_metrics.is_empty():
			# Le pivot du PNG est déjà placé sur le module par `layerOffset` ;
			# le dessin garde la rotation de visée du canon en vol.
			var hd_scale := Vector2.ONE * float(hd_metrics["scale"])
			_add(layers, hd_metrics["texture"], hd_metrics["layerOffset"],
				0.0, hd_scale, true)
			return
	var spec := _gun_spec(module)
	if spec.is_empty():
		return
	var metrics := gun_metrics(module)
	if metrics.is_empty():
		return
	var mid := float(metrics["midPoint"])
	var muzzle := float(metrics["shootPoint"])
	var weapon := ART.gun(module.type_id, module.level, mid, muzzle, int(spec["seed"]))
	_add(layers, weapon, Vector2(mid, 0), 0.0, Vector2.ONE, true)


static func _add_grabber(layers: Array, module: ShipModule) -> void:
	# Les niveaux 1 à 3 sortent du module : GameView masque leurs couches
	# statiques et les redessine à leur extrémité (câble + pince au niveau 1,
	# pince sans câble aux niveaux 2-3). L'aimant des niveaux 4 à 20 reste
	# toujours fixe sur le module : sa couche statique n'est jamais masquée.
	# Le joueur n'a fourni que la pince DU NIVEAU 1 (grabberferme.png et sa
	# variante ouverte) : elle ne doit remplacer que ce niveau. Les niveaux
	# 2-3 utilisent leurs drones HD `grabber2.png` et `grabber3.png`, et les
	# niveaux 4 à 20 leur aimant fourni (magnet4.png à magnet10.png, aimant
	# du niveau 10 réutilisé jusqu'au niveau 20).
	if module.level != 1:
		if uses_magnet(module.level):
			var magnet := magnet_art(module.level)
			if magnet != null:
				_add(layers, magnet, Vector2.ZERO, 0.0, magnet_draw_scale(module.level),
					false, true)
			return
		# Taker2 niveaux 2-3 : un drone HD au niveau 2, deux au niveau 3.
		# Les drones au repos n'ont aucune flamme : ni dans les couches
		# statiques (hangar, boutique, atelier, lab), ni en jeu quand ils
		# sont sur le module. `GameView` ne dessine la flamme que lorsque le
		# drone sort, transporte ou revient.
		var drone := grabber_drone_art(module.level)
		if drone == null:
			return
		var offsets := grabber_claw_offsets(module.level)
		for slot in range(offsets.size()):
			_add(layers, drone, offsets[slot] as Vector2, 0.0, Vector2.ONE,
				false, true, false, false, slot)
		return
	var art := grabber_art(true)
	if art == null:
		return
	# Niveau 1 : la pince fournie, réduite de moitié. Comme toutes les autres
	# couches (drones des niveaux 2-3, aimants 4+, châssis), elle ne porte
	# AUCUNE rotation propre : `draw_layers` et `GameView` lui appliquent déjà
	# MODULE_ART_ROTATION, la même rotation que dans Module.getNew. Le -90°
	# qu'elle portait en plus la faisait ouvrir à 90° du mauvais côté : le PNG
	# ouvre vers +x, exactement comme le sprite d'origine `Ship_zahvat`, et la
	# pince visait en haut à gauche au lieu de suivre l'axe du module.
	var scale := grabber_claw_scale(1)
	for offset in grabber_claw_offsets(1):
		_add(layers, art, offset, 0.0, scale, false, true)
