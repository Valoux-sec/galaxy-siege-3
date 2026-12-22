# Étape 4 — Boucle de jeu et moteur de gameplay

> Journal historique. Les commandes ci-dessous utilisent `$GODOT` ; définissez-le
> avec `GODOT="${GODOT:-godot}"` ou le chemin complet du binaire console.

Statut : **terminée, testée, rendue et reproductible**. Le jeu charge les
niveaux de `Data/levels.json`, construit le vaisseau depuis la configuration de
l'étape 3, simule le déplacement, les armes, les projectiles, les collisions,
les dégâts, les ressources et les deux fins de partie.

Cette étape s'arrête avant les vagues d'ennemis, les tourelles de base et les
boss. L'architecture et les cibles génériques nécessaires à l'étape 5 sont en
place.

## 1. Résultat

| Livrable | État | Preuve |
| --- | --- | --- |
| Boucle de jeu à 60 Hz | fonctionnelle | `GameController.step`, 814 contrôles |
| Chargement des 128 niveaux | fonctionnel | `--verify-game`, génération déterministe |
| Configuration de vaisseau étape 3 | utilisée en jeu | `ShipController.setup` |
| Contrôle clavier / souris / tactile | fonctionnel | `GameScreen`, `ShipController` |
| Armes différenciées | fonctionnelles | six types, cadences et projectiles propres |
| Projectiles et collisions | fonctionnels | `ProjectileSystem`, `CollisionSystem` |
| Dégâts, PV et boucliers | fonctionnels | `HealthSystem`, tests dédiés |
| Environnement et ressources | fonctionnels | `LevelManager`, `EnvironmentController` |
| Interface de partie 820 × 480 | rendue | captures ci-dessous |
| Victoire et défaite | fonctionnelles | cœur alien / dernière cabine |
| Architecture étape 5 | prête | `CombatTarget`, registre de cibles |
| Tests automatisés | OK | 814 contrôles, 37 catégories |
| Captures et comparaison | OK | `docs/renders/game/` |
| Non-régression étapes 1–3 | OK | commandes de la section 12 |

![Lancement du niveau 1](renders/game/level1-start.png)

![Combat contre le cœur alien](renders/game/level1-combat.png)

![Victoire](renders/game/victory.png)

![Défaite](renders/game/defeat.png)

## 2. Sources AS3 analysées

| Fichier | Éléments repris |
| --- | --- |
| `apk-work/decompiled/scripts/scripts/gameObjects/scenes/GameplayScene.as` | `generate`, boucle `update`, caméra `layer/layerY`, bornes, `goHome`, `win`, `gameIsEnded`, `time` |
| `apk-work/decompiled/scripts/scripts/gameObjects/Ship.as` | physique, `SPEED`, frottement, carburant, bords d'écran, agrégats de modules |
| `apk-work/decompiled/scripts/scripts/gameObjects/Module.as` | `HP`, `damage`, `range`, `delay`, `bulletsCount`, `currentDelay`, `currentBullet`, mort et largage |
| `apk-work/decompiled/scripts/scripts/gameObjects/Gun.as` | rotation, cible, recul, origine du canon |
| `apk-work/decompiled/scripts/scripts/gameObjects/Bullet.as` | vitesse 5, poursuite, laser frame 1, alpha en fin de vie |
| `apk-work/decompiled/scripts/scripts/gameObjects/Rocket.as` | vitesse initiale 2,5, accélération vers 8, quatre redirections |
| `apk-work/decompiled/scripts/scripts/gameObjects/Unit.as` | `damageIt`, boucliers 20/40, ciblage, régénération |
| `apk-work/decompiled/scripts/scripts/gameObjects/Resource.as` et `Taker.as` | génération, grappin, ramassage, capacité |
| `apk-work/decompiled/scripts/scripts/gameObjects/AlienHeart.as` | PV 25, `bounds = 17`, activation à moins de 500 × 300 px |
| `apk-work/decompiled/scripts/scripts/gameObjects/MapGenerator.as` et `Galaxy.as` | dimensions, seed, seuil 13, biais de bord, corridor, autotiles |
| `apk-work/decompiled/scripts/scripts/gameObjects/Background.as` | ColorMatrix des textures 25/27, planètes 28–30, défilement |
| `apk-work/decompiled/scripts/scripts/engine/MTileGrid.as` et `MTile8x8.as` | `tileW = 50`, `wField = 7`, variantes 8 × 2 |
| `Data/objects.json` (`UIpanel`, `lair_h`, `rocket`, `bulletB`) | positions HUD, cœur, animation de roquette, impact |
| `Data/scenes.json` (`level1`) | `MTileGrid`, `UIpanel`, position du vaisseau |
| `Data/levels.json` | 128 entrées, seed, dimensions, récompense |
| `Data/ship_modules.json` / `ModuleCatalog` | statistiques originales des modules |

