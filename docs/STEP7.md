# Étape 7 — Audio, effets visuels et finitions

Cette étape ajoute le système audio centralisé, les effets visuels manquants,
les retours d'interface et les transitions de Galaxy Siege 3. Les étapes 1 à 6
restent utilisables et les ressources graphiques et audio proviennent de
l'APK extrait. La scène reste en 820 × 480, agrandie uniformément par
`GameScreen` comme dans le jeu original.

## 1. Sources analysées

| Sujet | Source APK | Éléments repris |
| --- | --- | --- |
| Catalogue | `Data/sounds.json` | 62 entrées, nom, `charId`, fichier, indicateur `music` |
| Lecture des effets | `engine/sound/Sounder.as` | volume par identifiant, arrêt du canal précédent, tirage de variantes |
| Musiques | `engine/sound/Music.as` | intro → boucle, volume de scène, arrêt/reprise, fondu |
| Réglages | `SoundVols.as`, `settings.as`, `MStage.as` | `MUSVOL`, `FXVOL`, `MUSENABLED`, `FXENABLED`, frames des boutons |
| Scènes | `Data/scenes.json` | `music_intro`, `music_loop`, `music_volume`, `MButton.clickSound` et `overSound` |
| Boss | `gameObjects/AlienHeart.as` | intros 7/55/57 selon `niveau % 3`, boucle 6, `bossSound()` |
| Victoire | `gameObjects/scenes/GameplayScene.as` | `Mus_win` (10), sans boucle |
| Armes | `gameObjects/Gun.as`, `Rocket.as` | sons de tir, roquettes, explosions |
| Modules | `gameObjects/Module.as` | impacts bouclier/module, destruction, pickups, alerte carburant |
| Ennemis | `Alien.as`, `AlienSpy.as`, `AlienBeamer.as` | morts, accroche, impacts, rayons |
| Effets | `Data/textures.json`, `Data/symbols.json` | images d'explosion, de tir et de bouclier, frames et vitesses |
| Interface | `MButton.as`, `Hangar.as`, `MapScene.as`, `ShopItem.as` | clics, survols, placement, achat/vente, transition de carte, lancement |

Les MP3 extraits ont été copiés dans `assets/audio/` parce que `apk-work/`
est exclu de l'import Godot. Le catalogue ne référence jamais directement
`apk-work/` : chaque entrée pointe vers sa copie importable.

## 2. Inventaire audio

- **62 fichiers MP3**, tous importés par Godot.
- **18 musiques** (`music: true`) : 4–13, 40, 41, 55, 57, 58, 60, 61, 62.
- **44 effets** : les 44 autres identifiants.
- **59 IDs joués** dans la reconstruction actuelle.
- **1 confirmé non joué** : 41 (`details` absent).
- Les 58/60/61 sont joués par `GameScreen` selon `niveau % 3` (variantes AS3).
- **1 incertain** : 39 (téléportation), sans appel identifié dans les scripts
  extraits.
- **1 inutilisé** : 62, sans appel `Music.playMusic` ni attribut de scène.

Le son 1 est joué à la sélection d'une carte et à l'obtention de `WINNER`,
mais sans l'animation de notification d'origine.

L'identifiant est l'index de `Data/sounds.json`, pas le `charId` du fichier.
Cette distinction est essentielle : `1138_Snd_achive.mp3` porte le `charId`
1138 mais l'identifiant de jeu 1.

### Tableau des 62 ressources

Statut « Confirmé (inatteignable) » : l'affectation est prouvée par l'APK,
mais la fonctionnalité n'existe pas encore dans la reconstruction. « Incertain »
signifie qu'aucun appel explicite n'a été trouvé ; aucun son n'a été affecté
par simple ressemblance de nom.

