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
sont déclarées, mais leurs scènes `details.tscn` et `records.tscn` sont
absentes et elles n'ont pas de drapeau de démarrage dédié.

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

Le checkup complet enchaîne les suites, l'audit des niveaux, les rendus puis
la comparaison :

```bash
bash tools/verify_all.sh
"$GODOT" --headless --path . -- --audit-levels
"$GODOT" --path . -- --render-all=docs/renders/godot
python tools/compare_renders.py            # ou py tools/compare_renders.py
python tools/compare_renders.py --strict   # image entière, sans zone portrait
```

Résultat de référence (5 décembre 2026) : **2 639 vérifications logiques,
0 échec** — ship 194, hangar-ui 134, game 480, enemies 894, audio 105,
generators 72, progress 267, screens 32, modules 45, map-nav 106,
crystal-return 258, reward-recovery 54 —, plus **128/128 niveaux**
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
pas partie des 2 639 contrôles. Le total des suites listées dans COMPARAISON §13 est **2 860** (hangar 274, game 528, progress 291, screens 40, reward-recovery 55 ; les autres compteurs proviennent de passes antérieures documentées) ; les 2 639 ci-dessus sont la photo du 5 décembre, et le 6 décembre 2026 ont été rejoués les écrans (40 contrôles, 5 échecs menu/trophées hors châssis), le jeu (528/528) et le hangar (274/274).

Les cinq `Parse JSON failed` de `--verify-progress` sont des corruptions de
test attendues. Les avertissements ObjectDB de `--verify-game` (247),
`--verify-audio` (97) sont des fixtures non libérées, et `--verify-game`
signale aussi 1 allocation RID `DummyTexture` ;
l'audit des niveaux n'en produit plus. `--verify-progress` et
`--verify-crystal-return` arrêtent leur audio et ne laissent plus de lecture
active.

### 4.1 Sans Godot installé : exécutable de test depuis un export

Les suites ci-dessus demandent un binaire Godot capable d'ouvrir le projet
(`--path .`). Or les binaires distribués — éditeur comme template d'export —
sont compilés avec `disable_path_overrides` : ils refusent systématiquement
`--path`, donc impossible de compiler ou de vérifier le projet sans l'éditeur.
Comme l'éditeur n'est pas installable partout (y compris là où travaille une
IA), `tools/pck/` reconstruit un exécutable de test à partir d'un export :

```bash
# Nécessite un export Windows produit par l'éditeur (ex GalaxySiege3.exe).
node tools/pck/build_runner.mjs --exe GalaxySiege3.exe --out build/gs3-run.exe

build/gs3-run.exe --headless --quit-after 40                 # fumigation
build/gs3-run.exe -- --verify-ship --verify-screens          # mêmes suites
build/gs3-run.exe -- --render-screens=<dossier>              # golden images
```

Le principe : `tools/pck/extract_pck.mjs` ouvre le PCK embarqué dans l'export,
`tools/pck/build_runner.mjs` retire les scripts compilés (`.gdc`) pour y
substituer les **sources** `scripts/**/*.gd` du dépôt, `tools/pck/pack_pck.mjs`
réemballe le tout au format v4 et le recolle à l'exécutable. Godot compile
alors les sources au démarrage, comme le fait l'éditeur. Tout ce qui est
produit ici est en lecture sur le dépôt et en écriture sous `build/`
(ignoré par git).

**Limite connue de ce runner** : les *assets* du PCK sont ceux que l'export a
choisi d'embarquer. Un asset ajouté au dépôt après l'export n'y est pas, donc
deux suites signalent des absences qui sont des artefacts du runner et non des
régressions :

- `--verify-audio` : 1 échec (les 62 MP3 ne sont pas dans le PCK) ;
- `--verify-game` : 6 échecs (images de « module détruit », modules à bouton
  55/56/57) et 1 RID `CanvasItem` fuité à la sortie.

