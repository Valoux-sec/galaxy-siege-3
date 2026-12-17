# Étape 5 — Ennemis, vagues et base-boss

> Journal historique. Les commandes ci-dessous utilisent `$GODOT` ; définissez-le
> avec `GODOT="${GODOT:-godot}"` ou le chemin complet du binaire console.

Statut : **implémentée, intégrée, testée, rendue et reproductible**. Cette étape
reconstitue les aliens de vague, l'espion, les vagues, la base alien complète,
ses tourelles, œufs, faisceaux, rayons, bras ravisseur et le cœur. L'étape 6
(progression globale, économie, boutique) n'est pas commencée.

## 1. Résultat

| Livrable | État | Preuve |
| --- | --- | --- |
| Inventaire exhaustif | 14 profils, 9 classes/familles AS3 | `enemy_database.gd`, section 3 |
| Aliens petits, moyens, grands | fonctionnels | `EnemyAlien`, 3 tailles `AlienSettings` |
| Espion alien | fonctionnel | `EnemySpy`, 3 phases |
| Déplacements et IA | reproduits depuis `Alien.updateLogic` | tests de déplacement, ciblage, tir |
| Attaques aliens | tir, corps-à-corps, kamikaze | `EnemyAlien`, tests |
| Projectiles ennemis | réutilisent `ProjectileSystem` | `GameProjectile.is_enemy`, tests |
| Vagues locales et globale | fonctionnelles | `WaveManager`, `--verify-enemies` |
| Apparition / plafond | fonctionnels | 2–3 vagues, plafond local 130, apparitions en haut d'écran |
| Base-boss | cœur, parties, variantes | `BossController`, `EnemyLevelConfig` |
| Phases du boss | dormante, active, détruite ; `started=1` est un état de ciblage replié dans la dormance | `BossController` |
| Faisceaux / rayons / bras | fonctionnels | `BossController`, captures |
| Dégâts, mort, score, ressources | fonctionnels | `EnemySystem`, `GameState` |
| Intégration étape 4 | vaisseau, armes, modules, caméra | `GameController.step` |
| Tests automatisés | **247 contrôles, 12 catégories, 0 échec** | `ENEMY_REPORT` |
| Captures | 10 PNG 820 × 480 + planche | `docs/renders/enemies/` |
| Non-régression étape 4 | **214 contrôles, 0 échec** | `GAME_REPORT` |

