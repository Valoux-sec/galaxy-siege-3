# Documentation technique — Galaxy Siege 3

Version `0.10.0-step10`, Godot 4.7.2.stable — documentation mise à jour le
5 décembre 2026.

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
sont déclarées, mais leurs scènes `details.tscn` et `records.tscn` sont
absentes et elles n'ont pas de drapeau de démarrage dédié.

Le démarrage normal ouvre `main_menu`. `--hangar`, `--main-menu`,
`--trophies`, `--winroom`, `--map`, `--shop`, `--settings`, `--game` et
`--craft` permettent de cibler un écran.

## 2. Systèmes de jeu

- **Vaisseau** : `ShipController`, grille 9×5, modules orientables, carburant,
  cabines, collisions au sol et aux bords.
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
GODOT="tools/godot/Godot_v4.7.2-stable_win64_console.exe"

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

Résultat de référence (5 décembre 2026) : **2 447 vérifications logiques,
0 échec** — ship 191, hangar-ui 120, game 374, enemies 884, audio 85,
generators 72, progress 287, screens 27, modules 43, map-nav 66,
crystal-return 244, reward-recovery 54 —, plus
**128/128 niveaux** (**1 408** contrôles d'audit) et **11/11** scènes
statiques sous les seuils. Les rapports sont écrits dans
`docs/renders/*/verify-report.json` et `docs/audit/levels.json`.

Les deux `Parse JSON failed` de `--verify-progress` sont des corruptions de
test attendues. Les avertissements ObjectDB de `--verify-game` (161) et
`--verify-screens` (6) sont des fixtures non libérées ; l'audit des niveaux
n'en produit plus.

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

Prérequis : JDK 21, Android SDK platform 36/build-tools 36.1.0, modèles Godot
Android. Variables de signature à fournir par l'utilisateur (ne jamais les
committer) :

```bash
export JAVA_HOME="/c/Program Files/Java/jdk-21"
export ANDROID_HOME="$LOCALAPPDATA/Android/Sdk"
export ANDROID_SDK_ROOT="$ANDROID_HOME"
export GRADLE_OPTS="-Dorg.gradle.daemon=false"
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="/chemin/absolu/keystore"
export GODOT_ANDROID_KEYSTORE_RELEASE_USER="alias"
export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="mot-de-passe"

"$GODOT" --headless --path . \
  --export-release "Android APK" build/android/GalaxySiege3-0.10.0.apk
"$GODOT" --headless --path . \
  --export-release "Android AAB" build/android/GalaxySiege3-0.10.0.aab
```

`GRADLE_OPTS` sans daemon est nécessaire pour que Godot rende la main après
`[DONE] export`. La validation a utilisé une clé de **test** (DN
`CN=Galaxy Siege 3 Reconstruction`), pas une identité de production.

Contrôles :

```bash
export ANDROID_HOME="$LOCALAPPDATA/Android/Sdk"
"$ANDROID_HOME/build-tools/36.1.0/aapt.exe" dump badging \
  build/android/GalaxySiege3-0.10.0.apk
"$ANDROID_HOME/build-tools/36.1.0/apksigner.bat" verify --verbose --print-certs \
  build/android/GalaxySiege3-0.10.0.apk
java -jar "$LOCALAPPDATA/Temp/godot_export_setup/bundletool.jar" \
  validate --bundle=build/android/GalaxySiege3-0.10.0.aab
"/c/Program Files/Java/jdk-21/bin/jarsigner" -verify \
  build/android/GalaxySiege3-0.10.0.aab
```

L'APK contient **804 `.ctex`** et `assets/Data/levels.json` avec le SHA-256
source :

```
2f6faaaac12ac033c82a07a7c8201e97b83fbbcd47b2a8c71e8fe366c6bdec52
```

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