| # | Fichier | Nom source | Type | Usage retenu | Statut | Preuve |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | `1138_Snd_achive.mp3` | `Snd_achive` | Effet | Notification de trophée | Confirmé (inatteignable) | TrophyRoom.showAnimationSound=1 (scenes.json) ; TrophyRoom.as:193 |
| 2 | `1145_Snd_click.mp3` | `Snd_click` | Effet | Clic sur bouton | Confirmé | MButton.clickSound=2 (scenes.json) ; MButton.as:322 |
| 3 | `1166_Snd_over.mp3` | `Snd_over` | Effet | Survol de bouton | Confirmé | MButton.overSound=3 (scenes.json) ; MButton.as:265 |
| 4 | `1135_Mus_title.mp3` | `Mus_title` | Musique | Musique de menu (boucle) | Confirmé | mainMenu/winroom music_loop=4 (scenes.json) |
| 5 | `1136_Mus_title_i.mp3` | `Mus_title_i` | Musique | Musique de menu (intro) | Confirmé | mainMenu/winroom music_intro=5 (scenes.json) |
| 6 | `1120_Mus_boss.mp3` | `Mus_boss` | Musique | Musique de boss (boucle) | Confirmé | AlienHeart.as:109-110 Music.playMusic(intro, 6) |
| 7 | `1121_Mus_boss1_i.mp3` | `Mus_boss1_i` | Musique | Musique de boss 1 (intro, niveau % 3 = 0) | Confirmé | AlienHeart.as:100-110 |
| 8 | `1124_Mus_f3.mp3` | `Mus_f3` | Musique | Musique de niveau (boucle) | Confirmé | level1 music_loop=8 (scenes.json) |
| 9 | `1126_Mus_f3_i.mp3` | `Mus_f3_i` | Musique | Musique de niveau (intro) | Confirmé | level1 music_intro=9 (scenes.json) |
| 10 | `1137_Mus_win.mp3` | `Mus_win` | Musique | Musique de victoire | Confirmé | GameplayScene.playWinMusic ; GameplayScene.as:209-210 |
| 11 | `1130_Mus_hangar.mp3` | `Mus_hangar` | Musique | Musique du hangar | Confirmé | hangar music_loop=11 (scenes.json) |
| 12 | `1131_Mus_map.mp3` | `Mus_map` | Musique | Musique de la carte | Confirmé | mapScene music_loop=12 (scenes.json) |
| 13 | `1134_Mus_shop.mp3` | `Mus_shop` | Musique | Musique boutique/trophées/atelier | Confirmé | shop/trophyRoom/craft music_loop=13 (scenes.json) |
| 14 | `1148_Snd_crystal.mp3` | `Snd_crystal` | Effet | Cristal ramassé | Confirmé | Module.as:792 Sounder.snd(14) |
| 15 | `1146_Snd_clickNO.mp3` | `Snd_clickNO` | Effet | Action refusée / achat impossible | Confirmé | ShopItem.as:354 ; MButton.clickSound=15 pour boutons bloqués |
| 16 | `1155_Snd_laser.mp3` | `Snd_laser` | Effet | Tir laser/plasma | Confirmé | Gun.as:256-257, types 35 et 36 |
| 17 | `1167_Snd_pickup.mp3` | `Snd_pickup` | Effet | Ressource récupérée | Confirmé | Module.as:788 Sounder.snd(17) |
| 18 | `1147_Snd_coins.mp3` | `Snd_coins` | Effet | Achat ou vente de module | Confirmé | ShopItem.as:375 ; Acceptor.as:111 |
| 19 | `1162_Snd_modPlace.mp3` | `Snd_modPlace` | Effet | Module placé | Confirmé | Hangar.as:869 |
| 20 | `1164_Snd_modWrong.mp3` | `Snd_modWrong` | Effet | Placement invalide / module refusé | Confirmé | Hangar.as:864 ; AlieBaseTaker.as:207 |
| 21 | `1163_Snd_modUp.mp3` | `Snd_modUp` | Effet | Module pris | Confirmé | Hangar.as:708 |
| 22 | `1150_Snd_gun1.mp3` | `Snd_gun1` | Effet | Tir standard 1 | Confirmé | Gun.as:262 (tirage 22 + random*3) |
| 23 | `1151_Snd_gun2.mp3` | `Snd_gun2` | Effet | Tir standard 2 | Confirmé | Gun.as:262 (tirage 22 + random*3) |
| 24 | `1152_Snd_gun3.mp3` | `Snd_gun3` | Effet | Tir standard 3 | Confirmé | Gun.as:262 (tirage 22 + random*3) |
| 25 | `1119_And_alert.mp3` | `And_alert` | Effet | Alerte carburant / fin de partie | Confirmé | Ship.as:520 ; Module.as:454 |
| 26 | `1165_Snd_nuke.mp3` | `Snd_nuke` | Effet | Explosion nucléaire | Confirmé | NuclearExplode.as:43 ; module NUKE (55) simulé |
| 27 | `1149_Snd_flyto.mp3` | `Snd_flyto` | Effet | Transition de la carte | Confirmé | MapScene.as:196 |
| 28 | `1168_Snd_ray.mp3` | `Snd_ray` | Effet | Rayon de la base alien | Confirmé | AlienBaseRay.as:97 ; CraftRoom.as:446 |
| 29 | `1158_Snd_mele1.mp3` | `Snd_mele1` | Effet | Impact au corps à corps 1 | Confirmé | AlienBeamer.as:59 (tirage 29 + random*3) |
| 30 | `1159_Snd_mele2.mp3` | `Snd_mele2` | Effet | Impact au corps à corps 2 | Confirmé | AlienBeamer.as:59 (tirage 29 + random*3) |
| 31 | `1160_Snd_mele3.mp3` | `Snd_mele3` | Effet | Impact au corps à corps 3 | Confirmé | AlienBeamer.as:59 (tirage 29 + random*3) |
| 32 | `1156_Snd_laser1.mp3` | `Snd_laser1` | Effet | Tir laser 1 | Confirmé | Gun.as:252-253, type 15 |
| 33 | `1173_Snd_shield1.mp3` | `Snd_shield1` | Effet | Impact bouclier 1 | Confirmé | Module.as:486 (tirage 33 + random*2) |
| 34 | `1174_Snd_shield2.mp3` | `Snd_shield2` | Effet | Impact bouclier 2 | Confirmé | Module.as:486 (tirage 33 + random*2) |
| 35 | `1175_Snd_slug1.mp3` | `Snd_slug1` | Effet | Impact module 1 / accroche alien | Confirmé | Module.as:490 ; AlienSpy.as:83 ; AlieBaseTaker.as:100 |
| 36 | `1176_Snd_slug2.mp3` | `Snd_slug2` | Effet | Impact module 2 / accroche alien | Confirmé | Module.as:490 ; AlienSpy.as:83 |
| 37 | `1161_Snd_modExp.mp3` | `Snd_modExp` | Effet | Module détruit | Confirmé | Module.as:442 Sounder.snd(37) |
| 38 | `1153_Snd_heal.mp3` | `Snd_heal` | Effet | Soin (module HEAL) | Confirmé | module HEAL (56) simulé ; son 38 |
| 39 | `1180_Snd_teleport.mp3` | `Snd_teleport` | Effet | Téléportation (aucun appel identifié) | Incertain | Aucun appel Sounder.snd(39) trouvé ; nom Snd_teleport |
| 40 | `1133_Mus_settings.mp3` | `Mus_settings` | Musique | Musique des réglages | Confirmé | settings music_loop=40 (scenes.json) |
| 41 | `1132_Mus_preview.mp3` | `Mus_preview` | Musique | Musique de l'écran de détails | Confirmé | details music_loop=41 (scenes.json) |
| 42 | `1157_Snd_launch.mp3` | `Snd_launch` | Effet | Lancement de mission | Confirmé | Hangar.as:1236 |
| 43 | `1169_Snd_rock_2.mp3` | `Snd_rock_2` | Effet | Explosion de roquette 1 | Confirmé | Rocket.as:53 (tirage 43 + random*2) |
| 44 | `1170_Snd_rock_exp1.mp3` | `Snd_rock_exp1` | Effet | Explosion de roquette 2 | Confirmé | Rocket.as:53 (tirage 43 + random*2) |
| 45 | `1171_Snd_rock_l1.mp3` | `Snd_rock_l1` | Effet | Lancement de roquette 1 | Confirmé | Gun.as:259 (tirage 45 + random*2) |
| 46 | `1172_Snd_rock_l2.mp3` | `Snd_rock_l2` | Effet | Lancement de roquette 2 | Confirmé | Gun.as:259 (tirage 45 + random*2) |
| 47 | `1177_Snd_slugExp_1.mp3` | `Snd_slugExp_1` | Effet | Mort petit alien | Confirmé | Alien.as:301 (bounds < 20) |
| 48 | `1178_Snd_slugExp_2.mp3` | `Snd_slugExp_2` | Effet | Mort alien moyen / espion / boss | Confirmé | Alien.as:319 ; AlienSpy.as:151 ; AlienHeart.as:165 |
| 49 | `1179_Snd_slugExp_3.mp3` | `Snd_slugExp_3` | Effet | Mort gros alien | Confirmé | Alien.as:314 (alien avec enfant b) |
| 50 | `1139_Snd_bosDie.mp3` | `Snd_bosDie` | Effet | Explosion finale du cœur | Confirmé | AlienHeart.as:148 |
| 51 | `1143_Snd_bosskill.mp3` | `Snd_bosskill` | Effet | Boss tué | Confirmé | AlienHeart.as:208 |
| 52 | `1140_Snd_boss1.mp3` | `Snd_boss1` | Effet | Cri du boss 1 | Confirmé | AlienHeart.as:35 (tirage 52 + random*3) |
| 53 | `1141_Snd_boss2.mp3` | `Snd_boss2` | Effet | Cri du boss 2 | Confirmé | AlienHeart.as:35 (tirage 52 + random*3) |
| 54 | `1142_Snd_boss3.mp3` | `Snd_boss3` | Effet | Cri du boss 3 | Confirmé | AlienHeart.as:35 (tirage 52 + random*3) |
| 55 | `1122_Mus_boss2_i.mp3` | `Mus_boss2_i` | Musique | Musique de boss 2 (intro, niveau % 3 = 1) | Confirmé | AlienHeart.as:100-110 |
| 56 | `1144_Snd_call.mp3` | `Snd_call` | Effet | Appel du vaisseau support | Confirmé | GameplayScene.as:568-572 ; module CALL (57) simulé |
| 57 | `1123_Mus_boss3_i.mp3` | `Mus_boss3_i` | Musique | Musique de boss 3 (intro, niveau % 3 = 2) | Confirmé | AlienHeart.as:100-110 |
| 58 | `1125_Mus_f3_2_i.mp3` | `Mus_f3_2_i` | Musique | Intro de niveau f3_2 (niveau % 3 = 2) | Confirmé (câblé) | GameplayScene.as:654-670 ; joué par GameScreen |
| 59 | `1154_Snd_jumpFly.mp3` | `Snd_jumpFly` | Effet | Espion verrouille une cible | Confirmé | AlienSpy.as:137 |
| 60 | `1127_Mus_fn3.mp3` | `Mus_fn3` | Musique | Boucle de niveau fn3 (niveau % 3 = 1) | Confirmé (câblé) | GameplayScene.as:654-670 ; joué par GameScreen |
| 61 | `1128_Mus_fn3_i.mp3` | `Mus_fn3_i` | Musique | Intro de niveau fn3 (niveau % 3 = 1) | Confirmé (câblé) | GameplayScene.as:654-670 ; joué par GameScreen |
| 62 | `1129_Mus_fn3_i2.mp3` | `Mus_fn3_i2` | Musique | Musique alternative fn3 intro 2 | Inutilisé | Aucun appel Music.playMusic(62, ...) ni attribut de scène |
## 3. Architecture audio