## 3. Initialisation et chargement d'un niveau

`GameScreen.setup` construit un `GameController` à partir d'un `ShipState` :

1. `LevelManager.load_data()` lit `Data/levels.json` et vérifie les 128 niveaux.
2. `LevelManager.load_level(x, y)` calcule :
   - `seed = x × 17 + y × 1 825 + 266 226` ;
   - `largeur = 18 + min(8, x / 10)` ;
   - `hauteur = 42` pour le niveau 0, sinon
     `min(128, (min(30, x) + rand % taille + 25) × 2)` ;
   - la récompense avec un RNG AS3 seedé, comme `Galaxy.generate`.
3. `TerrainGenerator` crée le terrain, le corridor central, la zone de départ,
   la clairière du cœur et les autotiles.
4. `ShipController.setup` transforme chaque `ShipModule` de l'étape 3 en
   `GameShipModule`, récupère ses statistiques et sa position de grille.
5. `WeaponSystem`, `ProjectileSystem`, `EnvironmentController` et
   `ObjectiveTarget` sont initialisés avec les données du niveau.
6. `GameState.begin()` passe de `READY` à `PLAYING`.

Aucun niveau n'est codé en dur. Les 128 niveaux sont testés, et les niveaux
0, 30 et 127 sont rendus avec trois configurations de vaisseau différentes.

### 3.1 Terrain

La carte est une grille de cellules de 50 px. Le seuil de bruit vaut 13 et le
biais de bord reprend `max(|x - W/2|, -y + 11)`. Le corridor est recreusé du bas
jusqu'à la ligne 4, avec 9 à 11 cellules de large. Les variantes d'autotile
utilisent le masque droite=1, haut=2, gauche=4, bas=8 ; la variante 15 est
retirée de la carte comme dans `Galaxy.refreshMapTileView`.

Limite assumée : `BitmapData.perlinNoise` de Flash n'est pas reproduit au bit
près. Le portage utilise un fBm déterministe avec les mêmes dimensions, le même
nombre d'octaves, le même seuil, le même corridor et les mêmes autotiles.

## 4. Boucle et caméra

`GameController.step()` est la seule boucle de simulation :

```text
time++
entrées clavier + pointeur
physique du vaisseau
mise à jour des armes
mise à jour des projectiles
résolution des impacts
régénération des boucliers
ramassage des ressources
activation de l'objectif
résolution victoire / défaite
caméra
```

L'écran appelle cette fonction à pas fixe de `1/60 s`, avec un maximum de six
rattrapages. La simulation est donc indépendante du framerate d'affichage.

La caméra reprend `GameplayScene.update` :

- cible horizontale `375`, verticale `300` ;
- erreur divisée par `90`, vitesse multipliée par `0,7` ;
- la caméra ne descend pas (équivalent de `ySpeed >= 0`) ;
- bornes `boundLeft`, `boundRight`, `boundUp`, `boundDown` ;
- la caméra est l'opposé du `layer` Flash, d'où l'inversion de signe dans
  `GameController._update_camera`.

## 5. Contrôle du vaisseau

`ShipController` applique les constantes de `Ship.as` :

| Élément | Valeur |
| --- | --- |
| Accélération | `SPEED = 0.015` par frame et par axe |
| Rotation | `rSpeed += (±0.06 - rotation) / 1000` |
| Frottement avec carburant | `0.99` |
| Frottement sans carburant | `0.995` |
| Frottement de rotation | `0.95` |
| Consommation en poussée | `0.005` / frame |
| Consommation au repos | `0.0015` / frame |
| Limite d'écran | force `1/380` |
| Collision terrain | sonde à 20 px, rebond `-0.1` |

