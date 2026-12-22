class_name EnemyDatabase
extends RefCounted
## Inventaire des ennemis et de leurs données d'origine.
##
## Les valeurs numériques viennent de `Data/enemies.json`, des attributs des
## objets extraits (`Data/objects.json`) et des formules de `AlienSettings.as`,
## `Galaxy.as`, `Wave.as` et `AlienBaseGenerator.as`. Ce fichier ne contient
## aucune logique de déplacement : il fournit des profils indépendants du rendu.
##
## Certitude :
## - `exact` : classe, objet, animation, bornes et PV lus dans l'APK ;
## - `formula` : valeur calculée par une formule AS3 reproduite ;
## - `fallback` : champ absent des données extraites, valeur de repli
##   explicitement documentée (jamais présentée comme originale).

const ENEMIES_PATH := "res://Data/enemies.json"

var data: Dictionary = {}
var profiles: Dictionary = {}
var loaded := false
var error := ""


func load_data() -> bool:
	if loaded:
		return true
	var file := FileAccess.open(ENEMIES_PATH, FileAccess.READ)
	if file == null:
		error = "enemies.json illisible"
		return false
	var text := file.get_as_text()
	file.close()
	var json := JSON.new()
	if json.parse(text) != OK:
		error = "enemies.json invalide ligne %d : %s" % [
			json.get_error_line(), json.get_error_message()]
		return false
	if typeof(json.data) != TYPE_DICTIONARY:
		error = "enemies.json : racine inattendue"
		return false
	data = json.data
	var sizes := data.get("sizes", {}) as Dictionary
	if not sizes.has("small") or not sizes.has("middle") or not sizes.has("big"):
		error = "enemies.json : tailles manquantes"
		return false
	_build_profiles()
	loaded = true
	return true