### `scripts/audio/audio_catalog.gd`

Classe de données partagée par le gestionnaire, l'interface et les tests :

- `MUSIC_IDS`, `FX_IDS`, `SOUND_COUNT` ;
- `SCENE_MUSIC` : hangar 11, carte 12, boutique/trophées/atelier 13,
  réglages 40, détails 41, menu/winroom intro 5 → boucle 4, `level1` 9/8 ;
- `level_music` : niveau 9/8, 61/60 ou 58/8 selon `niveau % 3` ;
- `BOSS_INTROS = [7, 55, 57]`, `BOSS_LOOP_ID = 6`, `WIN_MUSIC_ID = 10` ;
- tables des armes, ennemis et du volume de chaque effet ;
- `USAGE` : libellé, statut et preuve pour chacun des 62 identifiants.

### `scripts/autoload/audio.gd`

Autoload `Audio`, chargé après `Router` :

- **effets** : au plus un `AudioStreamPlayer` par identifiant. Un nouvel appel
  du même son arrête le précédent, comme `Sounder.snd` ; deux sons différents
  peuvent jouer simultanément. Le nombre de lecteurs est donc borné à 62 ;
- **variantes** : `play_sfx_variant` choisit un identifiant parmi une plage
  (par exemple 22–24 pour les tirs standards, 33–34 pour les boucliers) ;