Le vaisseau n'est **jamais téléporté** par la souris. Les trois entrées
produisent les mêmes poussées :

- clavier : flèches, WASD ou ZQSD ;
- souris : maintenir le bouton, direction par rapport au vaisseau, zone morte
  de 20 px ;
- tactile : même logique, ou joystick `UIpanel` de centre `(70, 412)` et de
  rayon pratique 46 px.

La position est bornée par les forces de bord et par les collisions de
modules, pas par un simple `clamp` inventé.

## 6. Armes

Chaque module conserve ses propres valeurs issues de `ShipModule.stats`. Il
n'existe pas de tir générique.

| Type | Nom | Dégâts | Portée | Cadence | Balles | Projectile |
| --- | --- | ---: | ---: | ---: | ---: | --- |
| 10 | RIFFLE | 1 | 135 | 90 | 2 | balle vitesse 5 |
| 15 | LASER | 1 | 210 | 90 | 1 | laser vitesse 10, étiré ×4 |
| 30 | ROCKET | 6 | 150 | 250 | 1 | roquette 2,5 → 8 |
| 35 | ALIENGUN | 2 | 180 | 90 | 2 | balle alien |
| 36 | PLASMA | 10 | 220 | 70 | 2 | balle plasma |
| 50 | CRAFTED | statistiques du module fabriqué | | | | balle |

Règles de tir :

- acquisition toutes les 16 frames, uniquement quand `time & 15 == 6` ;
- les roquettes choisissent la cible de plus gros `bounds` ;
- le laser privilégie une cible qui tire ;
- à partir du niveau 6, le Laser ne tire plus de balle : il charge 36 frames
  puis émet un faisceau continu pendant 18, 24, 30, 36 puis 42 frames, ancré
  à la bouche et orienté par la tourelle. Le faisceau inflige la moitié des
  dégâts du module (arrondie) tous les 6 frames, traverse les cibles touchées
  et ne peut pas être tiré sans cible alignée ; les niveaux 1 à 5 gardent le
  projectile laser ;
- les autres armes choisissent la cible la plus proche ;
- une salve de deux balles est espacée de 10 frames ;
- le délai de départ vaut `delay / 4` ;
- `CABIN_1` réduit le délai de 25 % par bonus, comme
  `currentDelay -= currentDelay / 4 × IMPROVE_FIRERATE` ;
- la tourelle tourne avant de tirer ; le recul est visuel et n'affecte pas la
  trajectoire.

## 7. Projectiles, collisions et effets

`ProjectileSystem` stocke les projectiles dans des tableaux de `RefCounted`,
sans nœud Godot par balle. Le plafond dur est de 512 projectiles ; les objets
finis, sortis du monde, ou âgés de plus de 900 frames sont retirés à chaque
frame.

- balle : vitesse 5, poursuite de la cible, rotation vers la cible ;
- laser : `frame = 1`, `scaleX × 4`, vitesse ×2 et avance initiale de 3 pas ;
- roquette : composantes `sin/cos` comme `Rocket.as`, accélération par pas de
  0,2 vers une vitesse de 8, quatre redirections vers la cible valide la plus
  proche ;
- perte de cible : alpha `-0.1` pour une balle, dérive et alpha `-0.01` pour
  une roquette ;
- collision : distance entre le projectile et `target.position` inférieure à
  `target.bounds` ;
- impact : `GameEffect` réutilise les textures d'explosion et d'impact
  originales (`Pic_expl_s`, `bullets`), sans créer de nœud par effet.

Les effets sont également stockés dans un tableau et supprimés à la fin de
leur animation.

## 8. Dégâts et survie

Il n'existe **pas de barre de vie globale inventée**. Chaque module possède ses
propres PV, comme dans `Module.as`.

- les cabines types 0–3 portent `control` ;
- les réservoirs types 5 portent `fuel` ;
- les boucliers 20/40 portent leurs PV et régénèrent de
  `min(5, HP / 20)` toutes les 60 frames, à la frame 30 ;
