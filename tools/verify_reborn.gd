extends Node
## Vérifications complémentaires hors export. Lancer depuis la racine du jeu
## godot --headless res://tools/verify_reborn.tscn -- --verify-data

var checks := 0
var failures: Array[String] = []


func _check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures.append(label)


func _ready() -> void:
	if not App.test_mode:
		push_error("La scène de vérification exige -- --verify-data.")
		get_tree().quit(2)
		return
	call_deferred("_run")


func _run() -> void:
	var prefix := "user://reborn_check_%s_%s" % [OS.get_process_id(), Time.get_ticks_usec()]
	var path := prefix + "/save.json"
	var state := ShipState.create_default()
	_check(not state.save_reset_to_file(ShipState.PROFILE_PATH), "profil réel isolé")
	state.crystals = 14
	_check(state.save_to_file(path + ".tmp"), "création du temporaire")
	# La résolution de l'horodatage du système de fichiers est d'une seconde.
	await get_tree().create_timer(1.2).timeout
	state.crystals = 83
	var old := path + ".tmp"
	var main := FileAccess.open(path, FileAccess.WRITE)
	main.store_string(state.to_json())
	main.close()
	_check(state.load_from_file(path) and state.crystals == 83, "temporaire ancien ignoré")
	state.crystals = 92
	_check(state.save_to_file(old), "temporaire récent complet")
	var recovered := ShipState.create_default()
	_check(recovered.load_from_file(path) and recovered.crystals == 92, "reprise de la transaction")
	_check(not FileAccess.file_exists(old) and FileAccess.file_exists(path + ".bak"), "miroir restauré")
	var corrupt := state.to_dict()
	corrupt["crystals"] = []
	main = FileAccess.open(path, FileAccess.WRITE)
	main.store_string(JSON.stringify(corrupt))
	main.close()
	_check(recovered.load_from_file(path) and recovered.crystals == 92, "lecture du secours sur JSON mal typé")
	var legacy := state.to_dict()
	legacy.erase("level")
	legacy.erase("completed")
	legacy["currentLevelX"] = 4
	legacy["completedLevelX"] = 3
	legacy["unlockedModules"] = {"20": 2}
	_check(recovered.from_dict(legacy) and recovered.current_level.x == 4
		and recovered.completed_level.x == 3 and recovered.unlocked_modules.has([20, 2]),
		"coordonnées et catalogue des anciens profils")
	recovered.apply_touch_settings({"fpsCap": [], "scale": {}, "haptics": null})
	_check(recovered.fps_cap == 60 and recovered.touch_scale == 1.0 and recovered.touch_haptics_enabled,
		"préférences de pilotage mal typées")
	var prefs := prefix + "/options.json"
	_check(App.write_text_atomic(prefs, '{"language":"fr"}') and App.write_text_atomic(prefs, "{"),
		"simulation de préférence tronquée")
	_check(Localizer.read_stored_language(prefs) == "fr", "langue de secours")
	Audio.apply_settings({"MUSVOL": [], "FXVOL": {}, "MUSENABLED": null})
	_check(Audio.music_volume == 1.0 and Audio.fx_volume == 1.0 and Audio.music_enabled, "volumes par défaut")
	var dir := DirAccess.open(prefix)
	if dir != null:
		for file_name in dir.get_files():
			dir.remove(file_name)
		DirAccess.remove_absolute(App.absolute_path(prefix))
	for type in range(1, 4):
		for level in range(1, 21):
			var module := state.catalog.make_module(type, level)
			var layers := HangarAssets.module_layers(module, 1)
			var cabin_id := DataStore.find_texture_id("cabin%d_l%d" % [type, level])
			_check(not layers.is_empty() and layers[0].texture == HangarAssets.texture(cabin_id)
				and layers[0].texture != null, "cabine %d/%d" % [type, level])
	for level in [1, 20, 21, 38]:
		var gun := state.catalog.make_module(50, level, "store", Vector2i(-1, -1), 0,
			{"R": level, "G": 1, "B": 1})
		var layers := HangarAssets.module_layers(gun, 1)
		_check(gun != null and gun.level == level and layers.size() >= 3
							and layers[1].texture == HangarAssets.texture(DataStore.find_texture_id("gun50_l%d" % mini(20, level)))
			and layers.any(func(layer): return layer.get("weapon", false)), "canon fabriqué %d" % level)
	for type_id in state.catalog.type_order:
		var id := int(type_id)
		for level in range(1, state.catalog.max_level_for(id) + 1):
			var ingredients := {"R": level, "G": 1, "B": 1} if id == 50 else {}
			var probe := state.catalog.make_module(id, level, "store", Vector2i(-1, -1), 0, ingredients)
			_check(_valid_art(probe), "pièce %d niveau %d" % [id, level])
	var controller := GameController.new()
	var effect: WeakRef = weakref(controller.effects)
	controller.cleanup()
	_check(effect.get_ref() == null, "libération du nœud d'effets sans écran")
	print("REBORN_REPORT ", JSON.stringify({"checks": checks, "failures": failures, "ok": failures.is_empty()}))
	get_tree().quit(0 if failures.is_empty() else 1)

func _valid_art(module: ShipModule) -> bool:
	if module == null:
		return false
	var layers := HangarAssets.module_layers(module, 1)
	var trims := 0
	var weapons := 0
	var liquids := 0
	var buttons := 0
	for layer in layers:
		var texture := layer.get("texture") as Texture2D
		if texture == null or texture.get_width() < 1:
			return false
		if layer.get("kind") == "trim":
			trims += 1
		if layer.get("kind") == "fuel_fill":
			if layer.tubeTop >= layer.tubeBottom or layer.tubeBottom > texture.get_height():
				return false
			liquids += 1
		if layer.get("button", false):
			buttons += 1
		if layer.get("weapon", false):
			weapons += 1
			if not HangarAssets.uses_hd_turret_art(module) and module.type_id != 30:
				var geometry := HangarAssets.gun_metrics(module)
				var image := texture.get_image()
				var used := image.get_used_rect()
				var right := float(used.end.x) * 64.0 / float(image.get_width()) - 32.0
				if absf(right + layer.offset.x - float(geometry.shootPoint)) > 1.0:
					printerr("Bouche mesurée ", module.type_id, "/", module.level,
						" à ", right + layer.offset.x, " attendue ", geometry.shootPoint)
					return false
	return trims == 1 and (weapons > 0) == (module.type_id in GameShipModule.SHOOTER_TYPES) \
		and liquids == int(module.type_id == 5) and buttons == int(module.type_id in [55, 56, 57])
