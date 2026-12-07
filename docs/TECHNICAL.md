# Documentation technique — Galaxy Siege 3

Version `0.10.0-step10`, Godot 4.7.2.stable — documentation mise à jour le
6 décembre 2026.

## 1. Architecture

Le projet est une reconstruction Godot 4 d'un jeu Adobe AIR/Flash. Le SWF
n'est pas chargé à l'exécution : les données, sprites, sons et polices ont été
extraits puis réimportés.

```
project.godot
Data/                         données extraites (12 JSON)
assets/
  audio/                      62 MP3
  sprites/decompiled/         766 PNG
  fonts/                      police 172_Days
scenes/                       scènes Godot (jeu et menus)
scripts/
  autoload/                   App, DataStore, Audio, Router
  menu/                       mainMenu, trophées, winroom
  ship/                       vaisseau, modules, catalogue, sauvegarde
  hangar/                     écran et rendu du hangar
  progression/                profil, carte, boutique, tests
  game/                       combat, armes, ennemis, boss, HUD
  audio/                      catalogue et gestion audio
  generators/                 génération procédurale de vaisseau/ennemis
  audit/                      outil d'audit des 128 niveaux
  settings/                   réglages
  ui/                         cadrage partagé des écrans
tools/                        extraction, rendus, comparaisons, exports
docs/                         documentation et rapports de validation
```

### Autoloads

| Autoload | Rôle |
| --- | --- |
| `App` | chemins, options CLI, chargement d'images/textures, version |
| `DataStore` | chargement et validation des 12 fichiers JSON |
| `Audio` | bus musique/SFX, catalogue, transitions |
| `Router` | route → `PackedScene`, transitions, historique borné à 32 |

### Écrans routés

`main_menu`, `hangar`, `map`, `shop`, `settings`, `game`, `trophies`,
`winroom` et `craft`. `modules` est un laboratoire d'inspection ; `viewer`,
`render` et `generators` servent aux outils. Les routes `details` et `records`
existent (`scenes/details.tscn`, `scenes/records.tscn`). `records` est ouvert
depuis le menu principal et affiche les records locaux. `details` a un drapeau
`--details`, mais son overlay ne contient qu'un bouton retour : la fiche de
planète et la musique 41 restent à reconstruire.

Le démarrage normal ouvre `main_menu`. `--hangar`, `--main-menu`,
`--trophies`, `--winroom`, `--map`, `--shop`, `--settings`, `--game` et
`--craft` permettent de cibler un écran.

## 2. Systèmes de jeu

- **Vaisseau** : `ShipController`, grille 9×5, modules orientables, carburant,
  cabines, collisions au sol et aux bords. Le châssis affiché sous les modules
  qui en utilisent un suit le **niveau global du vaisseau** (`ShipState.ship_level`, via
  `HangarAssets.module_layers(module, ship_level)` → châssis `baseniveau2..10`),
  et non le niveau propre du module : améliorer le vaisseau change toutes les
  bases installées sans monter ni rétrograder les modules eux-mêmes, et sans
  modifier leurs PV, leur prix ou leurs statistiques. Les cabines 0–3 et les
  modules à bouton 55–57 gardent leur art fixe. Une sauvegarde écrite
  par une version antérieure conserve les niveaux qu'elle contient ; seules
  les montées suivantes sont sans effet sur les modules.
- **Modules/armes** : `ModuleCatalog`, `GameShipModule`, `GameGun`,
  `ProjectileSystem` ; six familles d'armes et 17 types de modules.
- **Combat** : `GameController` orchestre état, vaisseau, ennemis, boss,
  collisions, ressources et récompenses.
- **Ennemis/vagues** : `EnemySystem`, `WaveManager`, `AlienSettings` ; trois
  tailles, espion, vagues et plafond.
- **Boss** : `BossController`, cœur `ObjectiveTarget`, parties, tourelles,
  œufs, faisceaux, rayons et bras. `AlienHeart.onDie` correspond à `_defeat()`.
