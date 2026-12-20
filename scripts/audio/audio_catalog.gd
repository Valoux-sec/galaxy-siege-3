class_name AudioCatalog
extends RefCounted
## Correspondance audio reconstruite depuis Data/sounds.json et l'APK.
##
## Les identifiants sont ceux de `Sounder.snd(id)` et l'index de
## `Data/sounds.json`, pas les `charId` des ressources. Les chemins pointent
## vers la copie importable `assets/audio/` ; les fichiers de `apk-work/`
## restent la référence d'extraction mais ce dossier est ignoré par Godot.
##
## Cette classe ne lit aucun état de partie : elle centralise les tables pour
## que le gestionnaire audio, l'interface et les tests partagent la même
## correspondance.

const SOUND_COUNT := 65
const MUSIC_IDS := [4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 40, 41, 55, 57, 58, 60, 61, 62]
const FX_IDS := [1, 2, 3, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27,
	28, 29, 30, 31, 32, 33, 34, 35, 36, 37, 38, 39, 42, 43, 44, 45, 46, 47, 48,
	49, 50, 51, 52, 53, 54, 56, 59, 63, 64, 65]

const BOSS_LOOP_ID := 6
const BOSS_INTROS := [7, 55, 57]
const WIN_MUSIC_ID := 10
## Attributs `music_intro`, `music_loop` et `music_volume` de Data/scenes.json.
## La route `game` n'est pas une scène AS3 : elle est résolue séparément par
## `Audio.enter_level()`, jamais par un repli de `scene_music`.
const SCENE_MUSIC := {
	"hangar": {"intro": 0, "loop": 11, "volume": 1.0},
	"mapScene": {"intro": 0, "loop": 12, "volume": 1.0},
	"shop": {"intro": 0, "loop": 13, "volume": 1.0},
	"settings": {"intro": 0, "loop": 40, "volume": 1.0},
	"trophyRoom": {"intro": 0, "loop": 13, "volume": 1.0},
	"craft": {"intro": 0, "loop": 13, "volume": 1.0},
	"details": {"intro": 0, "loop": 41, "volume": 1.0},
	"mainMenu": {"intro": 5, "loop": 4, "volume": 1.0},
	"winroom": {"intro": 5, "loop": 4, "volume": 1.0},
	"level1": {"intro": 9, "loop": 8, "volume": 1.0},
}

