# Kit graphique du lance-roquettes (module 30, niveaux 1 à 20)

Refonte complète du lance-roquettes et de son boîtier de lancement, livrée le
21 décembre 2026 dans `assets/sprites/`. Le kit remplace les dix roquettes et
les dix boîtiers précédents (réutilisés aux niveaux 11 à 20) par **20 roquettes
distinctes**, **20 boîtiers de lancement distincts** et une **flamme plasma**
commune, dans le langage visuel des tourelles 60/61/62 et des châssis carrés :

- contours bleu nuit épais, acier bleu et reflets clairs ;
- coque rouge sombre à ogive écarlate, reflets clairs et coiffe blindée ;
- paliers de couleur : **orange** (niveaux 1 à 7), **cyan/acier** (niveaux 8 à
  14), **or/cyan** (niveaux 15 à 20) ;
- silhouettes lisibles à 52 × 50 px (tuile module) et 30 px de long pour la
  roquette chargée.

Tous les PNG sont générés par `tools/build_rocket_launcher_kit.py`
(Python, PIL uniquement, supersampling ×2, dessin déterministe sans aléa ni
réseau). Relancer le script régénère les 41 images et les planches de contrôle.

## 1. Manifeste des fichiers

| Fichier | Taille | Rôle |
| --- | --- | --- |
| `assets/sprites/roquette_niveau1.png` … `roquette_niveau20.png` | 1024 × 1024 RGBA | 20 roquettes, pointées vers la droite, ogive à droite, tuyère à gauche |
| `assets/sprites/roquette_base.png` | 1024 × 1024 RGBA | boîtier de lancement du niveau 1 |
| `assets/sprites/roquette_base2.png` … `roquette_base20.png` | 1024 × 1024 RGBA | boîtiers de lancement des niveaux 2 à 20 |
| `assets/sprites/roquette_flamme.png` | 512 × 256 RGBA | flamme plasma commune, buse au bord droit, panache vers la gauche |
| `docs/renders/rockets/rocket-rockets.png` | planche | 20 roquettes avec palier et équipement |
| `docs/renders/rockets/rocket-housings.png` | planche | 20 boîtiers vides sur damier |
| `docs/renders/rockets/rocket-modules.png` | planche | 20 tuiles module 52 × 50 (×2) boîtier + roquette chargée |
| `docs/renders/rockets/rocket-flight.png` | planche | 6 niveaux en vol avec flamme ancrée sur la tuyère |
| `docs/renders/rockets/rocket-kit.json` | manifeste | tailles, boîtes de recadrage, hauteurs module, ancrages, SHA-256 |

Chaque PNG livré avec son `.import` (exception dans `.gitignore`) et importé
par `tools/godot/Godot_v4.7.2-stable_win64_console.exe --headless --path . --import`.

## 2. Roquettes : construction et progression

La roquette est vue de profil, nez à droite. Toutes partagent la même
structure : ogive rouge à coiffe blindée, coque rouge à panneaux et ceintures,
ailerons acier à liseré d'accent, tuyère(s) à cœur lumineux. La longueur
augmente avec le niveau (pointe de 900,5 px au niveau 1 à 976,5 px au niveau
20, avant contour), la demi-hauteur passe de 45 px à 81 px et l'envergure des
ailerons de 92 px à 153 px. Les 20 roquettes ont une **tuyère unique centrée**
dont le bord gauche recadré est à **3 px** : la table d'ancrage de flamme est
donc constante (20 × `3.0`), sans analyse d'image au premier tir.