- **Progression** : `ShipState`, `ProgressRules`, carte 128 niveaux, boutique,
  récompenses et trophées.
- **Sauvegarde** : JSON `user://galaxy_siege_ship.json`, écriture atomique
  `.tmp`, secours `.bak`, validation `gs3.ship/1`, réparation persistante et
  lecture **transactionnelle**.
- **Audio** : 62 sons catalogués, 18 musiques/44 effets, bus Music/SFX.
- **Menus** : `MainMenuScreen`, `TrophyScreen`, `WinRoomScreen` rendent le
  décor original via `SceneView` et ajoutent une couche interactive/
  description. `SceneView.set_hidden_paths()` masque un nœud par chemin
  hiérarchique lorsque deux nœuds partagent le même nom.
- **Cadrage** : `StageLayout.apply()` remplit toute la largeur de la fenêtre
  sur les formats proches du stage (16:9, fenêtre Windows maximisée) avec un
  étirement horizontal d'au plus 8 %, sans rogner le haut ni le bas ; les
  formats plus étroits (16:10, 4:3) conservent les proportions avec la largeur
  pleine et des bandes en haut et en bas ; l'ultra-large revient aux
  proportions.

### Trophées

`ShipState.ACHIEVEMENT_TARGETS` reprend `Data/scenes.json` :

| Nom | Cible | Déclencheur reconstruit |
| --- | ---: | --- |
| `KILL3BOSS` | 3 | victoire de niveau, le cœur étant l'objectif de chaque niveau |
| `SAVE20` | 10 | dixième ressource `res_aust`/`res_enginer` sauvetage |
| `BUILD45` | 1 | port étendu à 45 |
| `UPGRADE20` | 1 | module de niveau 20 accordé |
| `WINNER` | 1 | ouverture de `winroom` |

Le profil persiste `achievements` (booléens) et `achievementCounts`
(compteurs). Une fois validé, un trophée est figé à sa cible.

## 3. Données et pipeline

Les JSON de `Data/` sont la source de vérité :

`manifest`, `class_registry`, `scenes`, `objects`, `textures`, `symbols`,
`sounds`, `fonts`, `texts`, `modules`, `enemies`, `levels`.

`--verify-data` contrôle **12 fichiers, 205 textures, 62 sons, 0 référence non
résolue**. Avertissements connus : 402 entrées `HISTORY:*`, 3 textures sans
sprite et 1 animation sans sprite.

`tools/sync_export_assets.py` copie les PNG et la police vers `assets/`, car
`apk-work/` est exclu des exports. `tools/convert_apk.py` et les générateurs
produisent les assets procéduraux. Les données sources ne sont pas supprimées.

## 4. Tests reproductibles

Depuis la racine, avec Git Bash :

```bash
# Godot 4.7.x dans le PATH, ou chemin complet vers le binaire console.
GODOT="${GODOT:-godot}"

"$GODOT" --headless --path . -- --verify-data
"$GODOT" --headless --path . -- --verify-ship
"$GODOT" --headless --path . -- --verify-hangar-ui
"$GODOT" --headless --path . -- --verify-game
"$GODOT" --headless --path . -- --verify-enemies
"$GODOT" --headless --path . -- --verify-audio
"$GODOT" --headless --path . -- --verify-generators
"$GODOT" --headless --path . -- --verify-progress
"$GODOT" --headless --path . -- --verify-screens
"$GODOT" --headless --path . -- --verify-modules
"$GODOT" --headless --path . -- --verify-map-nav
"$GODOT" --headless --path . -- --verify-crystal-return
"$GODOT" --headless --path . -- --verify-reward-recovery
"$GODOT" --headless --path . -- --audit-levels
```

`tools/verify_all.sh` enchaîne les suites puis l'audit des niveaux ; les
rendus et la comparaison restent des commandes séparées :

