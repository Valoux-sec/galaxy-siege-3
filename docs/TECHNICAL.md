# Documentation technique — Galaxy Siege 3

Version `0.9.0-step9`, Godot 4.7.2.stable, 1er décembre 2026.

## 1. Architecture

Le projet est une reconstruction Godot 4 d'un jeu Adobe AIR/Flash. Il ne
charge pas le SWF à l'exécution : les données, sprites, sons et polices ont
été extraits puis réimportés.

```
project.godot
Data/                         données extraites (12 JSON)
assets/
  audio/                      62 MP3
  sprites/decompiled/         766 PNG
  fonts/                      police 172_Days
scenes/                       scènes Godot
scripts/
  autoload/                   App, DataStore, Audio, Router
  ship/                       vaisseau, modules, catalogue, sauvegarde
  hangar/                     écran et rendu du hangar
  progression/                profil, carte, boutique, tests
  game/                       combat, armes, ennemis, boss, HUD
  audio/                      catalogue et gestion audio
  generators/                 génération procédurale de vaisseaux/ennemis
  audit/                      outil d'audit des 128 niveaux
  settings/                   réglages
tools/                        extraction, rendus, comparaisons, exports
docs/                         documentation par étape et audit final
```

### Autoloads

| Autoload | Rôle |
| --- | --- |
| `App` | chemins, options CLI, chargement d'images/textures, version |
| `DataStore` | chargement et validation des 12 fichiers JSON |
| `Audio` | bus musique/SFX, catalogue, transitions |
| `Router` | route → `PackedScene`, transitions et historique |

### Écrans réellement routés

`hangar`, `map`, `shop`, `settings`, `game`, plus `viewer`, `render` et
`generators` pour les outils de développement. Les écrans `mainMenu`,
`winroom`, `trophyRoom`, `details`, `recordsRoom` et `craft` ne sont pas
routés ; leurs symboles statiques peuvent être vus dans le viewer.

## 2. Systèmes de jeu

- **Vaisseau** : `ShipController`, grille 9×5, modules orientables,
  carburant, cabines, collisions au sol et aux bords.
- **Modules/armes** : `ModuleCatalog`, `GameShipModule`, `GameGun`,
  `ProjectileSystem` ; six familles d'armes et 17 types de modules.
- **Combat** : `GameController` orchestre état, vaisseau, ennemis, boss,
  collisions, ressources et récompenses.
- **Ennemis/vagues** : `EnemySystem`, `WaveManager`, `AlienSettings` ; trois
  tailles, espion, vagues et plafond.
- **Boss** : `BossController`, cœur, parties, tourelles, œufs, faisceaux,
  rayons et bras.
- **Progression** : `ShipState`, `ProgressRules`, carte 128 niveaux,
  boutique, récompenses et trophées stockés.
- **Sauvegarde** : JSON `user://galaxy_siege_ship.json`, écriture atomique
  `.tmp`, secours `.bak`, validation `gs3.ship/1` et réparation persistante.
- **Audio** : 62 sons catalogués, 18 musiques/44 effets, bus Music/SFX.

## 3. Données et pipeline

Les JSON de `Data/` sont la source de vérité du jeu :

`manifest`, `class_registry`, `scenes`, `objects`, `textures`, `symbols`,
`sounds`, `fonts`, `texts`, `modules`, `enemies`, `levels`.

Leur chargement est contrôlé par `--verify-data` : **12 fichiers, 205
textures, 62 sons, 0 référence non résolue**. Les avertissements connus sont
402 entrées `HISTORY:*`, 3 textures sans sprite et 1 animation sans sprite.