func _build_profiles() -> void:
	profiles.clear()
	# -- Aliens de vagues : une seule classe AS3, trois tailles. -------------
	_add("alien_small", {
		"label": "Alien petit", "as3": "gameObjects.Alien", "object": "alien_small_body",
		"role": "alien", "waveKey": "small", "size": 1, "bounds": 15.0,
		"texture": 33, "frames": 2, "spriteName": "Enemy_s",
		"hpBase": 1, "certainty": "exact",
		"source": "AlienSettings.init(1, niveau, hpMultiplier)",
	})
	_add("alien_middle", {
		"label": "Alien moyen", "as3": "gameObjects.Alien", "object": "alien_medium_body",
		"role": "alien", "waveKey": "middle", "size": 8, "bounds": 24.0,
		"texture": 36, "frames": 2, "spriteName": "Enemy_m",
		"hpBase": 4, "certainty": "exact",
		"source": "AlienSettings.init(8, niveau, hpMultiplier)",
	})
	_add("alien_big", {
		"label": "Alien grand", "as3": "gameObjects.Alien", "object": "alien_large_body",
		"role": "alien", "waveKey": "big", "size": 64, "bounds": 35.0,
		"texture": 38, "frames": 2, "spriteName": "Enemy_b",
		"hpBase": 32, "certainty": "exact",
		"source": "AlienSettings.init(64, niveau, hpMultiplier)",
		"parts": [40, 42],
	})
	# -- Rôles étendus : variantes déterministes des trois tailles. ---------
	_add("alien_fast", {
		"label": "Alien rapide", "as3": "gameObjects.Alien", "object": "alien_small_body",
		"role": "fast", "waveKey": "small", "size": 1, "bounds": 15.0,
		"texture": 33, "frames": 2, "spriteName": "Enemy_s",
		"hpBase": 1, "certainty": "extension",
		"source": "Rôle ajouté : petit alien, télégraphe 32 images puis ruée",
		"note": "Hors AS3 : attribué par EnemyLevelConfig.role_for_spawn",
	})
	_add("alien_tank", {
		"label": "Alien résistant", "as3": "gameObjects.Alien", "object": "alien_large_body",
		"role": "tank", "waveKey": "big", "size": 64, "bounds": 35.0,
		"texture": 38, "frames": 2, "spriteName": "Enemy_b",
		"hpBase": 32, "certainty": "extension",
		"source": "Rôle ajouté : grand alien blindé, télégraphe 42 images puis coup lourd",
		"note": "Hors AS3 : PV ×1,6, réduction de dégâts 20 %, vitesse ×0,65",
		"parts": [40, 42],
	})
	_add("alien_ranged", {
		"label": "Alien à distance", "as3": "gameObjects.Alien", "object": "alien_medium_body",
		"role": "ranged", "waveKey": "middle", "size": 8, "bounds": 24.0,
		"texture": 36, "frames": 2, "spriteName": "Enemy_m",
		"hpBase": 4, "certainty": "extension",
		"source": "Rôle ajouté : moyen alien tireur, visée télégraphiée 42 images",
		"note": "Hors AS3 : portée 150 à 280 px, tir verrouillé après le télégraphe",
	})
	_add("alien_support", {
		"label": "Alien soutien", "as3": "gameObjects.Alien", "object": "alien_medium_body",
		"role": "support", "waveKey": "middle", "size": 8, "bounds": 24.0,
		"texture": 36, "frames": 2, "spriteName": "Enemy_m",
		"hpBase": 4, "certainty": "extension",
		"source": "Rôle ajouté : moyen alien soigneur, pulsation télégraphiée 48 images",
		"note": "Hors AS3 : soigne 20 % des PV maximaux dans un rayon de 170 px",
	})
	# -- Ennemi spécial : la tête-espionne. ---------------------------------
	_add("alien_spy", {
		"label": "Espion alien", "as3": "gameObjects.AlienSpy", "object": "object_060",
		"role": "spy", "size": 1, "bounds": 15.0,
		"texture": 186, "textureAttached": 187, "textureHead": 188, "frames": 1,
		"hpBase": 5, "certainty": "formula",
		"source": "HP = 5 + niveau / 2 (AlienSpy.constructor)",
		"note": "bounds absent de alien_spy ; repli sur les 15 px du petit alien",
	})
	# -- Parties statiques de la base-boss. ---------------------------------
	_add("lair_heart", {
		"label": "Cœur alien", "as3": "gameObjects.AlienHeart", "object": "object_013",
		"role": "boss_heart", "size": 17, "bounds": 17.0,
		"texture": 117, "texture2": 118, "frames": 1, "hpBase": 25,
		"certainty": "exact", "source": "lair_h : HP 25, bounds 17",
	})
	_add("lair_egg", {
		"label": "Œuf alien", "as3": "gameObjects.AlienEgg", "object": "object_103",
		"role": "boss_egg", "size": 17, "bounds": 17.0,
		"texture": 121, "frames": 2, "hpBase": 13, "delay": 169,
		"damage": 1, "certainty": "exact", "source": "lair_e + AlienEgg",
	})
	_add("lair_shoot", {
		"label": "Tourelle alien", "as3": "gameObjects.AlienShootLair", "object": "object_107",
		"role": "boss_shooter", "size": 17, "bounds": 17.0,
		"texture": 122, "frames": 1, "hpBase": 13, "delay": 140,
		"range": 1000.0, "damage": 1, "certainty": "exact",
		"source": "lair_s + AlienShootLair.baseShoot",
	})
	_add("lair_base", {
		"label": "Bloc de base", "as3": "gameObjects.AlienBaseUnit", "object": "object_045",
		"role": "boss_block", "size": 28, "bounds": 25.0,
		"texture": 123, "frames": 1, "hpBase": 20, "delay": 1000,
		"damage": 0, "certainty": "exact", "source": "lair_b + AlienBaseUnit",
	})
	# -- Hazards et décor de la base. ---------------------------------------
	_add("lair_beamer", {
		"label": "Faisceau mobile", "as3": "gameObjects.AlienBeamer", "object": "object_009",
		"role": "boss_beam", "texture": 83, "frames": 1,
		"damage": 1, "certainty": "exact",
		"source": "AlienBeamer : oscillation lente, collision sur le faisceau visible, un module par impact avec recharge partagée par cible",
	})
	_add("lair_ray", {
		"label": "Rayon de base", "as3": "gameObjects.AlienBaseRay", "object": "object_011",
		"role": "boss_ray", "texture": 124, "textureEnd": 125, "frames": 1,
		"damage": 1, "certainty": "exact",
		"source": "AlienBaseRay.update : 44 pas de 10 px, rayon 25",
	})
	_add("lair_taker", {
		"label": "Bras ravisseur", "as3": "gameObjects.AlieBaseTaker", "object": "base_interior_taker",
		"role": "boss_taker", "texture": 183, "frames": 2,
		"certainty": "exact", "source": "AlieBaseTaker.update",
	})
	_add("lair_hand", {
		"label": "Main alien", "as3": "gameObjects.AlienPart", "object": "alien_arm_",
		"role": "decor", "texture": 40, "frames": 2, "certainty": "exact",
		"source": "AlienPart / Enemy_hand, composition d'alien_B",
	})
	_add("lair_side", {
		"label": "Paroi de base", "as3": "engine.MSprite", "object": "object_062",
		"role": "decor", "texture": 127, "frames": 1, "certainty": "exact",
		"source": "AlienBaseGenerator.addSides",
	})
	_add("lair_pipes", {
		"label": "Conduits de base", "as3": "engine.MSprite", "object": "object_072",
		"role": "decor", "texture": 126, "frames": 1, "certainty": "exact",
		"source": "AlienBaseGenerator.addLairObj",
	})


func _add(id: String, values: Dictionary) -> void:
	var profile := values.duplicate(true)
	profile["id"] = id
	profiles[id] = profile


func get_profile(id: String) -> Dictionary:
	return (profiles.get(id, {}) as Dictionary).duplicate(true)


func get_profile_shared(id: String) -> Dictionary:
	## Référence en lecture seule au profil : les chemins chauds (rendu par
	## image, IA) l'utilisent pour éviter une copie profonde par appel. Ne
	## jamais modifier le dictionnaire retourné.
	return profiles.get(id, {}) as Dictionary


func has_profile(id: String) -> bool:
	return profiles.has(id)




func inventory() -> Array:
	var result: Array = []
	for id in profiles.keys():
		var profile := profiles[id] as Dictionary
		result.append({
			"id": id,
			"label": profile.get("label", id),
			"as3": profile.get("as3", ""),
			"object": profile.get("object", ""),
			"role": profile.get("role", ""),
			"size": profile.get("size", 0),
			"bounds": profile.get("bounds", 0.0),
			"hpBase": profile.get("hpBase", 0),
			"certainty": profile.get("certainty", "exact"),
			"source": profile.get("source", ""),
			"note": profile.get("note", ""),
		})
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return str(a["id"]) < str(b["id"]))
	return result


func summary() -> Dictionary:
	return {
		"ok": loaded,
		"error": error,
		"count": profiles.size(),
		"profiles": inventory(),
	}