- le SHIELD (type 20) reprend les dix PNG fournis `shield1.png` à
  `shield10.png` (50 px visibles, sur le châssis habituel) ;
- le PROTOSHIELD (type 40) reprend les cinq PNG fournis `protoshield1.png` à
  `protoshield5.png` (niveaux 1 à 5, 50 px visibles) ; les niveaux 6 à 10
  gardent l'art généré ;
- les réservoirs (type 5) gardent leur PNG source 1024 et sont ajustés par
  la couche de dessin dans une boîte de 50 × 48 px visibles, comme les
  boucliers ; les masques du verre font 256 px au plus ;
- avec une cabine 2, un dégât de 1 a 25 % de chances d'être ignoré ;
- les dégâts supérieurs à 1 sont réduits de 25 % par point de
  `improve_shield` ;
- la destruction d'un réservoir réduit le carburant au prorata ;
- la destruction d'un grappin largue son contenu ;
- la dernière cabine détruite provoque la défaite.

Le tirage aléatoire de l'esquive utilise `GameState.rng`, seedé par le niveau,
contrairement à `Math.random` dans l'original. Cette différence rend les tests
et les captures reproductibles.

## 9. Environnement et ressources

`EnvironmentController` génère :

- 6 ressources au niveau 0, 16 avant le niveau 4, 90 ensuite ;
- 3 % de cristaux rares ;
- un conteneur garanti par planète neuve, plus 28 % de chance d'un second
  après le niveau 1 ;
- `min(4, niveau / 2)` réservoirs de carburant.

Le grappin balaie toutes les 15 frames dans sa portée, tracte la ressource à
`1,9 px/frame`, remplit sa capacité et ajoute le carburant (`+2`). Les cristaux
sont comptés dans le HUD et dans `GameState`.

Les positions sont déterministes avec un RNG seedé `seed + 77`. L'original
utilise `Math.random` pour quelques placements ; ce choix est nécessaire aux
tests et aux rendus reproductibles.

## 10. Interface

Le HUD reprend les coordonnées de l'objet `UIpanel` :

- cristaux : fond `(750, 18)`, texte à `(761, 17)` ;
- retour : bouton à `(780, 447)` ;
- carburant : l'original utilise `f_top` à `(801, 386)`, `f_bar` à
  `(801, 400)` et `f_cap` à `(804, 383)` ; le port remplace cette petite jauge
  par le grand cadre fourni `fuelreserve.png` (image 180 × 240, centre ; fichier retiré le 22 décembre 2026 car non référencé, voir `docs/UNREFERENCED_TOP_LEVEL_SPRITES.md`)
  `728/250`, cadre visible environ 124 × 216), dont la fenêtre se remplit selon
  le carburant global du vaisseau ; sous 18 %, le remplissage rouge pulsé
  remplace le texte `FUEL` de l'ancienne jauge ;
- joystick : texture 32 à `(70, 412)`, alpha 1.

Le pointeur d'objectif affiche la direction et la distance en cellules de
50 px, comme `TargetPointer`. La vie n'est pas une barre globale : elle est
dessinée sur chaque module. Le bouclier est un module, donc ses PV sont ses
points de bouclier.

L'écran est dessiné dans une zone 820 × 480 centrée et mise à l'échelle
uniformément. La fenêtre 1280 × 720 conserve donc les proportions et ajoute
des bandes noires si nécessaire, sans étirer le jeu.

### 10.1 Différence avec `win_panel`

Le panneau de fin de l'étape 4 est un panneau de résultats simplifié. Le
véritable `win_panel` (récompenses, économie, progression) appartient à
l'étape 6. Les textes `MISSION COMPLETE` / `LOSE`, le temps, les modules
survivants, les ressources et la récompense sont déjà exposés dans
`GameState.snapshot()`.

## 11. Victoire, défaite et états

`GameState` possède quatre phases observables :

```text
READY → PLAYING → WON
                ↘ LOST
```

- `READY` : niveau chargé, aucune simulation ;
- `PLAYING` : `step()` avance le temps ;
- `WON` : cœur alien à 0 PV, objectif détruit ;
- `LOST` : plus aucune cabine vivante.