`tools/sync_export_assets.py` copie les PNG et la police vers `assets/`, car
`apk-work/` est exclu des exports. `tools/convert_apk.py` et les outils de
génération produisent les assets procéduraux. Les données sources originales
ne sont pas supprimées.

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
"$GODOT" --headless --path . -- --audit-levels
```

Résultat de référence : **939 vérifications logiques, 0 échec**, plus
**128/128 niveaux** (`1 408` contrôles d'audit). Les rapports JSON sont
écrits dans `docs/renders/*/verify-report.json` et `docs/audit/levels.json`.

Les captures de référence se recalculent avec :

```bash
python tools/compare_renders.py
```

## 5. Exports

### Windows

```bash
"$GODOT" --headless --path . \
  --export-release "Windows Desktop" build/windows/GalaxySiege3.exe
```

PCK embarqué, x86_64, non signé. Le filtre d'export exclut `build/`,
`docs/`, `apk-work/`, `android/` et `tools/`.

### Android

Prérequis : JDK 21, Android SDK platform 36/build-tools 36.1.0, templates
Godot Android. Variables de signature à fournir par l'utilisateur (ne jamais
les committer) :

```bash
export JAVA_HOME="/c/Program Files/Java/jdk-21"
export ANDROID_HOME="$LOCALAPPDATA/Android/Sdk"
export ANDROID_SDK_ROOT="$ANDROID_HOME"
export GRADLE_OPTS="-Dorg.gradle.daemon=false"
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="/chemin/absolu/keystore"
export GODOT_ANDROID_KEYSTORE_RELEASE_USER="alias"
export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="mot-de-passe"

"$GODOT" --headless --path . \
  --export-release "Android APK" build/android/GalaxySiege3-0.9.0.apk
"$GODOT" --headless --path . \
  --export-release "Android AAB" build/android/GalaxySiege3-0.9.0.aab
```

Le `GRADLE_OPTS` sans daemon est nécessaire pour que Godot rende la main
après `[DONE] export`. La validation finale a utilisé le certificat de test
Android (`CN=Android Debug`), pas un keystore de production ; les hashes
exacts sont dans [`audit/RELEASE.md`](audit/RELEASE.md).

Contrôles :

```bash
export ANDROID_HOME="$LOCALAPPDATA/Android/Sdk"
"$ANDROID_HOME/build-tools/36.1.0/aapt.exe" dump badging \
  build/android/GalaxySiege3-0.9.0.apk
"$ANDROID_HOME/build-tools/36.1.0/apksigner.bat" verify --verbose --print-certs \
  build/android/GalaxySiege3-0.9.0.apk
java -jar "$LOCALAPPDATA/Temp/godot_export_setup/bundletool.jar" \
  validate --bundle=build/android/GalaxySiege3-0.9.0.aab
```

L'APK contient **804 `.ctex`** et `assets/Data/levels.json` avec le SHA-256
source :

```
2f6faaaac12ac033c82a07a7c8201e97b83fbbcd47b2a8c71e8fe366c6bdec52
```

## 6. Qualité et dettes techniques

- Aucune erreur de script dans les suites finales ni dans l'audit.
- Le cycle de références `GameShipModule` ↔ `GameGun` est coupé par
  `cleanup()`/`release()` à la sortie d'une partie et de l'audit.
- `GameScreen._exit_tree()` appelle ce nettoyage.
- La récupération `.bak` réécrit le principal de façon atomique.
- Les avertissements ObjectDB de `--verify-game` (161) viennent des
  contrôleurs de test, pas du chemin de production ; ils restent une dette de
  test documentée.
- Pas de dépendance runtime tierce : Godot, données et assets. Les outils
  Python nécessitent Pillow pour les comparaisons.
- Les outils de développement (`viewer`, `render`, `generators`, `audit`) sont
  exclus des exports ou conservés pour la reproductibilité.
- Aucun refactor de gameplay n'a été entrepris pendant l'audit.

## 7. Reproductibilité et limites

Les sources et les commandes permettent de reconstruire les binaires, mais
les signatures finales ne sont **pas reproductibles à l'identique** sans le
keystore de test utilisé. Les exports Android de cette validation sont des
artefacts de test, pas une release Play Store. Les résultats visuels et les
tests sont reproductibles sur la même version de Godot ; les tests Android
réels restent impossibles sans appareil.

Voir [`STEP9.md`](STEP9.md), [`audit/RELEASE.md`](audit/RELEASE.md) et
[`audit/LIMITATIONS.md`](audit/LIMITATIONS.md).