```bash
bash tools/verify_all.sh
"$GODOT" --headless --path . -- --audit-levels
"$GODOT" --path . -- --render-all=docs/renders/godot
python tools/compare_renders.py            # ou py tools/compare_renders.py
python tools/compare_renders.py --strict   # image entière, sans zone portrait
```

Résultat de référence (7 décembre 2026) : **2 948 vérifications logiques,
0 échec** — ship 194, hangar-ui 297, game 572, enemies 894, audio 105,
generators 72, progress 298, screens 62, modules 43, map-nav 98,
crystal-return 258, reward-recovery 55 —, plus **128/128 niveaux**
(**1 408** contrôles d'audit) et **11/11 scènes statiques sous les seuils**.
Les rapports des suites sont dans `docs/renders/**/*-report.json` ; l'audit
des niveaux est dans `docs/audit/levels.json`.

La comparaison statique **11/11 scènes sous les seuils** est une mesure
distincte, issue de `tools/compare_renders.py` ; son rapport
`docs/renders/compare/report.json` a été régénéré le 5 décembre 2026 après un
nouveau `--render-all`. Les zones de portrait de `hangar`, `mapScene`, `shop`
et `level1` sont exclues des seuils : le rendu Godot masque le bruit de
transition `noice` et replace le portrait net dans son cadre, alors que la
référence fige ce bruit. Les métriques complètes restent publiées dans `raw`
et `rawOk` ; `--strict` applique les seuils à l'image entière. Elle ne fait
pas partie des 2 948 contrôles. Les compteurs des étapes antérieures et de COMPARAISON §13 restent des archives ; les 2 948 ci-dessus sont la photo du 7 décembre 2026, après la réparation de la carte, des trophées et de la bombe.

Les cinq `Parse JSON failed` de `--verify-progress` sont des corruptions de
test attendues. Des fuites ObjectDB/RID persistent à la sortie : `--verify-game`
56 RID `CanvasItem`, 362 ObjectDB et 9 ressources, l'audit 128 RID et 130
ObjectDB, `--verify-screens` et `--verify-map-nav` 4 ObjectDB chacun. Ce sont
des fixtures non libérées, pas des erreurs de logique, mais elles restent une
dette de nettoyage.

## 5. Exports

### Windows

```bash
"$GODOT" --headless --path . \
  --export-release "Windows Desktop" build/windows/GalaxySiege3.exe
```

PCK embarqué, x86_64, non signé, `FileVersion`/`ProductVersion` 0.10.0.0.
Filtre d'export : `build/`, `docs/`, `apk-work/`, `android/` et `tools/`
exclus. Les scripts de test restent toutefois préchargés par `main.gd` et sont
donc compilés dans le binaire ; c'est une dette technique documentée, pas une
fonctionnalité accessible par l'interface.

### Android

Le preset « Android APK » est un vrai APK (`export_format=0`, chemin `.apk`) ;
le preset « Android AAB » reste l'AAB (`export_format=1`). Les deux gardent
`version/code=1000` et `edge_to_edge=false` : incrémenter le code à chaque
publication et revalider l'edge-to-edge sur Android 16 restent des étapes de
release. Prérequis installés localement : Temurin JDK 21, Android SDK platform
36/build-tools 36.1.0, platform-tools et modèle de build Android de Godot.
Les variables utilisateur sont persistées ; redémarrer Godot après leur
création pour que l'éditeur les voie. Ne jamais committer le keystore ni son
mot de passe :

```bash
export JAVA_HOME="$LOCALAPPDATA/Android/jdk-21"
export ANDROID_HOME="$LOCALAPPDATA/Android/Sdk"
export ANDROID_SDK_ROOT="$ANDROID_HOME"
export GRADLE_OPTS="-Dorg.gradle.daemon=false"
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$LOCALAPPDATA/Android/keystores/galaxy-siege-release.keystore"
export GODOT_ANDROID_KEYSTORE_RELEASE_USER="galaxysiege"
export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="$(cat "$LOCALAPPDATA/Android/keystores/galaxy-siege-release-password.txt")"

"$GODOT" --headless --path . \
  --export-release "Android APK" build/android/GalaxySiege3-0.10.0.apk
"$GODOT" --headless --path . \
  --export-debug "Android APK" build/android/GalaxySiege3-0.10.0-debug.apk
"$GODOT" --headless --path . \
  --export-release "Android AAB" build/android/GalaxySiege3-0.10.0.aab
```

L'AAB signé utilise le même keystore release. Si Gradle échoue sur
`android/build/res/*.webp.import`, créer `android/build/.gdignore` et supprimer
les fichiers `.import` générés dans `android/build` : Godot ne doit pas importer
le template Android. Ces fichiers sont locaux et ignorés par Git. Le script
`tools/export_android_aab.sh` applique ces préparatifs, lit le mot de passe
hors dépôt et lance l'export ; passer `GODOT=/chemin/vers/godot` si Godot n'est
pas dans le `PATH`.

`GRADLE_OPTS` sans daemon est nécessaire pour que Godot rende la main après
`[DONE] export`. La validation a utilisé une clé de **test locale** (DN
`CN=Galaxy Siege 3 Reconstruction`), pas une identité de production. Le
keystore et le mot de passe sont dans
`%LOCALAPPDATA%\Android\keystores` ; les sauvegarder pour pouvoir signer les
mises à jour. Le mot de passe est aussi dans les variables d'environnement
utilisateur, et non dans ce dépôt.

Contrôles :

```bash
export ANDROID_HOME="$LOCALAPPDATA/Android/Sdk"
"$ANDROID_HOME/build-tools/36.1.0/aapt.exe" dump badging \
  build/android/GalaxySiege3-0.10.0.apk
"$ANDROID_HOME/build-tools/36.1.0/apksigner.bat" verify --verbose --print-certs \
  build/android/GalaxySiege3-0.10.0.apk
```

Les deux APK contiennent **808 `.ctex`** et `assets/Data/levels.json` avec le
SHA-256 source ; l'AAB courant en contient 812 :

```
94307eb1c5295f55bd0113be1d79b248f9caeb3a24f96a278eb21bc38cb63470
```

Les empreintes des deux APK, de l'AAB et de la clé de test sont consignées dans
`build/android/BUILD-INFO.txt` et `build/android/SHA256SUMS.txt`.

## 6. Qualité et dettes techniques

- Aucune erreur de script dans les suites finales ni dans l'audit.
- Cycles `GameShipModule` ↔ `GameGun` coupés par `cleanup()`/`release()` ;
  `GameScreen._exit_tree()` et l'audit les appellent.
- `ShipState.from_dict()` est transactionnel ; ses validations couvrent
  modules, coordonnées, emplacement et identifiants dupliqués.
- La récupération `.bak` réécrit le principal de façon atomique.
- Les écrans de menu libèrent leurs overlays ; les ObjectDB restants sont des
  fixtures de test.
- Pas de dépendance runtime tierce : Godot, données et assets. Les outils
  Python nécessitent Pillow pour les comparaisons.
- Les outils de développement (`viewer`, `render`, `generators`, `audit`) sont
  exclus ou conservés pour la reproductibilité.
- Dette : les suites de test sont préchargées et compilées dans les exports de
  release. Un build séparé serait préférable avant diffusion large.
- Dette : aucune instrumentation FPS/mémoire, pas de test Android réel.

## 7. Reproductibilité et limites

Les sources et commandes permettent de reconstruire les binaires, mais les
signatures ne sont pas reproductibles à l'identique sans le keystore de test.
Les exports Android sont des artefacts de test, pas une release Play Store.
Les résultats visuels sont reproductibles sur la même version de Godot ; les
tests Android réels restent impossibles sans appareil.

Voir [`STEP10.md`](STEP10.md), [`audit/RELEASE.md`](audit/RELEASE.md),
[`audit/STEP10-REGRESSION.md`](audit/STEP10-REGRESSION.md) et
[`audit/LIMITATIONS.md`](audit/LIMITATIONS.md).