Le cœur alien reprend uniquement `lair_h` : 25 PV, `bounds = 17`, activation
quand `|dx| < 500` et `|dy| < 300`. La base, les tourelles, les tirs de boss et
le verrouillage de caméra restent hors périmètre.

Une fois `WON` ou `LOST`, le temps est figé et le panneau de fin s'affiche. La
route `game` peut être quittée par le bouton retour, `Échap`, ou le bouton de
fin ; le hangar reçoit alors le `ShipState`.

## 12. Architecture et interfaces pour l'étape 5

```text
scripts/game/
  game_state.gd             phases, résultats, RNG
  game_controller.gd        orchestration, boucle, caméra, transitions
  level_manager.gd          lecture des 128 niveaux, cache, bornes
  terrain_generator.gd      terrain, corridor, autotiles, empreinte
  ship_controller.gd        physique, agrégats, limites, modules
  game_ship_module.gd       instance runtime d'un module
  game_gun.gd               tourelle et recul
  weapon_system.gd          cadence, acquisition, tirs distincts
  projectile_system.gd      pool et cycle de vie des projectiles
  game_projectile.gd        balle, laser, roquette
  collision_system.gd       test cercle / bounds, impacts
  health_system.gd          dégâts, boucliers, survie
  environment_controller.gd ressources et grappin
  resource_node.gd          ressource runtime
  objective_target.gd       cœur alien de l'étape 4
  combat_target.gd          cible générique pour l'étape 5
  game_view.gd              rendu du monde
  game_ui.gd                HUD et panneau de fin
  game_screen.gd            écran, entrées, pas fixe
  game_renderer.gd          captures reproductibles
  game_tests.gd             814 contrôles
scenes/game.tscn            route `game`
```

Interfaces stables prévues pour l'étape 5 :

- `CombatTarget.configure(id, position, bounds, hp, active, is_shooter, kind)` ;
- `WeaponSystem.register_target` / `clear_targets` ;
- `ProjectileSystem.spawn_test_bullet` et
  `spawn_weapon_projectile` pour les tirs scriptés ;
- `HealthSystem.damage_module` pour les dégâts d'un ennemi vers un module ;
- `GameState.phase_changed` et `GameState.snapshot` pour les transitions ;
- `EnvironmentController.drop_items` pour les récompenses.

Les vagues et les boss n'ont pas été simulés : seules les cibles génériques et
les points d'entrée nécessaires sont présents.

## 13. Tests et validation

Commandes exécutées :

```bash
GODOT="${GODOT:-godot}"

# Jeu : niveaux, armes, collisions, PV, ressources, transitions, fins
$GODOT --headless --path . -- --verify-game

# Configurations de vaisseau et noyau étape 3
$GODOT --headless --path . -- --verify-ship

# Hangar + bouton LAUNCH + route game
$GODOT --headless --path . -- --verify-hangar-ui

# Données et générateurs
$GODOT --headless --path . -- --verify-data
$GODOT --headless --path . -- --verify-generators

# Rendus
$GODOT --path . -- --render-game=docs/renders/game
$GODOT --path . -- --render-all=docs/renders/godot
$GODOT --path . -- --render-hangar=docs/renders/hangar

# Comparaisons
python tools/compare_game.py
python tools/compare_renders.py
python tools/compare_hangar.py
python tools/validate_generators.py
```

Résultats :

| Commande | Résultat |
| --- | --- |
| `--verify-game` | **814 contrôles, 0 échec** |
| `--verify-ship` | **160 contrôles, 0 échec** |
| `--verify-hangar-ui` | **311 contrôles, 0 échec**, dont lancement routé |
| `--verify-data` | 12 JSON, 0 erreur |
| `--verify-generators` | 72 textures, 0 échec |
| `--render-game` | 30 captures, 0 échec |
| `--render-all` | 11 scènes, 0 échec |
| `--render-hangar` | 4 captures, 0 échec |
| `compare_renders.py` | OK |
| `compare_hangar.py` | OK, 3 configurations |
| `compare_game.py` | planche et rapport produits |
| `validate_generators.py` | 72 entrées, 0 échec |

Les tests jeu couvrent :