![Tailles d'alien](renders/enemies/aliens-sizes.png)

![Base niveau 30](renders/enemies/boss-niveau30.png)

![Faisceaux](renders/enemies/beams.png)

![Destruction](renders/enemies/boss-destruction.png)

## 2. Sources AS3 analysées

| Fichier | Éléments repris |
| --- | --- |
| `gameObjects/scenes/GameplayScene.as` | ordre de `generate`, `spawnAlienAtSide`, `spawnAlien`, `spawnResource`, `lockScreenCounter`, `win`, `AlienBaseGenerator.generate` |
| `Unit.as` | `HP/currentHP`, `bounds`, `range`, `delay`, `currentDelay`, `attackPoint`, `findClosestTarget`, `targetIsClosestThat`, `damageIt`, `shoot`, `init`, ciblage et plafond |
| `Alien.as` | les trois tailles, `settingsSmall/Middle/Big`, phase, ordre, cible globale, oscillation, corps-à-corps, kamikaze, `scream`, `onDie`, ressources |
| `AlienSettings.as` | `wavePower`, `waveFrequ`, portée, dégâts, délai, vitesses, PV, bonus grand alien, multiplicateur kamikaze |
| `AlienSpy.as` | PV `5 + niveau/2`, détection `sqrt(80000)`, approche 8 px/frame, accroche 40 px, dégâts et destruction du module |
| `AlienHeart.as` | HP 25, bounds 17, activation 500 × 300, verrou caméra 56120, cadence `ratio² × 200 + 10`, destruction |
| `AlienBaseGenerator.as` | seed, nombre de parties, œufs/tourelles/blocs, symétrie, côtés, rangées, variante intérieure, côtés, faisceaux, rayons |
| `AlienEgg.as` | délai 169 + `rnd × 15`, plafond 120, apparition d'un petit alien |
| `AlienShootLair.as` | portée 1000, délai 140, origine `(cos/sin) × 18`, type de balle du niveau |
| `AlienBaseUnit.as` | variante `lair_b` qui ne tire pas |
| `StaticUnit.as` | parties statiques, `init`, animation de frame, mort |
| `AlienBaseItem.as` | animation frame 1/2 des parties après impact |
| `AlienBeamer.as` | dégâts `1 + niveau/3`, rayon 30, cooldown 4, déplacement minimal |
| `AlienBaseRay.as` | dégâts `1 + niveau/5`, 44 pas de 10 px, rayon 25, cycle `max(60, 240 − niveau × 5)` |
| `AlieBaseTaker.as` | approche, accroche, 130 frames de traction, destruction du module, retrait 70+ frames |
| `Wave.as` | seed `seed + 44`, 2–3 vagues, 28 %, positions, compositions, vague globale, une unité par frame |
| `Galaxy.as` | génération, présence des tailles, settings, type de balle, cibles globales, ressources, nombre d'espions |
| `Data/enemies.json` | tailles 1/8/64, bounds 15/24/35, puissance de vague, cap 130, coûts, fréquences |
| `Data/objects.json` | `alien_L/M/B`, `alien_spy`, `lair_h/e/s/b`, `lair_i_*`, `lair_i_el/er*`, `lair_c`, `lair_`, `beamM` |
| `Data/textures.json` | 33/36/38 (aliens), 40/42 (mains/cou), 83 (faisceau), 117/118 (cœur), 121/122/123 (parties), 124/125 (rayon), 126/127 (base), 183/184 (taker), 186/187/188 (espion) |

## 3. Inventaire exhaustif

Les identifiants sont ceux de `Data/objects.json` / de l'APK. Les dimensions et
les bornes sont celles des données extraites ; les comportements renvoient aux
classes AS3 ci-dessus.

### 3.1 Aliens mobiles — une seule classe `Alien`, trois tailles

| Identifiant | Objet | Classe AS3 | Taille | Bounds | Texture | PV de base | Apparence | Attaques | Apparition |
| --- | --- | --- | ---: | ---: | --- | ---: | --- | --- | --- |
| `alien_small` | `alien_L` | `gameObjects.Alien` | 1 | 15 | 33, 2 frames | 1 | petit alien rouge, corps rond | tir simple si `isShoot`, sinon contact ; kamikaze possible | vagues / œufs |
| `alien_middle` | `alien_M` | `gameObjects.Alien` | 8 | 24 | 36, 2 frames | 4 | alien rouge moyen | tir simple ou contact | vagues |
| `alien_big` | `alien_B` | `gameObjects.Alien` | 64 | 35 | 38 + 42 + 40 | 32 | grand alien avec deux bras et deux mains | tir/contact renforcé, dégâts +6 + niveau/4 | vagues |

Les trois tailles partagent `Alien.updateLogic` et les champs d'`AlienSettings` :
la taille seule ne crée pas de classe différente. Le grand alien est le seul à
avoir des enfants `AlienPart` (`42` cou, `40` main) dans `objects.json`.

### 3.2 Espion

| Identifiant | Objet | Classe AS3 | PV | Détection | Textures |
| --- | --- | --- | ---: | --- | --- |
| `alien_spy` | `alien_spy` | `gameObjects.AlienSpy` | `5 + niveau/2` | `sqrt(80000)` px, toutes les 16 frames (`time & 15 == 6`) | 186 vol, 187 accroché, 188 tête |

Phases : `0` vol stationnaire / détection ; `1` approche à 8 px/frame ;
`2` accroché au module, `delay += 200`, dégâts périodiques. L'espion se détache
et meurt si le module porteur est détruit. `bounds` n'est pas présent dans
l'objet extrait ; repli documenté à 15 px.

### 3.3 Base-boss

| Identifiant | Objet | Classe AS3 / rôle | Texture | PV | Comportement |
| --- | --- | --- | --- | ---: | --- |
| `lair_heart` | `lair_h` | `AlienHeart` | 117 + 118 | 25 | cœur, activation, caméra, impulsion, fin |
| `lair_egg` | `lair_e` | `AlienEgg` | 121, 2 frames | 13 + niveau × 13 | pond un petit alien si `Unit.enemies < 120`, délai 169 + `rnd × 15` |
| `lair_shoot` | `lair_s` | `AlienShootLair` | 122 | 13 + niveau × 13 | tourelle, portée 1000, délai 140, origin 18 px |
| `lair_base` | `lair_b` | `AlienBaseUnit` | 123 | 20 + niveau × 20 | bloc statique, `baseShoot()` faux |
| `lair_beamer` | `beamM` | `AlienBeamer` | 83 | hazard | dégâts de contact, rayon 30, cooldown 4 |
| `lair_ray` | `lair_i_er4` / `lair_i_el4` | `AlienBaseRay` | 124 + 125 | hazard | 44 pas de 10 px, rayon 25 |
| `lair_taker` | `lair_i_t` | `AlieBaseTaker` | 183 + 184 | hazard | approche, accroche, traction, destruction |
| `lair_hand` | `enemyHand_` | `AlienPart` | 40, 2 frames | décor | main du grand alien |
| `lair_side` | `lair_` | MSprite | 127 | décor | paroi latérale |
| `lair_pipes` | `lair_c` | MSprite | 126 | décor | conduits de base |

## 4. Formules et données reproduites

### 4.1 Présence des tailles et settings

`Galaxy.generate` :

- `bigPresent = true`, `midPresent = true`, `smallPresent = true` ;
- niveau ≥ 4 : `count = (g() & 7)² / 18`, puis boucle **réelle** `while (count > 0)`
  avec `count -= 1` ; `g() & 0x7F` désactive petit (< 42), moyen (< 84), sinon grand ;
- niveau ≥ 2 : grand absent ; niveau < 2 : grand et moyen absents.

`AlienSettings.init(size, niveau, hpMultiplier)` reproduit :

- `wavePower = 0.05 + rnd × 0.3` ;
- `waveFrequ = 0.02 + rnd × 0.2` ;
- `speed = 0.05`, `attackSpeed = 0.05`, `damage = 1` ;
- `HP = hpMultiplier × max(1, size / 2)` ;
- taille > 1 et `g() & 1` : portée 80, `isShoot = true` ; sinon portée 50 ;
- petit : `isCamicadze = (g() & 1) == 0` ;
- grand : portée +30, dégâts +6 + niveau/4 ;
- `modifierCount = niveau/5 + sqrt(size)` (Number, pas entier) ;
- cinq modificateurs : dégâts +1, portée +10 sous 250, vitesse +0.02,
  délai ×0.95, cadence +0.1 ;
- kamikaze : dégâts ×2 ; délai entier ; `attackSpeed += speed` ;
- division par `max(1, sqrt(size)/2)`, puis minima `speed ≥ 0.02`,
  `attackSpeed ≥ 0.04` ;
- `waveFrequ /= facteur de taille`.

`hpMultiplier = 1 + min(niveau/10, 3)`. Le type de balle est
`(g() & 0x0F) + 2`. Les vitesses de cible globale sont
`0.008 + rnd × 0.004` et `0.00203 + rnd × 0.002`, avec inversion possible de X.

### 4.2 Vagues

`Wave.init(seed)` :

- seed de la vague : `seed + 44` ;
- `count = 2 + rnd × 2` (2 ou 3 vagues locales) ;
- puissance initiale `galaxyPower = 26 + niveau × 20` ;
- part de puissance `28 %` par vague ;
- position `galaxySize × (n/(count+1) + 0.1 × rnd)` pour `n = count…1` ;
- les compositions utilisent les coûts 16 / 4 / 1 ;
- une vague globale reçoit le reste et se déclenche à `galaxySize / 10` ;
- `spawnOne` : `g() & 0xFF < 150` → petit, `< 230` → moyen, sinon grand ;
- une vague locale vide sa file tant que `Unit.enemies < 130` ;
- la vague globale **ignore le plafond 130** et libère **une unité par appel**,
  exactement comme `Wave.spawnGlobal` ;
- une vague locale démarre avec `seed = 0`, puis `Wave.spawn` fait
  `seed = Random.r` ; si le plafond interrompt la file, l'état est conservé
  pour la frame suivante. Chaque nouvelle vague locale repart de 0 ;
- la vague globale fait `Random.seed(seed)`, avance `pos`, puis conserve
  `seed = Random.r` ; elle n'est appelée que lorsque `pos <= progression` ;
- `spawnAlienAtSide` place en réalité les unités en haut de l'écran
  (`x = 50 + g() % 650`, `y = -30 + offset`), malgré son nom ; le portage
  reproduit cette position, pas des bords latéraux.

### 4.3 Base

`AlienBaseGenerator.generateBaseHere` :

- `Random.seed(Galaxy.SEED)` ;
- nombre de parties :
  `-1 + min(niveau/2, 5) + min(niveau/8, 5) + min(niveau/16, 5) + min(niveau/32, 5)` ;
- chaque tirage `g() & 0xFF` : `< 50` œuf, `< 170` tourelle, sinon bloc ;
- au niveau > 1 : insertion aléatoire d'une tourelle ;
- la liste est consommée par `pop()` (ordre inverse) ; les blocs sont ajoutés
  ensuite ; les appels `addSides()` sont intercalés à chaque nouvelle rangée et
  une dernière fois après les parties ;
- position d'une partie : `x = cellule × 60`, `y = rangée × 55`, avec symétrie
  sur `x` sauf `x = 0` ;
- PV d'une partie : `baseHP + niveau × baseHP` ;
- variante intérieure :
  `niveau % min(6, 3 + int(niveau/3))` → `lair_i_p2`, `lair_i_t`, `lair_i_p`,
  `lair_i_p3`, `lair_i_p4`, `lair_i_p5` ;
- côtés : `(niveau + currentLevelY × 2) % min(5, 2 + int(niveau/3))` ;
- faisceaux réellement présents dans `objects.json` :
  `lair_i_p2` = 2, `lair_i_p`/`p3`/`p4`/`p5` = 4 ; côté `5` ajoute 6 ;
- rayons : uniquement côté `4`, 2 `AlienBaseRay` ;
- taker : uniquement `lair_i_t`.

### 4.4 Cœur

- HP 25, bounds 17 ;
- caméra verrouillée après activation, cadrage cœur à `(375, 40)` ;
- activation à `|Δx| < 500` et `|Δy| < 300`, après le verrou d'écran de vague ;
- `beamFrequ = ratio² × 200 + 10` ; impulsion de 8 frames, échelle 0.76 ;
- mort : état gagné immédiatement (comme `GameplayScene.win`), explosions ;
- aucune phase « enragée » n'est ajoutée.

## 5. Comportements reproduits

### 5.1 Alien

- cible globale sinusoïdale autour du vaisseau, avec `orderX/orderY` ;
- `phase` aléatoire (rendue déterministe par l'index de spawn car l'AS3 utilise
  `Math.random()` non seedé), `order` par RNG AS3 ;
- oscillation `sin(phase) × wavePower` hors attaque ;
- ciblage `findClosestTarget` toutes les 2π, avec distance initiale `range` ;
- tir si `isShoot`, sinon passage en `attackState` et poussée
  `speed × 30` ; collision à `attackPoint + target.bounds` ;
- rebond de vitesse au contact, effet `beamM`, kamikaze qui se détruit ;
- accélération/freinage, friction `0.95`, clamp visuel à 520 px ;
- `scream` du grand alien (événement + poussée des petits aliens) ;
- mort : score, explosion, ressources avec vitesse aléatoire ;
- tir : délai initial `delay/4`, remise à `delay`, type de balle du niveau.

### 5.2 Espion

- vol et détection ; approche ; accroche ; dégâts périodiques ;
- `delay += 200` du module cible ;
- mort en trois explosions.

### 5.3 Base

- parties dormantes avant l'activation ;
- œufs : délai + 15 aléatoire, apparition d'un petit alien orienté ;
- tourelles : ciblage du module le plus proche dans 1000 px, tir vers l'avant ;
- blocs : inertes ;
- faisceaux : dégâts `1 + niveau/3`, collision sur le segment visible (290 px), premier module touché, recharge 36 frames (0,6 s) par faisceau et par cible ;
- rayons : 44 pas, rayon 25, dégâts tous les 16 pas ;
- bras : approche, accroche, traction, destruction du module, retrait ;
- cœur : impulsion, cadence dépendante des PV, destruction de toutes les parties.

## 6. Intégration au gameplay de l'étape 4

`GameController.step()` exécute désormais, dans une seule frame fixe :

```text
time++
entrées
physique du vaisseau
activation du cœur
ennemis / vagues / boss
armes du vaisseau
projectiles (joueur et ennemis)
impacts
nettoyage des ennemis morts et tirs de boss
boucliers
environnement / ressources
victoire ou défaite
caméra (verrou boss prioritaire)
```

Les projectiles ennemis utilisent `ProjectileSystem` et `GameProjectile`
(`is_enemy = true`, `owner_type = -1`, `kind = "enemy_bullet"`). Leur cible est
un `ShipModuleTarget`, adaptateur vers les modules de l'étape 4 ; les dégâts
passent par `GameController.damage_ship_module` et `HealthSystem`.

Les armes du joueur reçoivent les aliens, les espions et les parties de base
comme cibles `CombatTarget`. La mort retire la cible du registre. Les impacts
appliquent un recul aux aliens (`velocity += impulse / size`), comme
`Unit.damageIt`.

`GameState` expose `score` et `enemies_destroyed` ; les ressources sont
préparées par `EnvironmentController.spawn_enemy_drop`, sans les relier encore
à l'économie de l'étape 6.

## 7. Fichiers créés et modifiés

Créés :

- `scripts/game/enemy_database.gd`
- `scripts/game/enemy_base.gd`
- `scripts/game/enemy_alien.gd`
- `scripts/game/enemy_spy.gd`
- `scripts/game/boss_part.gd`
- `scripts/game/enemy_level_config.gd`
- `scripts/game/wave_manager.gd`
- `scripts/game/boss_controller.gd`
- `scripts/game/enemy_system.gd`
- `scripts/game/ship_module_target.gd`
- `scripts/game/enemy_tests.gd`
- `scripts/game/enemy_renderer.gd`
- `tools/compare_enemies.py`
- `docs/STEP5.md`

Modifiés :

- `scripts/game/game_controller.gd`
- `scripts/game/projectile_system.gd`
- `scripts/game/game_projectile.gd`
- `scripts/game/environment_controller.gd`
- `scripts/game/game_state.gd`
- `scripts/game/game_view.gd`
- `scripts/game/game_ui.gd`
- `scripts/game/objective_target.gd`
- `scripts/game/collision_system.gd`
- `scripts/autoload/app.gd`
- `scripts/main.gd`
- flags/tests et version `0.5.0-step5`.

## 8. Tests et résultats

Commande :

```bash
"$GODOT" --headless --path . -- --verify-enemies
```

Résultat :

- 12 catégories ;
- 247 contrôles ;
- 0 échec ;
- rapport : `docs/renders/enemies/verify-report.json`.

Catégories :

1. inventaire des ennemis ;
2. configuration Galaxy et AlienSettings ;
3. vagues et apparitions ;
4. déplacements et comportements Alien ;
5. espion alien ;
6. base-boss et phases ;
7. attaques de la base ;
8. projectiles ennemis ;
9. cycle de vie et performances ;
10. plusieurs niveaux et configurations ;
11. ressources graphiques ennemies ;
12. déterminisme et répétabilité.

Cas couverts : chargement des 14 profils, tailles/bounds/PV, formules de
settings, présence, types de balle, compositions, déclenchement et transitions
de vagues, plafond local 130, plafond 512 projectiles, ciblage, tir, contact,
kamikaze, espion, activation du boss, verrou de vague, caméra, cadence
cardiaque, œufs, tourelles, faisceaux, rayons, taker, destruction, score,
ressources, plusieurs niveaux (0, 1, 2, 4, 30, 64, 127), plusieurs vaisseaux.

Régressions :

- `--verify-game` : **214 contrôles, 18 catégories, 0 échec** ;
- `--verify-data` : 12 JSON, 0 erreur ;
- `--verify-generators` : 72 contrôles (gun, module, rocket, alien), 0 échec ;
- `--verify-ship` : 160 contrôles, 0 échec ;
- `--verify-hangar-ui` : 26 contrôles, 0 échec.

## 9. Captures comparatives

`docs/renders/enemies/` contient :

- `aliens-sizes.png` : les trois tailles et les mains du grand alien ;
- `wave-formation.png` : formation contrôlée ;
- `spy.png` : espion en approche ;
- `boss-niveau0.png`, `boss-niveau4.png`, `boss-niveau30.png`,
  `boss-niveau127.png` : évolution de la base ;
- `beams.png` : faisceaux du cœur ;
- `base-rays.png` : rayons latéraux ;
- `boss-destruction.png` : parties détruites et explosions ;
- `comparison.png` et `comparison-report.json` : planche et rapport ;
- `render-report.json` : instantané JSON de chaque capture ;
- `verify-report.json` : résultats des tests.

`tools/compare_enemies.py` assemble la planche. La seule référence visuelle
originale disponible est `docs/renders/reference/level1.png`, capture du viewer
statique : elle ne contient ni ennemi, ni vague, ni boss. **Aucune vidéo de
gameplay originale n'est fournie** ; une comparaison pixel avec le gameplay
réel n'est donc pas possible. Les tests vérifient les données, les formules,
les timings et les positions ; les captures vérifient le rendu des ressources
et des états.

## 10. Limites, incertitudes et méthode de vérification

| Sujet | Niveau de certitude | Limite / méthode |
| --- | --- | --- |
| Classes et formules Alien | exact | lues dans `Alien.as`, `AlienSettings.as`, `Unit.as` |
| Données de tailles/bounds/PV | exact | `Data/enemies.json`, objets |
| Vagues et compositions | exact | formules de `Wave.as` et `Galaxy.as` ; `seed` local, état global et `pos` reproduits |
| Comptage des parties de base | exact | formules de `AlienBaseGenerator.as` |
| Nombre de faisceaux/rayons | exact | comptage récursif de `Data/objects.json` |
| Trajectoires des faisceaux/rayons/bras | approximatif | les timelines d'objets AS3 ne sont pas rejouées image par image ; mêmes durées, dégâts, portées, cooldowns, rayon et comptage. Vérification : comparaison avec une capture vidéo originale, absente. |
| Rendu complet des machines intérieures | partiel | les parties, le cœur, les parois et conduits sont dessinés ; les couches décoratives 42/177/180 de `lair_i_*` ne sont pas toutes assemblées. Vérification : rendu côte à côte avec les PNG de l'APK. |
| `attackPoint` des aliens | fallback documenté | valeur runtime non extraite ; remplacée par `bounds`. Vérification : `AlienSettings` ne contient pas de valeur et `spawnAlien` ne l'assigne pas. |
| `bounds` de l'espion | fallback documenté | absent de `alien_spy` ; 15 px comme le petit alien. |
| Génération des espions | formule exacte, RNG approximatif | `min(2, (g() % niveau)/15)` et boucle fractionnaire ; l'état exact de `Random` après `generateName`/`MapGenerator` n'est pas reproduit. Vérification : nombre et phase testés, positions comparées à une capture originale absente. |
| Ressources lâchées | formule exacte, RNG visuel approximatif | quantité `size + rnd × resSpawnQuantity`, type `res_C` 97 %, sinon R/G/B ; `Math.random` non seedé remplacé par le RNG déterministe. |
| Mort du cœur | état gagné immédiat, effets immédiats | `AlienHeart.onDie` appelle `GameplayScene.win()` immédiatement ; les 112 frames de panels/explosions ne suspendent pas la victoire dans ce portage. |
| Sons | non reproduits | les identifiants `Sounder` sont documentés mais aucun audio n'est joué à cette étape. |
| Échelle de l'espion | approximative | `target.tint` et `Math.random` ne sont pas disponibles comme dans Flash ; l'échelle est dérivée des PV du module. |
| Ordre de mise à jour | approximatif | le portage met le boss et les aliens avant les armes/projectiles ; l'AS3 répartit ces appels entre `GameplayScene.update` et les objets. Les tests vérifient les résultats, pas l'ordre interne. |
| Plafond de population | exact pour les vagues locales ; la globale n'est pas plafonnée | l'AS3 compte `Unit.enemies` (unités initialisées) ; le portage compte aliens + espions + parties actives. La globale suit `spawnGlobal` et peut dépasser 130. |

## 11. Arrêt

Aucun système de progression globale, économie complète, boutique ou étape 6
n'est implémenté. L'étape 6 ne doit pas commencer sans validation explicite.

### Commande de reproduction

```bash
# tests
"$GODOT" --headless --path . -- --verify-enemies

# captures (une fenêtre Godot est nécessaire pour le rendu)
"$GODOT" --path . -- --render-enemies

# planche
python tools/compare_enemies.py
```

### Commit

Le hash du commit de l'étape 5 est reporté dans le rapport final de livraison.