| Niveau | Palier | Taille recadrée | Module chargé | Éléments distinctifs (roquette ; boîtier entre parenthèses) |
| ---: | :---: | --- | --- | --- |
| 1 | 1 | 882 × 198 | 30 × 7 | 1 tuyère, 1 ceinture orange, lentille ambre |
| 2 | 1 | 886 × 204 | 30 × 7 | + flamme au tir, évent de coque |
| 3 | 1 | 890 × 210 | 30 × 7 | 2 ceintures |
| 4 | 1 | 894 × 216 | 30 × 7 | + canards avant |
| 5 | 1 | 898 × 224 | 30 × 7 | + panneau de danger (roquette et boîtier), 3 fentes (roquette) |
| 6 | 1 | 902 × 230 | 30 × 8 | + plaque de blindage rivetée |
| 7 | 1 | 906 × 236 | 30 × 8 | panneau de danger, ergots de rail (boîtier) |
| 8 | 2 | 910 × 238 | 30 × 8 | 2 tuyères, 2 lames d'aileron, conduit cyan, ceintures cyan/acier/or |
| 9 | 2 | 914 × 244 | 30 × 8 | + panneau de danger, 4 fentes (roquette) |
| 10 | 2 | 918 × 250 | 30 × 8 | + noyau central cyan |
| 11 | 2 | 922 × 256 | 30 × 8 | + boosters latéraux à ogive rouge |
| 12 | 2 | 926 × 264 | 30 × 9 | 3 cellules/rail (boîtier) |
| 13 | 2 | 930 × 270 | 30 × 9 | + double canard avant |
| 14 | 2 | 934 × 276 | 30 × 9 | 5 fentes (roquette), 4 cellules/rail (boîtier) |
| 15 | 3 | 938 × 278 | 30 × 9 | 3 tuyères, coiffe or, colonne dorsale dorée, double conduit |
| 16 | 3 | 942 × 286 | 30 × 9 | + lames arrière derrière la tuyère |
| 17 | 3 | 946 × 294 | 30 × 9 | + lentille d'ogive en losange |
| 18 | 3 | 950 × 302 | 30 × 10 | 5 fentes (roquette), 2 cellules/rail (boîtier) |
| 19 | 3 | 954 × 312 | 30 × 10 | + panneau de danger doré, 3 cellules/rail (boîtier) |
| 20 | 3 | 958 × 320 | 30 × 10 | sommet du kit : 3 tuyères, 3 lames d'aileron, boosters, losange cyan, 3 cellules/rail (boîtier) |

Détail des paliers :

- **Palier 1 (1-7), orange** : coque rouge, ceintures orange/acier, lentille
  d'ogive ambre cerclée d'acier. Une seule tuyère, un aileron principal par
  côté. Le niveau 4 ajoute des canards, le 5 un panneau de danger, le 6 une
  plaque de blindage.
- **Palier 2 (8-14), cyan/acier** : la coque s'allonge, les ceintures
  deviennent cyan/acier avec une bague or, la coiffe reste acier clair et la
  lentille passe au cyan. Deux tuyères côte à côte, deux couches d'ailerons,
  conduit d'énergie cyan, fentes à lueur cyan. Le noyau central arrive au
  niveau 10, les boosters latéraux au 11, le double canard au 13. Le boîtier
  ajoute cellules et liserés cyan.
- **Palier 3 (15-20), or/cyan** : coiffe et colonne dorsale or, chevrons dorés
  sur l'ogive, troisième tuyère centrale, troisième lame d'aileron, double
  conduit, lames arrière au 16, lentille en losange au 17, panneau de danger
  doré aux niveaux impairs. C'est le palier le plus large (30 × 9 à 30 × 10 px
  chargé).

Budget de dessin : contour et panneaux 7 à 8 px (source), ceintures 30 à 48 px,
lentille d'ogive 15 à 31 px de rayon, noyau central 19 à 33 px. La flamme est
le seul calque séparé ; le PNG de la roquette ne contient jamais de feu.

## 3. Boîtiers de lancement : berceau blindé à rails

L'ancien boîtier en pince (rouge, rose puis vert à liseré) est remplacé par un
**berceau de lancement** vu de dessus, contenu logique 32 × 30 unités (×30 →
environ 960 × 900 px, recadré puis réduit à 32 × 30 px au chargement) :

- **Bloc arrière** (crosse) : bande de choc à liseré d'accent, plaques, rivets,
  patins latéraux dès le niveau 5, cellules d'énergie dès le palier 2 ;
- **Rail supérieur et rail inférieur** (symétriques) : poutre acier à bande
  d'accent, plaque blindée, fentes d'aération, panneau de danger, 1 à 4
  cellules d'énergie par rail (toutes dessinées, sans chevauchement du
  panneau de danger), mâchoire avant à bec d'accent et glyphe de palier
  (1 à 3 barres),
  ergot extérieur à partir du niveau 7 ; chaque rail porte un liseré lumineux
  sur son arête intérieure ;
- **Canal central** : lit sombre à rails de guidage, rigole et patins, visible
  quand la roquette est partie ; chargé, il laisse voir la roquette entre les
  deux rails (hauteur utile ~13,7 unités pour une roquette de 7 à 10 px) ;
- **Jauge de palier** : pips lumineux sur le rail inférieur, de 1 à 7 dans
  chaque palier (1-7 orange, 8-14 cyan, 15-20 or), en rappel sur le rail
  supérieur.