- **délais** : `schedule_sfx` permet le cri de boss différé sans bloquer la
  frame ;
- **musiques** : deux lecteurs pour le fondu croisé. Les MP3 importés sont
  rejoués en boucle via `AudioStreamMP3.loop` ; la fin de l'intro déclenche la
  boucle par le signal `finished` ;
- **transitions** : `enter_scene` applique le volume de scène et démarre
  l'intro ou la boucle ; hors partie, il coupe les effets de combat de l'écran
  précédent tout en laissant finir les clics et survols ; `enter_level`
  choisit explicitement la variante de niveau ; `play_music` force
  l'intro du boss depuis sa position initiale quand la base s'active ;
  `stop_music` fait un fondu de 0,35 s ;
- **volumes** : bus `Music` et `SFX` séparés, volume par effet et par musique
  de scène. Un effet déjà lancé n'est pas coupé quand on désactive les effets ;
  seuls les nouveaux appels sont bloqués ;
- **modalité** : `set_modal(true)` réduit la musique à 33 %, comme le ducking
  de l'écran d'information de la carte ;
- **focus** : la musique est mise en pause quand l'application perd le focus
  et reprend au retour ; une désactivation de musique conserve la position ;
- **sauvegarde** : `user://galaxy_siege_audio.json` avec les clés AS3
  `MUSVOL`, `FXVOL`, `MUSENABLED`, `FXENABLED`.