## Utilisation documentée de chaque identifiant. Les identifiants absents de
## l'APK sont marqués `uncertain` ou `unused` ; aucun son n'est affecté par
## simple ressemblance de nom.
const USAGE := {
	1: {"label": "Notification de trophée", "status": "confirmed-unreachable",
		"evidence": "TrophyRoom.showAnimationSound=1 (scenes.json) ; TrophyRoom.as:193"},
	2: {"label": "Clic sur bouton", "status": "confirmed",
		"evidence": "MButton.clickSound=2 (scenes.json) ; MButton.as:322"},
	3: {"label": "Survol de bouton", "status": "confirmed",
		"evidence": "MButton.overSound=3 (scenes.json) ; MButton.as:265"},
	4: {"label": "Musique de menu (boucle)", "status": "confirmed",
		"evidence": "mainMenu/winroom music_loop=4 (scenes.json)"},
	5: {"label": "Musique de menu (intro)", "status": "confirmed",
		"evidence": "mainMenu/winroom music_intro=5 (scenes.json)"},
	6: {"label": "Musique de boss (boucle)", "status": "confirmed",
		"evidence": "AlienHeart.as:109-110 Music.playMusic(intro, 6)"},
	7: {"label": "Musique de boss 1 (intro, niveau % 3 = 0)", "status": "confirmed",
		"evidence": "AlienHeart.as:100-110"},
	8: {"label": "Musique de niveau (boucle)", "status": "confirmed",
		"evidence": "level1 music_loop=8 (scenes.json)"},
	9: {"label": "Musique de niveau (intro)", "status": "confirmed",
		"evidence": "level1 music_intro=9 (scenes.json)"},
	10: {"label": "Musique de victoire", "status": "confirmed",
		"evidence": "GameplayScene.playWinMusic ; GameplayScene.as:209-210"},
	11: {"label": "Musique du hangar", "status": "confirmed",
		"evidence": "hangar music_loop=11 (scenes.json)"},
	12: {"label": "Musique de la carte", "status": "confirmed",
		"evidence": "mapScene music_loop=12 (scenes.json)"},
	13: {"label": "Musique boutique/trophées/atelier", "status": "confirmed",
		"evidence": "shop/trophyRoom/craft music_loop=13 (scenes.json)"},
	14: {"label": "Cristal ramassé", "status": "confirmed",
		"evidence": "Module.as:792 Sounder.snd(14)"},
	15: {"label": "Action refusée / achat impossible", "status": "confirmed",
		"evidence": "ShopItem.as:354 ; MButton.clickSound=15 pour boutons bloqués"},
	16: {"label": "Tir laser/plasma", "status": "confirmed",
		"evidence": "Gun.as:256-257, types 35 et 36"},
	17: {"label": "Ressource récupérée", "status": "confirmed",
		"evidence": "Module.as:788 Sounder.snd(17)"},
	18: {"label": "Achat ou vente de module", "status": "confirmed",
		"evidence": "ShopItem.as:375 ; Acceptor.as:111"},
	19: {"label": "Module placé", "status": "confirmed",
		"evidence": "Hangar.as:869"},
	20: {"label": "Placement invalide / module refusé", "status": "confirmed",
		"evidence": "Hangar.as:864 ; AlieBaseTaker.as:207"},
	21: {"label": "Module pris", "status": "confirmed",
		"evidence": "Hangar.as:708"},
	22: {"label": "Tir standard 1", "status": "confirmed",
		"evidence": "Gun.as:262 (tirage 22 + random*3)"},
	23: {"label": "Tir standard 2", "status": "confirmed",
		"evidence": "Gun.as:262 (tirage 22 + random*3)"},
	24: {"label": "Tir standard 3", "status": "confirmed",
		"evidence": "Gun.as:262 (tirage 22 + random*3)"},
	25: {"label": "Alerte carburant / fin de partie", "status": "confirmed",
		"evidence": "Ship.as:520 ; Module.as:454"},
	26: {"label": "Explosion nucléaire", "status": "confirmed",
		"evidence": "NuclearExplode.as:43 ; module NUKE (55) simulé"},
	27: {"label": "Transition de la carte", "status": "confirmed",
		"evidence": "MapScene.as:196"},
	28: {"label": "Rayon de la base alien", "status": "confirmed",
		"evidence": "AlienBaseRay.as:97 ; CraftRoom.as:446"},
	29: {"label": "Impact au corps à corps 1", "status": "confirmed",
		"evidence": "AlienBeamer.as:59 (tirage 29 + random*3)"},
	30: {"label": "Impact au corps à corps 2", "status": "confirmed",
		"evidence": "AlienBeamer.as:59 (tirage 29 + random*3)"},
	31: {"label": "Impact au corps à corps 3", "status": "confirmed",
		"evidence": "AlienBeamer.as:59 (tirage 29 + random*3)"},
	32: {"label": "Tir laser 1", "status": "confirmed",
		"evidence": "Gun.as:252-253, type 15"},
	33: {"label": "Impact bouclier 1", "status": "confirmed",
		"evidence": "Module.as:486 (tirage 33 + random*2)"},
	34: {"label": "Impact bouclier 2", "status": "confirmed",
		"evidence": "Module.as:486 (tirage 33 + random*2)"},
	35: {"label": "Impact module 1 / accroche alien", "status": "confirmed",
		"evidence": "Module.as:490 ; AlienSpy.as:83 ; AlieBaseTaker.as:100"},
	36: {"label": "Impact module 2 / accroche alien", "status": "confirmed",
		"evidence": "Module.as:490 ; AlienSpy.as:83"},
	37: {"label": "Module détruit", "status": "confirmed",
		"evidence": "Module.as:442 Sounder.snd(37)"},
	38: {"label": "Vague de réparation du module HEAL", "status": "confirmed",
		"evidence": "objects.json eff_healWave.sound=38 ; module HEAL (56) simulé"},
	39: {"label": "Téléportation (aucun appel identifié)", "status": "uncertain",
		"evidence": "Aucun appel Sounder.snd(39) trouvé ; nom Snd_teleport"},
	40: {"label": "Musique des réglages", "status": "confirmed",
		"evidence": "settings music_loop=40 (scenes.json)"},
	41: {"label": "Musique de l'écran de détails", "status": "confirmed",
		"evidence": "details music_loop=41 (scenes.json)"},
	42: {"label": "Lancement de mission", "status": "confirmed",
		"evidence": "Hangar.as:1236"},
	43: {"label": "Explosion de roquette 1", "status": "confirmed",
		"evidence": "Rocket.as:53 (tirage 43 + random*2)"},
	44: {"label": "Explosion de roquette 2", "status": "confirmed",
		"evidence": "Rocket.as:53 (tirage 43 + random*2)"},
	45: {"label": "Lancement de roquette 1", "status": "confirmed",
		"evidence": "Gun.as:259 (tirage 45 + random*2)"},
	46: {"label": "Lancement de roquette 2", "status": "confirmed",
		"evidence": "Gun.as:259 (tirage 45 + random*2)"},
	47: {"label": "Mort petit alien", "status": "confirmed",
		"evidence": "Alien.as:301 (bounds < 20)"},
	48: {"label": "Mort alien moyen / espion / boss", "status": "confirmed",
		"evidence": "Alien.as:319 ; AlienSpy.as:151 ; AlienHeart.as:165"},
	49: {"label": "Mort gros alien", "status": "confirmed",
		"evidence": "Alien.as:314 (alien avec enfant b)"},
	50: {"label": "Explosion finale du cœur", "status": "confirmed",
		"evidence": "AlienHeart.as:148"},
	51: {"label": "Boss tué", "status": "confirmed",
		"evidence": "AlienHeart.as:208"},
	52: {"label": "Cri du boss 1", "status": "confirmed",
		"evidence": "AlienHeart.as:35 (tirage 52 + random*3)"},
	53: {"label": "Cri du boss 2", "status": "confirmed",
		"evidence": "AlienHeart.as:35 (tirage 52 + random*3)"},
	54: {"label": "Cri du boss 3", "status": "confirmed",
		"evidence": "AlienHeart.as:35 (tirage 52 + random*3)"},
	55: {"label": "Musique de boss 2 (intro, niveau % 3 = 1)", "status": "confirmed",
		"evidence": "AlienHeart.as:100-110"},
	56: {"label": "Appel du vaisseau support", "status": "confirmed",
		"evidence": "GameplayScene.as:568-572 ; module CALL (57) simulé"},
	57: {"label": "Musique de boss 3 (intro, niveau % 3 = 2)", "status": "confirmed",
		"evidence": "AlienHeart.as:100-110"},
	58: {"label": "Musique de niveau f3_2 (intro, niveau % 3 = 2)", "status": "confirmed",
		"evidence": "GameplayScene.as:654-670 ; GameScreen.setup via AudioCatalog.level_music"},
	59: {"label": "Espion verrouille une cible", "status": "confirmed",
		"evidence": "AlienSpy.as:137"},
	60: {"label": "Musique de niveau fn3 (boucle, niveau % 3 = 1)", "status": "confirmed",
		"evidence": "GameplayScene.as:654-670 ; GameScreen.setup via AudioCatalog.level_music"},
	61: {"label": "Musique de niveau fn3 (intro, niveau % 3 = 1)", "status": "confirmed",
		"evidence": "GameplayScene.as:654-670 ; GameScreen.setup via AudioCatalog.level_music"},
	62: {"label": "Musique alternative fn3 intro 2", "status": "unused",
		"evidence": "Aucun appel Music.playMusic(62, ...) ni attribut de scène"},
	63: {"label": "Tir railgun (type 60)", "status": "confirmed",
		"evidence": "Reconstruction : arme 60, son dédié joué par GameScreen._consume_audio"},
	64: {"label": "Tir canon à plomb (type 61)", "status": "confirmed",
		"evidence": "Reconstruction : arme 61, son dédié joué par GameScreen._consume_audio"},
	65: {"label": "Tir bobine Tesla (type 62)", "status": "confirmed",
		"evidence": "Reconstruction : arme 62, son dédié joué par GameScreen._consume_audio"},
}