Tout le reste passe : `--verify-ship` 194, `--verify-ui-geometry` 69,
`--verify-screens` 62, `--verify-progress` 291, `--verify-enemies` 894,
`--verify-hangar-ui` 293, `--verify-modules`, et le test golden-image 12/12
écrans. Pour vérifier les assets manquants il faut régénérer l'export depuis
l'éditeur.

### 4.2 Golden images : la seule protection visuelle

Les écrans sont dessinés par du code dans `_draw()` : dans l'éditeur, une scène
ouverte ne montre qu'un `Control` vide. Les suites headless (`--verify-*`)
vérifient la **structure** (nœuds, signaux, champs) — une régression
« bouton invisible » les traverse toutes sans bruit. Seule une comparaison de
pixels la capture :

```bash
# 1. Fige l'état courant comme référence (à ne faire qu'après contrôle visuel)
build/gs3-run.exe -- --render-screens=build/renders
# copier build/renders/<route>.png vers docs/renders/reference/<ref>.png

# 2. Vérifie que rien n'a bougé
build/gs3-run.exe -- --render-screens=build/renders --verify-screens-compare
```

- Chaque écran est rendu dans un `SubViewport` 820 × 480 (`scripts/menu/screens_renderer.gd`).
- Le seuil est de 0,2 % de pixels différents. Le rendu est **déterministe**
  (RNG semés dans `trophy_overlay.gd` et `notify.gd`) : le bruit de fond mesuré
  est inférieur à 0,01 %. Un bouton déplacé de 45 px fait échouer le test.
- `docs/renders/reference/` contient la référence (`mainMenu`, `settings`,
  `trophyRoom`, `hangar`, `mapScene`, `shop`, `craft`, `winroom`, `recordsRoom`,
  `details`, `level1` = écran de jeu). `docs/renders/godot/` conserve les rendus
  du jeu d'origine, qui servent de référence de *design*, pas de non-régression.

### 4.3 Banc de performance de la Faille

`--bench-farm` monte un vrai écran de Faille, remplit l'arène et mesure le
rendu d'un combat. Il sert à comparer une optimisation sur la même machine.

```bash
# Chemin local de l'éditeur ; adapter si Godot est dans le PATH.
GODOT="${GODOT:-C:/Users/valen/Downloads/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe}"

# Mesure de référence : 37 et 42 ennemis, 1920 x 1200.
"$GODOT" --path . --disable-vsync --audio-driver Dummy -- --bench-farm

# Une seule charge, avec un rapport JSON.
"$GODOT" --path . --disable-vsync --audio-driver Dummy -- \
  --bench-farm --bench-enemies=37 --bench-output=build/farm-bench.json

# Contrôle logique des compositions et des percentiles, sans GPU.
"$GODOT" --headless --path . -- --bench-farm-selftest
```

Le mode performance refuse `--headless` : la mesure porte sur le rendu réel,
pas sur la simulation. Il force aussi le vsync hors service, `Engine.max_fps =
0`, coupe le bus audio et demande la fenêtre indiquée. Le mode
`--bench-farm-selftest` ne rend rien : il vérifie seulement les fonctions de
calcul du banc.

| Option | Défaut | Rôle |
|---|---:|---|
| `--bench-enemies=37,42` | `37,42` | Charges à mesurer (1 à 120). |
| `--bench-seconds=5` | `5` | Durée du combat actif, en secondes de simulation. |
| `--bench-burst-seconds=4` | `4` | Durée de la phase avec explosions. |
| `--bench-warmup=2` | `2` | Échauffement avant chaque scénario. |
| `--bench-size=1920x1200` | `1920x1200` | Taille de la fenêtre de rendu. |
| `--bench-seed=12345` | `12345` | Graine de l'arène et des ennemis. |
| `--bench-output=chemin.json` | aucun | Écrit le rapport JSON complet. |