Le seul état de musique persistant est le fichier de réglages : aucune
musique ne survit au changement de scène. `GameScreen._exit_tree` arrête la
musique si l'écran est remplacé sans passer par le bouton retour.

### Correspondance des scènes

| Scène | Intro | Boucle | Volume |
| --- | ---: | ---: | ---: |
| Hangar | — | 11 | 1,00 |
| Carte | — | 12 | 1,00 |
| Boutique / trophées / atelier | — | 13 | 1,00 |
| Réglages | — | 40 | 1,00 |
| Détails | — | 41 | 1,00 |
| Menu / winroom | 5 | 4 | 1,00 |
| Niveau (`niveau % 3` = 0 / 1 / 2) | 9 / 61 / 58 | 8 / 60 / 8 | 1,00 |
| Boss | 7, 55 ou 57 | 6 | 1,00 |
| Victoire | — | 10 (non bouclée) | 1,00 |

## 4. Effets visuels et animations

Les effets utilisent les textures d'animation extraites, sans particules
modernes ajoutées :

| Effet | Animation | Déclencheur |
| --- | ---: | --- |
| Flash de tir / recul | 87 `gun_fire` | chaque tir, sauf le type 30 |
| Explosion de module | 85 `exp_module` | destruction d'un module |
| Feu persistant de module | 89 `exp_fire` | module détruit avec carburant ou contrôle |
| Impact bouclier | 111 `shield_hit` | dégâts absorbés par un bouclier |
| Petite explosion alien | 88 `expl_small` | mort d'un alien standard |
| Grande explosion alien | 91 `expl_big` | mort d'un alien lourd |
| Explosion de roquette | effets existants | impact de roquette |
| Destruction de module | 85 + 89 | `Module.onDie` |