static func sound_entry(index: int) -> Dictionary:
	if index < 1 or index > SOUND_COUNT:
		return {}
	var sounds: Dictionary = DataStore.data.get("sounds", {})
	for value in sounds.get("sounds", []):
		var entry := value as Dictionary
		if int(entry.get("index", -1)) == index:
			return entry
	return {}


static func audio_path(index: int) -> String:
	var entry := sound_entry(index)
	if entry.is_empty():
		return ""
	return "res://assets/audio/%s" % str(entry.get("file", ""))


static func is_music(index: int) -> bool:
	return MUSIC_IDS.has(index)


static func scene_music(scene_key: String) -> Dictionary:
	if scene_key == "game":
		# Pas de variante implicite : `enter_level` est le seul chemin qui
		# connaît le niveau. Un appel direct arrête la musique au lieu de
		# jouer silencieusement 9/8 pour un niveau 1 ou 2.
		return {}
	if not SCENE_MUSIC.has(scene_key):
		return {}
	return (SCENE_MUSIC[scene_key] as Dictionary).duplicate(true)


## GameplayScene.onShow : `getCurrentLevelNum() % 3` choisit la paire
## intro/boucle du niveau. `level_number` est 0-based, comme dans l'AS3.
static func level_music(level_number: int) -> Dictionary:
	match posmod(level_number, 3):
		1:
			return {"intro": 61, "loop": 60, "volume": 1.0}
		2:
			return {"intro": 58, "loop": 8, "volume": 1.0}
		_:
			# La scène `level1` est la source AS3 de la paire 9/8.
			return (SCENE_MUSIC["level1"] as Dictionary).duplicate(true)