1. chargement des 128 niveaux et de leurs dimensions ;
2. déterminisme du terrain ;
3. configurations par défaut, démo et catalogue ;
4. déplacement, rotation, frottement et carburant vide ;
5. contrôles souris, tactile et joystick ;
6. caméra et bornes ;
7. six armes avec dégâts, vitesses et projectiles distincts, et boîtier du
   lance-roquettes qui sert de tourelle ;
8. cadence, acquisition, salves et bonus `CABIN_1` ;
9. Laser chargé des niveaux 6 à 10 : charge de 36 frames, faisceau de 18,
   24, 30, 36 puis 42 frames, dégâts par tick (moitié arrondie du module),
   poursuite de la bouche et de l'angle, perçage de deux cibles alignées,
   portée respectée et disparition en fin de durée ;
10. plafond, suppression et hors-monde des projectiles ;
11. collisions et application des dégâts ;
12. boucliers, régénération et PV par module, et art fourni des SHIELD
    niveaux 1 à 10 et des PROTOSHIELD niveaux 1 à 5 ;
13. défaite par la dernière cabine ;
14. victoire par le cœur alien ;
15. transitions `READY`/`PLAYING`/`WON`/`LOST` ;
16. ressources, ramassage, capacité du grappin et carburant ;
17. textures et polices de partie, dont les réservoirs fournis en haute
    résolution ;
18. plusieurs niveaux et plusieurs configurations de vaisseau.

Le test de lancement du hangar clique réellement sur `LAUNCH` : il vérifie le
signal, la route `game`, l'instanciation de `GameScreen`, la configuration du
vaisseau et les cinq armes de la démo.

### 13.1 Captures

Les 30 captures de `--render-game` sont dans `docs/renders/game/` :

- `launch-default.png` — lancement réel du vaisseau par défaut en bas du
  niveau 1 ;
- `level1-start.png` — vaisseau de démonstration au centre ;
- `fuel-low.png` — jauge globale à 10 %, remplissage rouge pulsé ;
- `fuel-empty.png` — jauge globale vide, fond sombre ;
- `level1-flight.png` — poussée haut/droite, rotation et inertie ;
- `level1-combat.png` — quatre projectiles laser/plasma vers le cœur ; la
  roquette est chargée au repos ;
- `weapon-rifle.png`, `weapon-laser.png` — armes isolées ;
- `weapon-laser-charge.png` — Laser niveau 6 pendant la charge de son canon ;
- `weapon-laser-beam.png` — faisceau cyan continu après la charge, ancré à la
  bouche et traversant le cœur alien ;
- `shield-module.png` — SHIELD niveaux 1 et 10, art fourni droit sur un
  vaisseau tourné ;
- `protoshield-module.png` — PROTOSHIELD niveaux 1 et 5, art fourni droit sur
  un vaisseau tourné ;
- `weapon-rocket.png` — lance-roquettes monté avec son boîtier-berceau à rails,
  roquette chargée logée dans le canal du boîtier, plus courte que lui comme
  `Module_rock` sur `ModuleT_rocket` dans l'original ;
- `weapon-rocket-flight.png` — projectile complet en vol, module vide
  pendant la première moitié de la recharge ;
- `weapon-rocket-level7-flight.png` — roquette du palier 1 (canard avant) en
  vol, flamme ancrée sur la tuyère réelle ;
- `weapon-rocket-level10.png` — roquette et boîtier HD de niveau 10 (palier 2,
  cyan, noyau central, deux tuyères) chargés sur le module ;
- `weapon-rocket-level10-flight.png` — projectile HD de niveau 10 en vol avec
  sa flamme séparée ;
- `weapon-rocket-level15.png` — premier niveau du palier 3 (or), roquette et
  boîtier chargés sur le module ;
- `weapon-rocket-level15-flight.png` — projectile or de niveau 15 en vol avec
  sa flamme ;