| Niveaux | Palier | Pips | Fentes / rail | Cellules sur rail | Danger | Autres |
| --- | :---: | ---: | ---: | ---: | :---: | --- |
| 1-4 | 1 | 1 → 4 | 2 → 3 | 0 | non | patins dès 5 |
| 5-7 | 1 | 5 → 7 | 4 → 5 | 0 | 5, 7 | patins dès 5, ergots dès 7 |
| 8-10 | 2 | 1 → 3 | 2 → 3 | 1 → 2 | 9 | liserés, cellules cyan |
| 11-14 | 2 | 4 → 7 | 3 → 5 | 2 → 4 | 11, 13 | ergots, cellules |
| 15-18 | 3 | 1 → 4 | 2 → 3 | 1 → 2 | 15, 17 | or, lames de palier |
| 19-20 | 3 | 5 → 6 | 4 | 3 | 19 | or, cellules cyan |

Chaque valeur par rail s'applique aux deux rails symétriques (fentes et
cellules doublées au total). Le manifeste `rocket-kit.json` reprend
`ventsPerRail`, `cellsPerRail` et `hazard` pour chaque boîtier.

Le boîtier reste un sur-module : `HangarAssets.module_layers()` conserve les
quatre couches du type 30 (châssis de base, boîtier `weapon`, roquette enfant
`rocket`, barre de PV) et le boîtier tourne avec la roquette chargée.

## 4. Flamme plasma

`roquette_flamme.png` (512 × 256) pointe vers la gauche : buse claire au bord
droit (x = 512), panache bleu nuit à halo, cœur cyan clair, diamants de choc
blancs et traînées périphériques. En vol, `GameView` la dessine derrière la
roquette avec :

- longueur = `ROCKET_FLAME_LENGTH_RATIO` (0,375) × largeur dessinée de la
  roquette (64 px de référence) ;
- chevauchement sur la tuyère = `ROCKET_FLAME_OVERLAP_RATIO` (0,0625) ;
- ancrage = `HangarAssets.rocket_tail_anchor(level)` (3 px source depuis le
  bord gauche recadré pour les 20 niveaux).

Le niveau 1 n'a pas de flamme ; les niveaux 2 à 20 en ont une. La flamme n'est
jamais cuite dans les PNG de roquette.

## 5. Intégration

- `scripts/hangar/hangar_assets.gd` : `ROCKET_LEVEL_MAX = 20`,
  `ROCKET_TAIL_ANCHORS` à 20 entrées, `rocket_level_art()` de 1 à 20,
  `rocket_base_art()` de 1 à 20, `rocket_art()` borné à 20 (le niveau 20 est
  réutilisé au-delà), `rocket_has_flame()` vrai pour 2 à 20.
- `rocket_module_size(level)` : largeur 30 px (`30/32` du boîtier), hauteur
  recadrée 7 à 10 px ; `rocket_module_draw_scale()` conserve la source HD.
- `scripts/game/game_view.gd` : flamme séparée dessinée derrière le projectile,
  ancrée sur la tuyère (commentaires alignés sur les 20 niveaux).
- `scripts/game/game_renderer.gd` : captures de contrôle `weapon-rocket`,
  `weapon-rocket-flight`, `weapon-rocket-level7-flight`,
  `weapon-rocket-level10`, `weapon-rocket-level10-flight`,
  `weapon-rocket-level15`, `weapon-rocket-level15-flight`,
  `weapon-rocket-level20`, `weapon-rocket-level20-flight`.
- `.gitignore` : les 41 `.import` du kit (20 roquettes, 20 boîtiers, flamme)
  sont versionnés.

## 6. Contrôles et limites

`scripts/game/game_tests.gd` vérifie les 20 roquettes et les 20 boîtiers :
hashes distincts, taille 32 × 30 des boîtiers, coins transparents, canal sombre
et rail acier, palettes par palier avec prédicats orange et or disjoints
(orange 1-7, cyan 8-14, or/cyan 15-20), ogive et coque rouges, sources
1024 × 1024 uniques sans coupe, ancrage de flamme confronté pour chaque
niveau à la première colonne opaque du PNG source (table 20 × 3,0), flamme
séparée bleue à cœur clair, bornage au niveau 20, et conservation des quatre
couches du module.

Planches de contrôle : `docs/renders/rockets/rocket-rockets.png`,
`rocket-housings.png`, `rocket-modules.png` et `rocket-flight.png` ;
`docs/renders/rockets/rocket-kit.json` donne les mesures et SHA-256.
L'atelier des modules (`--render-modules`) et les captures de jeu
(`--render-game`) montrent le kit avec les vrais châssis et la vraie flamme.

Limite : aucun test sur appareil ni émulateur Android n'a été exécuté pour
cette refonte. Le paquet Android a été réexporté le 21 décembre 2026 en code
1009 : `build/android/GalaxySiegeReborn-0.10.0-release.aab` embarque le kit
(41 PNG importés, 82 entrées `roquette_*`) et a passé les contrôles statiques
(`bundletool validate`, `jarsigner -verify`).