Les durées et vitesses sont normalisées en secondes à partir des frames des
animations extraites. Aucun nœud de particules n'est créé par frame : les
effets sont des objets légers dessinés par `GameView` et retirés à la fin de
leur durée de vie.

Les autres finitions visuelles de cette étape :

- fondu de transition court dans `Router` (0,12 s à sortie douce, voile initial à 84 % au lieu du noir plein), commun aux menus et à la partie ;
- bouton de réglages dans le hangar, à la position du bouton `Settings`
  d'origine (zone 486, 415, 62 × 52) ;
- écran de réglages avec les textures et les frames de volume originales ;
- survols sonores et visuels des boutons de hangar, carte, boutique, réglages
  et panneaux de fin de partie ;
- pulsation des cartes de récompense, flash d'achat et message d'erreur ;
- panneau d'alerte carburant avec les textes `MECHANIC` et `MECHANIC_F` ;
- réutilisation des animations d'explosion, de bouclier et d'armes déjà
  présentes dans les étapes précédentes.

## 5. Réglages et retours utilisateur

`scenes/settings.tscn` et `scripts/settings/settings_screen.gd` reproduisent
l'écran `settings` :

- fond et planètes extraits ;
- bouton maison et bouton « continuer » vers le hangar ;
- bouton de réinitialisation avec confirmation ;
- bouton musique : frames 0–3, clic = cycle, volume = frame / 3 ;
- bouton effets : mêmes règles ;
- clic 15 sur les actions de l'écran, clic 2 sur les choix de confirmation ;
- musique 40 dès l'ouverture, arrêtée au retour.

La réinitialisation remet aussi les volumes et les interrupteurs audio à leurs
valeurs par défaut et sauvegarde le fichier de réglages.

## 6. Tests et validation (passe historique)

Les compteurs de cette section sont ceux de la passe step 7 ; l'état courant
(2 528 vérifications, audio 105) est dans `TECHNICAL.md`.

Commandes exécutées sous Windows, en headless, avec Godot 4.7.2 :

| Commande | Résultat |
| --- | --- |
| `--verify-data` | 12 fichiers JSON, 62 sons, 205 textures, 0 référence non résolue |
| `--verify-ship` | 160 vérifications, 0 échec |
| `--verify-hangar-ui` | 26 vérifications, 0 échec |
| `--verify-game` | 214 vérifications, 0 échec |
| `--verify-enemies` | 247 vérifications, 0 échec |
| `--verify-progress` | 132 vérifications, 0 échec |
| `--verify-generators` | 72 générations, 0 échec |
| `--verify-audio` | 84 vérifications, 0 échec |

La suite audio couvre :

1. **inventaire** : 62 fichiers présents et chargeables, 18 musiques, 44 effets,
   aucun doublon d'identifiant, chemins `assets/audio/` valides ;
2. **catalogue** : nombre d'identifiants et tables cohérentes ;
3. **musiques de scène** : hangar/carte/boutique/réglages, intros et boucles ;
4. **boss** : 7/55/57 selon le niveau, boucle 6, victoire 10 ;
5. **mapping gameplay** : armes, ennemis, modules, roquettes, pickups,
   destruction et impacts ;
6. **mapping interface** : clic, survol, refus, placement, achat/vente,
   réglages, carte, récompenses ;
7. **gestionnaire** : volumes indépendants, désactivations, canaux simultanés,
   arrêt, transition intro → boucle, fin de la musique de victoire non bouclée ;
8. **intégration** : destruction de module 37, animation 85, effets 87/88/89/
   91/111, alerte carburant 25 non répétée, activation de boss 52–54,
   remontée du son 51 à la défaite et événement de tir avec type et projectile.

Captures de contrôle :

- `docs/renders/audio/settings.png` : écran de réglages ;
- `docs/renders/audio/game-audio.png` : partie avec HUD et vaisseau ;
- `docs/renders/audio/verify-report.json` : rapport JSON de la suite audio.