- `weapon-rocket-level20.png` — roquette et boîtier les plus évolués du kit
  (trois tuyères, trois lames d'aileron, boosters), chargés sur le module ;
- `weapon-rocket-level20-flight.png` — projectile de niveau 20 en vol avec sa
  flamme ;
- `grabber-hold.png` — pince du niveau 1 pendant le retour, cristal tenu
  entre les mâchoires ;
- `victory.png`, `defeat.png` — panneaux de fin ;
- `victory-single.png` — victoire à une seule récompense : module centré
  au-dessus du bouton OK unique, nom dessous, sans carte cliquable ;
- `level30-catalog.png`, `level127.png` — autres dimensions et configurations.

Autres références dans le même dossier :

- `interactive-launch.png` — route `game` dans une fenêtre 1280 × 720
  (scène 820 × 480 centrée) ;
- `comparison.png` — planche référence statique + captures ;
- `render-report.json`, `verify-report.json`, `comparison-report.json`.

Détails agrandis pour inspection : `detail-combat.png`, `detail-rocket.png`,
`detail-hud-crystal.png`, `detail-hud-back.png`, `detail-grabber-hold.png`
(pince et cristal à ×6).

### 13.2 Comparaison avec l'original

La seule référence disponible est `docs/renders/reference/level1.png`, une
capture du **viewer statique de l'étape 1**. Elle ne contient pas de terrain
runtime, de vaisseau, de projectiles, d'ennemis, ni de panneau de fin. Un écart
pixel plein écran ne peut donc pas valider le gameplay.

`tools/compare_game.py` produit une planche côte à côte et un rapport qui
décrit les zones fixes du HUD. Il ne déclare pas une égalité avec une vidéo de
gameplay originale, car aucune n'est fournie. Les positions du HUD sont
contrôlées par les tests et par la lecture de `UIpanel` dans les données.

## 14. Différences assumées avec l'original

| Sujet | Différence | Vérification proposée |
| --- | --- | --- |
| Terrain | fBm déterministe au lieu de `BitmapData.perlinNoise` | comparer des captures de terrain de l'APK original |
| Ressources | RNG seedé au lieu de `Math.random` | comparer quelques seeds de niveaux |
| Ennemis / vagues / base | absents (étape 5) | ne pas les ajouter avant validation de l'étape 4 |
| Cœur alien | seul `lair_h` est simulé | captures de la base complète à l'étape 5 |
| Caméra / boss | pas de verrouillage `lockScreenCounter` | relever le comportement de `AlienHeart` en combat |
| Panneau de victoire | panneau simplifié, pas `win_panel` | étape 6, avec l'économie |
| Sons | non branchés | intégrer les sons extraits sans modifier la simulation |
| Android | aucun test sur appareil réel | tester le joystick et la mise à l'échelle sur cible |
| Effets | textures originales, timings approximatifs | comparer les animations `Pic_expl_s` et `bulletB` |
| Roquette | rotation de secours et redirections simplifiées | comparer les trajectoires sur une vidéo de référence |

### 14.1 Points à valider humainement

- aspect exact du vaisseau en jeu par rapport à l'APK ;
- cadence et trajectoires sur une vidéo originale ;
- comportement tactile sur Android réel ;
- panneau de victoire complet et économie (étape 6) ;
- activation du cœur et base alien complète (étape 5) ;
- sons et animations d'interface.

## 15. Limites de l'étape

- Aucun ennemi, aucune vague, aucun boss.
- Aucune progression globale ni économie complète.
- Aucun écran de victoire `win_panel` complet.
- Aucun test sur appareil Android réel.
- La référence disponible est statique : elle ne permet pas une comparaison
  vidéo du gameplay.
- Les mécaniques inconnues ne sont pas inventées ; elles sont signalées dans
  le tableau ci-dessus.

## 16. Commandes de lancement

```bash
# Partie avec la configuration sauvegardée, ou le vaisseau par défaut
"$GODOT" --path . -- --game

# Partie de démonstration (10 modules, 5 armes)
"$GODOT" --path . -- --game-demo

# Niveau précis (0 à 127)
"$GODOT" --path . -- --game-level=30
```

Depuis le hangar, le bouton `LAUNCH` valide le vaisseau, sauvegarde
`ShipState`, route vers `game` et démarre la partie.

## 17. Arrêt

L'étape 4 est terminée et validée. **L'étape 5 ne doit pas être commencée sans
validation explicite.**