static func boss_intro(level_number: int) -> int:
	return int(BOSS_INTROS[posmod(level_number, BOSS_INTROS.size())])


static func weapon_sound_ids(type_id: int) -> Array:
	match type_id:
		15:
			return [32]
		35, 36:
			return [16]
		30:
			return [45, 46]
		60:
			return [63]
		61:
			return [64]
		62:
			return [65]
		_:
			return [22, 23, 24]


static func weapon_volume(type_id: int, damage: int) -> float:
	match type_id:
		15, 35, 36:
			return minf(1.0, 0.5 + float(damage) / 3.0)
		30:
			return minf(0.7, 0.3 + float(damage) / 10.0)
		60, 61, 62:
			return minf(0.8, 0.35 + float(damage) / 12.0)
		_:
			return minf(0.7, 0.3 + float(damage) / 10.0)


static func enemy_death_sound(profile_id: String, bounds: float) -> int:
	if profile_id == "alien_big" or profile_id == "alien_tank" or bounds >= 64.0:
		return 49
	if bounds < 20.0 or profile_id == "alien_small":
		return 47
	return 48


static func volume_frame(volume: float) -> int:
	return clampi(int(round(clampf(volume, 0.0, 1.0) * 3.0)), 0, 3)


static func usage_for(index: int) -> Dictionary:
	return (USAGE.get(index, {}) as Dictionary).duplicate(true)


static func usage_status(index: int) -> String:
	return str(usage_for(index).get("status", "unknown"))