La capture de jeu vérifie le rendu d'une frame ; elle ne prouve pas à elle
seule l'écoute de chaque son. Les tests headless vérifient les appels, les
identifiants et les transitions, pas le rendu audio réel sur haut-parleurs.

## 7. Différences et limites restantes

1. **Comparaison A/B avec l'APK** : aucun enregistrement audio de l'APK
   n'a été fourni pour une comparaison spectrale ou une écoute synchronisée
   image par image. Les affectations viennent des scripts et des données.
2. **Sons non restitués** : 1 (notification) et 41 (`details`) sont documentés
   mais incomplets ; 26/38/56 sont joués par les modules 55/56/57 ; 58/60/61
   sont joués selon `niveau % 3` ; 39 reste incertain ; 62 est inutilisé.
3. **Menu principal, winroom, trophées et atelier** sont des écrans de la
   reconstruction. Les musiques 4/5, 41, 58, 60 et 61 sont cataloguées et
   importées ; 58/60/61 sont jouées par `GameScreen`, 41 ne l'est pas et 62
   n'est référencée nulle part.
4. **Boss** : `bossSound()` est déclenché à l'activation ; le son 50 est
   planifié avec un léger décalage et le son 51 à la mort. Les timings exacts
   de la séquence `AlienHeart` n'ont pas pu être mesurés sur l'APK.
5. **Volumes** : le volume par identifiant est une valeur linéaire appliquée
   sur le bus et le lecteur. Les modulations internes de `Sounder.as` ne sont
   pas reproduites à l'échantillon près ; la priorité et l'anti-répétition
   par identifiant sont conservées.
6. **MP3** : la boucle utilise `AudioStreamMP3.loop`. Un encodeur MP3 peut
   ajouter un très court silence de padding contrairement au moteur Flash ;
   aucun gapless n'est garanti.
7. **Visuel** : les textures et frames sont originales, mais les durées sont
   normalisées et certains placements de panneaux (alerte carburant,
   récompenses) sont reconstruits approximativement. Aucun effet moderne n'a
   été ajouté.
8. **Android/Windows** : les entrées souris/tactile et les chemins `user://`
   sont compatibles, mais aucun export n'a été produit. Les tests sont
   headless sous Windows ; l'écoute réelle et les performances sur appareil
   Android restent à vérifier à l'étape 8.
9. **Nettoyage headless** : Godot signale à la sortie des ressources audio
   encore référencées par le chargeur après les tests. Les suites terminent
   avec le code 0 et aucune erreur d'exécution ; ce point devra être recontrôlé
   avec les exports.

## 8. Performances

- Aucun `AudioStreamPlayer` créé par frame : 62 canaux d'effets maximum et
  2 lecteurs de musique.
- Un seul lecteur par identifiant : pas d'empilement de tirs ou d'explosions
  identiques.
- Les rafales passent par des tirages de variantes bornés et le son 37 est
  limité par le canal unique.
- Les effets visuels sont des objets légers, dessinés dans la scène existante
  et libérés à la fin de leur durée ; aucune accumulation de nœuds de
  particules.
- Les tests de combat (214 vérifications de jeu et 247 d'ennemis) restent
  verts après l'ajout des événements audio et des effets.

## 9. Bilan

Fonctionnel :

- 62 MP3 importés et catalogués, 18 musiques et 44 effets ;
- musiques de hangar, carte, boutique, réglages, partie, boss et victoire ;
- effets de tir, roquettes, impacts, boucliers, destructions, pickups,
  récompenses et interface ;
- volumes musique/effets indépendants, sauvegarde, ducking et reprise au focus ;
- écran de réglages fonctionnel et bouton dans le hangar ;
- transitions, survols, flashs, pulsations et alerte carburant ;
- suite `--verify-audio` et non-régression des étapes 1–6.

Reste à valider avant l'étape 8 :

- écoute comparative complète avec des captures de l'APK ;
- fonctionnalités trophée/nucléaire/appel si elles sont ajoutées plus tard ;
- export Windows/Android et mesure sur appareil.