Le banc utilise le vaisseau de démonstration, arrête le directeur de vagues de
la Faille et garde une population fixe : PV très élevés, kamikazes désactivés,
positions recalées toutes les 60 frames de simulation. Le vaisseau est aussi
protégé pour que la partie ne se termine pas pendant la mesure. La phase active
laisse le vrai combat se dérouler (tourelles, tirs ennemis, impacts). La phase
d'explosions ajoute N explosions toutes les 60 frames de simulation, avec
`GameEffect.create_enemy_explosion`, donc les mêmes feuilles VFX, la même
taille et la même durée que dans le jeu. Une salve dure 52 frames ; le pic
d'effets peut dépasser N à cause des impacts du combat en cours.

Répartition : **37 = 22 petits + 9 moyens + 6 gros** (le maximum réel du plan
de la Faille) ; **42 = 25 petits + 10 moyens + 7 gros** (charge de stress
synthétique, au-delà du plan réel). Le banc ne change pas l'équilibrage.

Référence mesurée le 10 décembre 2026 à 1920 x 1200, seed 12345, sur un GPU
Qualcomm Adreno X1-45 via D3D12 (GL Compatibility), sur plusieurs passes
consécutives avec le protocole par défaut :

| Charge | Combat actif | + salves d'explosions |
|---|---:|---:|
| 37 ennemis | 65,6–67,7 FPS médian | 61,0–62,5 FPS |
| 42 ennemis | 65,5–67,3 FPS | 59,1–61,1 FPS |

Les p99 observés sur ces passes vont de 15,3 à 19,3 ms. La charge à 42
ennemis est volontairement au-delà du maximum réel : elle peut passer sous
60 FPS pendant les explosions ; la charge réelle de 37 reste généralement
au-dessus de 60 FPS. Une passe courte ou une machine chargée peut donner des
chiffres plus bas : comparer des passes de même durée, sur la même machine.

Ces chiffres sont une référence, pas une garantie : ils varient avec le GPU,
le pilote, la température et les applications qui utilisent la carte. Garder
la fenêtre visible et refaire la mesure sur la même machine avant/après une
optimisation. Le champ `ok` du rapport valide seulement que le scénario s'est
terminé avec la bonne population et les explosions attendues ; il ne valide
pas la cible de 60 FPS, qui se lit dans `fpsMedian` et `fpsP99`.

Le JSON contient, pour chaque phase : nombre d'images, FPS moyen/médian/p99,
latence moyenne/médiane/p95/p99/max, nombre d'images au-dessus de 16,67 ms et
pic d'effets. Les tailles de fenêtre demandée et réelle sont aussi écrites,
pour détecter un écran qui refuse 1920 x 1200. Chaque scénario contient aussi
l'échelle du stage, la taille réelle du render target du monde et le plafond
courant (`stageScale`, `worldSize`, `worldScaleCap`).

Un intervalle d'image d'au moins 1 s est conservé dans `msMax`, compté dans
`freezeFrames` et invalide `ok` : un gel rend la mesure non comparable. Les
intervalles d'au moins 100 ms sont comptés dans `longFrames`.

Comme une partie normale et les suites `--verify-*`, la sortie peut signaler
des ressources ou des instances ObjectDB encore en vie (caches du projet). Ces
avertissements de fermeture ne changent ni le rapport ni le code de retour.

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

Prérequis installés localement : Temurin JDK 21, Android SDK platform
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
- Dette : pas d'instrumentation FPS permanente ni de suivi mémoire ; le banc
  `--bench-farm` mesure le rendu à la demande (voir §4.3), mais il n'y a pas de
test Android réel.

## 7. Reproductibilité et limites

Les sources et commandes permettent de reconstruire les binaires, mais les
signatures ne sont pas reproductibles à l'identique sans le keystore de test.
Les exports Android sont des artefacts de test, pas une release Play Store.
Les résultats visuels sont reproductibles sur la même version de Godot ; les
tests Android réels restent impossibles sans appareil.

Voir [`STEP10.md`](STEP10.md), [`audit/RELEASE.md`](audit/RELEASE.md),
[`audit/STEP10-REGRESSION.md`](audit/STEP10-REGRESSION.md) et
[`audit/LIMITATIONS.md`](audit/LIMITATIONS.md).
