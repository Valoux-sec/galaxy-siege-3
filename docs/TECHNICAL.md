# Documentation technique — Galaxy Siege 3

Version `0.10.0-step10`, Godot 4.7.2.stable — documentation mise à jour le
15 décembre 2026.

## 1. Architecture

Le projet est une reconstruction Godot 4 d'un jeu Adobe AIR/Flash. Le SWF
n'est pas chargé à l'exécution : les données, sprites, sons et polices ont été
extraits puis réimportés.

```
project.godot
Data/                         données extraites (12 JSON) + render_screens.json
assets/
  audio/                      62 MP3
  sprites/decompiled/         766 PNG
  fonts/                      police Days One (OFL, accents)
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
`winroom`, `craft`, `details` et `records`. `modules` est un laboratoire
d'inspection ; `viewer`, `render` et `generators` servent aux outils.
L'écran `details` utilise un décor HD reconstruit (nébuleuse, grille et
planètes HD) au lieu de la scène SWF d'origine. La nébuleuse suit la graine
du niveau, comme `PlanetDetails.onShow` → `bg.seed(SEED)` : le fond n'est plus
fixe, et deux graines différentes peuvent choisir deux nébuleuses
différentes. Le bouton info de la carte
l'ouvre sur la planète sélectionnée : nom généré, niveau de danger, vidéo
archivée, types d'ennemis présents (corps généré en palette d'archive, PV,
dégâts, rôle), pilotes et ingénieurs ; les compteurs à zéro sont masqués
comme les emplacements `aust` / `enginer` d'origine. Le grand corps est dessiné avec toutes
ses paires de bras : chaque paire reprend la chaîne complète `enemyHand_1..4`
de `Data/objects.json` (cou 42, main 40 avec la frame tirée par
`Galaxy.recreateTextures`, racine orbitale de rayon 20, échelle de la paire,
reflet `AlienPart.reflect`, transformations `MDisplayObject.recalcGlobals`),
les bras derrière le corps dans l'ordre des enfants d'`alien_B`.
`--verify-screens` contrôle le corps de chaque ligne (échelle associée à la
taille d'apparence 2/3/4, emprise réelle corps + bras bornée à la hauteur de
ligne pour ne pas chevaucher la ligne suivante) et compare les dessins des
bras du grand alien au gabarit brut et aux tirages AS3 au niveau 30, plus un
rendu synthétique des quatre variantes (plusieurs paires, `enemyHand_1` en
profondeur 3). Les planètes viennent d'un
ré-export 8× du SWF (`assets/sprites/hd/`). Les aliens sont composés à 8× :
corps HD et pièces (épines, yeux, mâchoires) ré-exportées à la même échelle,
puis dessinés à leur empreinte logique (`TextureGenerator.HD_ALIEN_SCALE`).

La passe `tools/build_hd_sprites.py` ré-exporte le reste du SWF en HD
(153 textures, `assets/sprites/hd/manifest-sprites.json`). `HangarAssets.texture()`
sert d'abord cette version ; `HangarAssets.display_size()` renvoie l'empreinte
logique de la frame pour que les écrans gardent leurs coordonnées d'origine.

Les tourelles sans PNG fourni (Riffle 6-20, ALIENGUN 6-10, Laser 11-20,
Plasma 1-10, Arme artisanale 1-38) suivent la même règle :
`TextureGenerator.generate_gun()` compose le corps et les détails à 8×
(`HD_GUN_SCALE`), puis la texture est dessinée à 64 px. Les pièces `_ship_detail_s` et `_alien_details1` sont ré-exportées par
`tools/build_hd_enemy_assets.py`.

Le démarrage normal ouvre `main_menu`. `--hangar`, `--main-menu`,
`--trophies`, `--winroom`, `--map`, `--shop`, `--settings`, `--details`,
`--records`, `--game` et `--craft` permettent de cibler un écran.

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
- **Terrain** : `TerrainGenerator` reproduit `MapGenerator.as` (Perlin, biais
  de bord, seuil 13, couloir central, autotile par bitmask 1/2/4/8 → 16
  variantes). L'atlas de tuiles affiché est l'un des quatre `Tiles_s1..s4`,
  tiré comme dans `Galaxy.recreateTextures` : `Random.g() / 117 % 4` sur le
  flux `seed + 1332`, index dans `[26, 31, 35, 43]`. Ce tirage est sur un
  flux distinct de celui du terrain, donc il ne change pas l'empreinte
  (`fingerprint()`) ni les rapports de rendu. `GeneratorPalettes.tileset_index`
  est la source unique, `TerrainGenerator.tileset_index` le stocke par niveau
  (exposé dans `summary()`), et `GameView._draw_terrain` dessine l'atlas
  correspondant. La Faille n'a pas de tirage : `Tiles_s1` y reste utilisé.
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

`render_screens.json` s'y ajoute : ce n'est pas une donnée de jeu, seulement la
table scène -> route des rendus (§4).

`--verify-data` contrôle **12 fichiers, 205 textures, 62 sons, 0 référence non
résolue**. Avertissements connus : 402 entrées `HISTORY:*`, 3 textures sans
sprite et 1 animation sans sprite.

### Bordures de décor : une seule source HD

Les quatre bordures de décor viennent du SWF, comme le reste de l’art : les
symboles `Space_StarB` (animation 25), `Space_StarF` (27), `Pic_grid` (94) et
`Pic_mapLine` (95) sont ré-exportés en HD dans `assets/sprites/hd/` par
`tools/build_hd_sprites.py` (zoom 2x à 8x selon la source). C’est l’unique
producteur de ces textures. `HangarAssets.hd_sprite_texture()` est leur seul
propriétaire (la carte y accède via l’accès générique `HangarAssets.texture()`) :
`SceneView` dessine `l1`, `l2` et `grid` à leur taille logique d’origine
(256 × 256, 64 × 64), et `MapOverlay` dessine la ligne des liens.

| frame HD | taille HD | usage |
| --- | --- | --- |
| `DefineSprite_626_Space_StarB_pic` | 1548 × 1548 | couche `l1` des décors |
| `DefineSprite_628_Space_StarF_pic` | 1745 × 1721 | couche `l2` des décors |
| `DefineSprite_547_Pic_grid` | 536 × 536 | grille de la carte |
| `DefineSprite_560_Pic_mapLine` | 464 × 16 | liens de la carte (`MapOverlay`) |

L’ancien générateur `scripts/generators/border_art.gd` et ses quatre PNG
(`space_star_b`, `space_star_f`, `map_grid`, `map_line`) sont supprimés : aucune
scène ne les dessinait, et ils formaient une seconde source pour les mêmes
textures. Les textures HD portent déjà le bleu d’origine. `SceneView` les
assombrit localement : facteur 0,6 sur le fond bleu de `l1` (texture 25) et
0,3 sur la nébuleuse de `l2` (texture 27). Le fond composé reste bleu sombre,
proche du (0, 0, 152) de la référence ; les cœurs blancs des étoiles restent
clairs, seuls leurs bords anti-aliasés suivent le fond, et l’alpha est
conservé. La `ColorMatrixFilter` d’origine, appliquée à ce bleu déjà présent,
le rendait violet : elle est retirée. `--verify-screens` charge la texture HD
de `l1` et contrôle le fond bleu, la nébuleuse assombrie, les étoiles et
l’alpha.

`--verify-generators` contrôle **93** (72 générateurs + 21 contrôles HD
aliens/armes). Cette suite ne vérifie pas les quatre bordures : leur rendu est
couvert par `--render-screens`.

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
"$GODOT" --headless --path . -- --verify-farm
"$GODOT" --headless --path . -- --verify-enemies
"$GODOT" --headless --path . -- --verify-audio
"$GODOT" --headless --path . -- --verify-generators
"$GODOT" --headless --path . -- --verify-progress
"$GODOT" --headless --path . -- --verify-screens
"$GODOT" --headless --path . -- --verify-ui-geometry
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
# Rendu frais + mesure publiée dans docs/renders/compare/report.json
"$GODOT" --path . -- --render-screens=build/renders
python tools/compare_renders.py --godot build/renders --strict --threshold-pct 0.2 \
  --note "Références et instantanés régénérés après contrôle visuel ; langue et audio par défaut forcés dans le rendu."
```

Résultat de référence (rapports du 14 et 15 décembre 2026) : toutes les suites
passent, 0 échec.

| suite | contrôles |
| --- | ---: |
| `--verify-ship` | 194 |
| `--verify-hangar-ui` | 314 |
| `--verify-game` | 839 |
| `--verify-farm` | 156 |
| `--verify-progress` | 305 |
| `--verify-screens` | 101 |
| `--verify-ui-geometry` | 69 |
| `--verify-modules` | 45 |
| `--verify-map-nav` | 113 |
| `--verify-crystal-return` | 265 |
| `--verify-reward-recovery` | 64 |
| `--verify-audio` | 110 |
| `--verify-enemies` | 753 |
| `--verify-generators` | 93 |
| **Total** | **3 421** |

`--verify-data` passe aussi : voir §3. L'audit des niveaux passe **128/128**
(**1 408** contrôles). Les rapports des suites sont dans
`docs/renders/**/*-report.json` ; l'audit des niveaux est dans
`docs/audit/levels.json`.

Deux rapports n'utilisent pas la clé `checks` :
`docs/renders/hangar/verify-report.json` publie un compteur par `cases`, dont
la somme forme la ligne `--verify-ship` ; `docs/renders/generators/verify-report.json`
publie `checked`. `python tools/check_counters.py` applique ces deux règles et
confronte les deux tableaux à ces rapports.

Le `docs/renders/enemies/render-report.json` versionné est un correctif ciblé
de `boss-niveau127` appliqué à un rapport d'une passe antérieure : il ne
remplace pas un `--render-enemies` complet et n'entre dans aucun total.

La comparaison statique publiée est produite par `tools/compare_renders.py`
sur des rendus frais de `--render-screens=build/renders` (dossier ignoré par
Git) comparés aux références `docs/renders/reference/` ; elle écrit
`docs/renders/compare/report.json`. Commande publiée :

```bash
"$GODOT" --path . -- --render-screens=build/renders
python tools/compare_renders.py --godot build/renders --strict --threshold-pct 0.2 \
  --note "Références et instantanés régénérés après contrôle visuel ; langue et audio par défaut forcés dans le rendu."
```

Seuils du rapport : `meanAbs` <= 2,0 et `pctOver16` <= 0,2 %, sur l'image
entière (`strict: true`). `pctOver16` est le pourcentage de pixels dont au
moins un canal diffère de plus de 16/255. Le rapport porte sa provenance
(`tool`, `command`, `note`).

La table scène -> route vit dans `Data/render_screens.json` ; le rendu et la
comparaison lisent ce même fichier, donc renommer une route là met les deux à
jour. Le rendu refuse une route ou une scène qui ne suit pas `Router.ROUTES` :
la table ne peut pas décrire une route que le jeu n'ouvre pas. Le rendu de la
table écrit `build/renders/manifest.json` (et `docs/renders/screens/manifest.json`
pour les PNG versionnés) seulement après le dernier écran ; il y inscrit les
routes, les scènes et les références. Dans le dossier comparé, la comparaison
échoue si ce manifeste manque (relancer `--render-screens`) ou s'il diverge de
la table ; elle échoue aussi si la table omet une scène de `Data/scenes.json`
ou cite une scène absente.

Le rapport du 15 décembre 2026 donne **11/11 OK**, tous les écarts à 0,0000,
`report.ok = true`, `rawOk = true`, aucune erreur. `farm` et `modules` sont
rendus sans référence et non comparés. Le contrôle Godot
`--render-screens=build/renders --verify-screens-compare` sort en code 0 avec
tous les écrans comparés OK. `python tools/compare_renders.py` avec ses
options par défaut sur les PNG versionnés `docs/renders/screens/` donnerait le
même résultat ; il est refusé tant que le rapport publié strict existe
(`--force` pour l'écraser), ce n'est donc pas la mesure publiée. Les anciens
jeux `docs/renders/viewer/` (captures du viewer HTML) et
`docs/renders/godot/` (rendus statiques du viewer) restent disponibles
localement pour la comparaison de design (le dossier `viewer/` n'est pas
versionné), avec `--references` et `--godot` explicites ; ils ne suivent pas
les routes et ne sont plus les valeurs par défaut. Les zones de portrait de
`hangar`, `mapScene`, `shop` et `level1` restent exclues pour l'ancien jeu
viewer ; avec `--strict`, l'image entière est comparée. La comparaison ne fait
pas partie des contrôles de suites listés ci-dessus.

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

Les suites du tableau passent côté éditeur ; les compteurs du runner PCK ne
sont pas rejoués dans cette passe. Le rendu local `--render-screens` passe
pour tous les écrans de la table. Pour vérifier les assets manquants il faut
régénérer l'export depuis l'éditeur.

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

Sans runner à jour, les deux commandes marchent avec l'éditeur :
`"$GODOT" --path . -- --render-screens=build/renders --verify-screens-compare`.

- Chaque écran est rendu dans un `SubViewport` 820 × 480 (`scripts/menu/screens_renderer.gd`).
- Le seuil est de 0,2 % de pixels différents. Le rendu est **déterministe** :
  les RNG sont semés (`trophy_overlay.gd`, `notify.gd`) et chaque écran animé
  fige son horloge quand `renderMode` est vrai (`set_render_mode` dans le
  hangar, `_render_mode` dans la Faille et les trophées). Sans ce gel, les
  frames réelles qui précèdent `setup()` décalent la poussière des trophées et
  l'anneau de la Faille d'une exécution à l'autre. Le bruit de fond mesuré est
  inférieur à 0,01 %. Un bouton déplacé de 45 px fait échouer le test.
- `docs/renders/reference/` contient les références des onze écrans comparés
  (`mainMenu`, `settings`, `trophyRoom`, `hangar`, `mapScene`, `shop`, `craft`,
  `winroom`, `recordsRoom`, `details`, `level1` = écran de jeu). Elles ont été
  régénérées depuis le rendu déterministe après contrôle visuel le 15 décembre
  2026, avec les PNG `docs/renders/screens/`, qui leur sont identiques pour
  chaque scène comparée. La référence `details` fige le décor HD actuel, les
  corps d'aliens, la nébuleuse seedée, les compteurs d'équipage filtrés et son
  bouton retour.
  `docs/renders/viewer/` (non versionné) conserve les captures du jeu d'origine, et
  `docs/renders/godot/` leurs rendus statiques : ces deux jeux servent de
  référence de *design*, pas de non-régression.
- Le rendu des golden images force la langue (`default`) et les réglages
  audio par défaut (volumes à 1, activés) sans les persister, via
  `_reset_preview_state()` dans `screens_renderer.gd`. Les références ne
  dépendent donc ni de `user://galaxy_siege_locale.json` ni de
  `user://galaxy_siege_audio.json`.

**Rendus de jeu.** `--render-game` produit les 27 captures de partie dans
`docs/renders/game/` (délai maximal de 600 s), puis compare
chaque PNG à `docs/renders/game/baseline/` : 0,2 % de pixels différents au
plus, avec 16 niveaux de tolérance par canal. Une capture sans référence ou
une référence sans capture fait échouer la comparaison. Le lanceur supprime
`golden-report.json` au démarrage : un rapport présent vient donc de la passe
en cours. `--no-game-compare` désactive la comparaison. Le rendu doit rester
fenêtré : `--headless` n'émet pas `frame_post_draw` et la passe attend son
délai.

Pour refaire les références après un changement visuel voulu :

```bash
# 1. Régénère les 27 captures ; les anciennes références ne bloquent pas.
"$GODOT" --path . -- --render-game=docs/renders/game --no-game-compare

# 2. Contrôle visuel des PNG de docs/renders/game/, puis fige les captures
#    listées par le rapport (le dossier contient d'autres PNG, hors rapport).
for name in $(grep -o '"file": "[^"]*"' docs/renders/game/render-report.json \
    | cut -d'"' -f4); do
  cp "docs/renders/game/$name" docs/renders/game/baseline/
done

# 3. Relance la comparaison : elle doit donner 0 pixel d'écart.
"$GODOT" --path . -- --render-game=docs/renders/game
```

`golden-report.json` doit donner `"ok": true` et, sur les 27 captures,
`"changedPixels": 0` et `"diff": 0.0`. Un écart au-dessus du seuil sur une
seule capture fait échouer la passe (code de sortie 1) : la capture n'est pas
déterministe, ou une référence n'a pas été copiée. `baseline/` doit contenir
exactement les captures du rapport : supprimer la référence d'une capture
retirée. Versionner ensemble les captures, `baseline/` et le rapport. La
langue persistée s'applique aussi : un rendu hors français change les textes
du HUD et casse la comparaison.

### 4.3 Banc de performance de la Faille

`--bench-farm` monte un vrai écran de Faille, remplit le niveau et mesure le
rendu du combat, des impacts, des boucliers, des faisceaux et du boss. Il sert
à comparer une optimisation sur la même machine.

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
| `--bench-burst-seconds=4` | `4` | Durée des phases explosions, impacts, boucliers et faisceaux. |
| `--bench-boss-seconds=4` | `4` | Durée de la phase avec le boss de palier. |
| `--bench-warmup=2` | `2` | Échauffement avant chaque scénario. |
| `--bench-size=1920x1200` | `1920x1200` | Taille de la fenêtre de rendu. |
| `--bench-seed=12345` | `12345` | Graine de l'arène et des ennemis. |
| `--bench-output=chemin.json` | aucun | Écrit le rapport JSON complet. |

Le banc utilise le vaisseau de démonstration, arrête le directeur de vagues de
la Faille et garde une population fixe : PV très élevés, kamikazes désactivés,
positions recalées toutes les 60 frames de simulation (le boss de la dernière
phase garde sa propre trajectoire). Le vaisseau est aussi protégé pour que la
partie ne se termine pas pendant la mesure. La phase active
laisse le vrai combat se dérouler (tourelles, tirs ennemis, impacts). La phase
d'explosions ajoute N explosions toutes les 60 frames de simulation, avec
`GameEffect.create_enemy_explosion`, donc les mêmes feuilles VFX, la même
taille et la même durée que dans le jeu. Une salve dure 52 frames ; le pic
d'effets peut dépasser N à cause des impacts du combat en cours.

La phase d'impacts ajoute N impacts `GameEffect.create_hit` toutes les 12
frames, avec un tiers de `BigHit` et le reste de `SmallHit` : elle mesure le
rendu des impacts eux-mêmes, pas seulement les explosions. La phase de
boucliers lance 12 tirs ennemis toutes les 24 frames juste à l'extérieur des
champs 20/40 du vaisseau de démonstration ; les tirs entrent dans le disque,
sont bloqués et renvoyés par le vrai chemin `CollisionSystem.field_entry`,
puis l'arc `shield_f` est dessiné. La phase de faisceaux crée six faisceaux
laser de 360 px sur des propriétaires runtime indépendants : ils passent par
le même `GameProjectile`, le même `ProjectileSystem` et le même rendu
`GameView` qu'un laser chargé, sans ajouter de modules au vaisseau pour les
phases suivantes. Les trois phases utilisent `--bench-burst-seconds` ; les
faisceaux sont retirés avant le boss.

La dernière phase installe un boss de palier isolé avec
`FarmRun.debug_start_boss(10, 10)`. Le boss garde des PV très élevés et un
dégât de contact nul, mais ses attaques télégraphiées se résolvent vraiment.
La phase échoue si aucune attaque n'est résolue ou si le pic d'effets marqués
`source = "farm_boss"` dépasse `FarmRun.BOSS_VFX_BUDGET` (12). Après la
fenêtre normale, le banc sature volontairement le budget avec
`debug_saturate_boss_vfx` : il exige 12 effets vivants, puis encore 12 après
8 tentatives supplémentaires. Le rapport écrit `bossPatterns`, `bossAttacks`
(impacts résolus), `bossEffectsPeak`, `bossVfxPeak`, `bossVfxBudget`,
`bossSaturationPeak`, `bossSaturationAfter` et `budgetOk` dans l'objet `boss`
du scénario. Avec la durée par défaut de 4 s, seule la nova est jouée ;
`--bench-boss-seconds=8` ajoute le barrage.

Répartition : **37 = 22 petits + 9 moyens + 6 gros** (le maximum réel du plan
de la Faille) ; **42 = 25 petits + 10 moyens + 7 gros** (charge de stress
synthétique, au-delà du plan réel). Le banc ne change pas l'équilibrage.

Les vagues de la Faille sont sans boss, sauf toutes les **5 vagues** : le plan
ajoute alors un boss en tête (`BOSS_WAVE_INTERVAL`). Il alterne une nova
(rayon 150, 4 explosions) et un barrage de 3 cercles (rayon 64, 2 explosions
par cercle). Chaque cercle est annoncé par un remplissage progressif et un arc
pendant 54 frames (62 et 70 frames pour les deux cercles suivants du barrage) ;
les explosions texturées du boss sont plafonnées à 12 effets simultanés.

Référence mesurée le 10 décembre 2026 à 1920 x 1200, seed 12345, sur un GPU
Qualcomm Adreno X1-45 via D3D12 (GL Compatibility), avec le protocole par
défaut :

| Charge | Actif | Explosions | Impacts | Boucliers | Faisceaux | Boss |
|---|---:|---:|---:|---:|---:|---:|
| 37 ennemis | 69,1 FPS | 63,0 FPS | 48,5 FPS | 67,1 FPS | 51,4 FPS | 67,1 FPS |
| 42 ennemis | 68,3 FPS | 62,2 FPS | 46,4 FPS | 65,8 FPS | 51,0 FPS | 64,9 FPS |

Les p99 de cette passe vont de **15,5 à 25,8 ms** ; le maximum est mesuré
pendant les impacts à 42 ennemis. Les phases d'impacts et de faisceaux sont
des charges de stress volontairement plus lourdes que le combat normal : elles
passent sous 60 FPS, mais restent sous le seuil p99 de 33,3 ms. La charge à 42
ennemis est aussi au-delà du maximum réel du plan de la Faille. Une passe
courte ou une machine chargée peut donner des chiffres plus bas : comparer des
passes de même durée, sur la même machine.

Le pic naturel du boss est de **4 VFX** (une nova) ; la saturation forcée du
banc atteint **12/12**, puis reste à 12 après 8 tentatives supplémentaires dans
les deux cas. Relancer le banc après ces modifications peut donner des valeurs
légèrement différentes.

Ces chiffres sont une référence, pas une garantie : ils varient avec le GPU,
le pilote, la température et les applications qui utilisent la carte. Garder
la fenêtre visible et refaire la mesure sur la même machine avant/après une
optimisation. Le champ `ok` du rapport valide que le scénario s'est terminé
avec la bonne population, les explosions attendues, les charges d'impacts, de
boucliers et de faisceaux, une phase boss dans le budget VFX et un p99
inférieur ou égal à **33,3 ms** pour chaque phase. Il ne valide pas la cible de
60 FPS, qui se lit dans `fpsMedian` et `fpsP99`.

Le seuil p99 est `P99_BUDGET_MS = 33,3 ms`, soit 30 FPS : il cible les 1 %
d'images les plus lentes, pas le bruit d'une frame à 60 FPS. Chaque objet de
phase contient `p99BudgetMs` et `p99Ok`; le rapport racine reprend
`p99BudgetMs`. Un dépassement invalide la phase et le scénario, avec le message
`p99 … ms > seuil 33.3 ms` dans `error`. Avec moins de 100 images, le p99 est
très proche du maximum : garder les durées par défaut pour comparer deux
passes.

Le JSON contient, pour chaque phase active, explosions, impacts, boucliers,
faisceaux et boss : nombre d'images, FPS moyen/médian/p99, latence
moyenne/médiane/p95/p99/max, nombre d'images au-dessus de 16,67 ms et pic
d'effets. Les phases d'effets ajoutent leurs compteurs : `impactBursts`,
`impactInstances`, `impactPeak`, `shieldBursts`, `shieldInstances`,
`shieldHits`, `shieldPeak`, `beamCount`, `beamPeak` et `beamFrames`. Les
tailles de fenêtre demandée et réelle sont aussi écrites, pour détecter un
écran qui refuse 1920 x 1200. Chaque scénario contient aussi l'échelle du
stage, la taille réelle du render target du monde et le plafond courant
(`stageScale`, `worldSize`, `worldScaleCap`).

Un intervalle d'image d'au moins 1 s est conservé dans `msMax`, compté dans
`freezeFrames` et invalide `ok` : un gel rend la mesure non comparable. Les
intervalles d'au moins 100 ms sont comptés dans `longFrames`.

Comme une partie normale et les suites `--verify-*`, la sortie peut signaler
des ressources ou des instances ObjectDB encore en vie (caches du projet). Ces
avertissements de fermeture ne changent ni le rapport ni le code de retour.

### 4.4 Alertes hors écran de la Faille

Dans la Faille, le HUD dessine des alertes de bord au-dessus du monde réduit :
un ennemi vivant hors champ et un tir ennemi entrant hors champ sont comptés
par bord (haut, droite, bas, gauche). Chaque bord n'affiche qu'un bandeau
sombre, avec une flèche, un triangle rouge et le nombre d'ennemis, puis un
losange jaune et le nombre de tirs. Le bandeau indique donc immédiatement
d'où vient la menace sans ajouter une icône par unité.

Les positions évitent les panneaux de la Faille, la jauge de carburant, le
bouton retour et le joystick tactile. Le bord droit passe au-dessus ou sous la
jauge selon la hauteur moyenne des menaces. Les tirs alliés, les tirs qui
s'éloignent et les tirs réfléchis sont ignorés. Le modèle `farm_alerts.gd` est
testé par `--verify-farm` ; le banc de la Faille ajoute une sonde déterministe
(un ennemi au-dessus, un tir entrant à gauche), la rend pendant deux frames,
puis écrit `topEnemies`, `leftShots` et `ok` dans l'objet `alerts` du scénario.

### 4.5 Économie de l'extraction de la Faille

Le butin de base suit la règle existante : **100 %** à l'extraction, **50 %**
après une destruction ou un abandon. Le **bonus de risque** est séparé : il
n'est jamais inclus dans cette décote. Il est versé à **100 %** uniquement
quand `farm_extract()` termine la Faille ; une destruction ou un abandon le
perdent entièrement.

Le bonus monte à la fin de chaque vague sans dégât :

```
gain = floor((2 + min(vague, 30)) × (1 + 0,1 × min(série, 10)))
```

La série courante vaut donc jusqu'à ×2. La première touche remet la série et
le bonus à zéro et interdit le gain de la vague en cours ; les vagues suivantes
peuvent le reconstruire. Le HUD affiche `BONUS DE RISQUE +N · À SÉCURISER`, ou
l'invite `À GAGNER SANS DÉGÂT` quand il vaut zéro. Le panneau de fin indique si
ce bonus a été sécurisé ou perdu (`riskBonus`, `riskBonusLost`,
`riskBonusSecured` dans `farm_result`) ; le montant perdu sur la dernière
touche reste visible après une destruction.

**Carburant.** La Faille ne pose aucun dépôt de `res_f`. Avec le réservoir de
départ (5 unités), le vaisseau s'immobilisait après environ 13 secondes de
poussée continue : le mode infini devenait injouable. `setup_farm` active donc
`ShipController.unlimited_fuel` : le réservoir reste plein à chaque pas et un
vaisseau sans réservoir garde une poussée minimale. La campagne conserve la
consommation normale ; `--verify-farm` vérifie qu'un réservoir vide accélère
encore dans la Faille.

### 4.6 Niveau ouvert de la Faille

La Faille n'est plus une boîte de 18 × 20 cases. La fenêtre initiale fait
**60 cases** (3 000 px). Quand le vaisseau monte à moins de
`LevelManager.FARM_REBASE_Y` (1 500 px) du sommet,
`LevelManager.extend_farm_top(30)` ajoute **30 rangées** ouvertes, puis
`GameController._extend_farm_world()` décale de 1 500 px le vaisseau, la
caméra, les ennemis, les projectiles, les ressources et les effets. Le fond
parallaxe garde son offset : la scène visible ne bouge pas et la montée n'a pas
de fin. La seule rangée pleine est le sol d'entrée, en bas de la fenêtre
initiale : il n'y a ni mur latéral ni plafond. Des amas de roche de 2 à 3 cases
sont posés par un flux dédié (`seed ^ 0x0FA11E`),
uniquement sur les côtés et espacés de quelques rangées. Les colonnes 7 à 11
restent toujours libres : la montée ne peut pas être bouchée. La caméra suit le
vaisseau vers le haut ; les vagues et le boss apparaissent au-dessus d'elle. Le
repli de spawn balaie une bande autour de la caméra, pas le sommet de la carte.
`--verify-farm` vérifie la montée, le repli de spawn, puis deux extensions au
sommet (hauteur, caméra, voie centrale).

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

Les artefacts historiques de `build/android/` datent du **1er décembre 2026** :
`GalaxySiege3-0.10.0.apk` (161 775 388 o, SHA-256
`ad56fee1caf8a7eea4ef1780ac9b9ff16c550d9acabb6f72966c22b831e73b1e`) et
`GalaxySiege3-0.10.0.aab` (64 030 157 o, SHA-256
`faa42be14f5a3ed406e6de83eb95e485dfe034ff8c06617e02260d64aac9d86d`). Ils sont
conservés tels quels (épinglés par `tools/check_docs.py`) et contiennent
encore les scripts de test. Il n'y a ni APK debug, ni
`build/android/BUILD-INFO.txt`/`SHA256SUMS.txt`.

Le **15 décembre 2026**, une nouvelle clé de test locale (alias `galaxysiege`,
RSA 4096, DN `CN=Galaxy Siege 3 Reconstruction, OU=Build, O=MyPlayYard, L=Local, ST=Local, C=FR`,
empreinte SHA-256 `8a0ea4e914b215e7931da0d4c5bc0534bf934589b7d551f9382e8163b61aa64a`)
a été créée hors dépôt dans `%LOCALAPPDATA%\Android\keystores` (mot de passe
dans le fichier voisin), car le keystore release d'origine est perdu. Elle a
servi à exporter `build/android/GalaxySiege3-0.10.0-release.aab`
(203 985 050 o, SHA-256
`fa761d26fd89c9c19a88c4fdaeaf0d267a990ab1fde8bee8adf03a8c0bfaf39d`, package `voidframe.apk`) :
manifeste en paysage utilisateur (`screenOrientation="11"`), minSdk 24,
targetSdk 36, `arm64-v8a` + `armeabi-v7a`, 17/17 fichiers `Data` identiques
aux sources, sans script de test, renderer ni `screen_layout_audit`. Contrôles
statiques : `bundletool validate`, `jarsigner -verify`, et `apksigner verify`
(v2 + v3) sur l'APK universel dérivé par `bundletool build-apks`. Aucun
appareil ou émulateur n'a permis de l'exécuter ; cette clé de test ne peut pas
mettre à jour une installation signée avec l'ancienne clé et n'est pas une clé
Google Play.

Un APK universel release `build/android/GalaxySiege3-0.10.0-release.apk`
(304 204 136 o, SHA-256
`24a800b746974457df3ae89fa8d6e131cd383e4c5e5d94c192df3dcd5890b992`, package `voidframe.apk`)
est dérivé de cet AAB avec `bundletool build-apks --mode=universal` et signé
avec la même clé de test locale : `aapt` confirme `voidframe.apk`, versionCode
1000, versionName 0.10.0, minSdk 24, targetSdk 36, `arm64-v8a` + `armeabi-v7a` ;
`apksigner` valide les schémas v2 et v3 (1 signataire, certificat
`8a0ea4e914b215e7931da0d4c5bc0534bf934589b7d551f9382e8163b61aa64a`) et
`zipalign` confirme l'alignement. Cet APK sert à tester l'installation hors
Play Console ; il n'a pas été installé sur appareil.

Pour régénérer `build/android/GalaxySiege3-0.10.0-release.apk` depuis l'AAB
release avec la même clé de test locale :

```bash
bash tools/export_android_apk.sh
```

Le script lit le mot de passe hors dépôt, appelle `bundletool build-apks
--mode=universal`, vérifie le package `voidframe.apk` et la signature avec
`apksigner`, puis remplace l'APK seulement si ces contrôles passent. Le jar
`bundletool` est cherché dans `BUNDLETOOL_JAR` ou, par défaut, dans
`%LOCALAPPDATA%\Temp\godot_export_setup\bundletool.jar`.

Le preset **`Android AAB Release`** (`[preset.4]`) exclut les tests et outils
de développement (dont `scripts/menu/screen_layout_audit.gd`) ;
`tools/export_android_aab.sh` l'utilise, lit le mot de passe hors dépôt et
écrit par défaut `build/android/GalaxySiege3-0.10.0-release.aab` sans écraser
l'AAB historique. Les presets `Android APK` et `Android AAB` restent les
variantes de développement. Prérequis attendus : JDK 21 (cherché dans
`%LOCALAPPDATA%\Android\jdk-21` puis `C:/Program Files/Java/jdk-21`), Android
SDK platform 36/build-tools 36.1.0, platform-tools et modèle de build Android
de Godot. Ne jamais committer le keystore ni son mot de passe. Commande :

```bash
export ANDROID_HOME="$LOCALAPPDATA/Android/Sdk"
export ANDROID_SDK_ROOT="$ANDROID_HOME"
export GRADLE_OPTS="-Dorg.gradle.daemon=false"
GODOT="$PWD/tools/godot/Godot_v4.7.2-stable_win64_console.exe" bash tools/export_android_aab.sh
```

L'AAB signé utilise ce keystore local. Si Gradle échoue sur
`android/build/res/*.webp.import`, créer `android/build/.gdignore` et supprimer
les fichiers `.import` générés dans `android/build` : Godot ne doit pas importer
le template Android. Ces fichiers sont locaux et ignorés par Git.

L'APK présent contient encore les scripts de test du 1er décembre ; son
contenu statique (804 `.ctex`, `assets/Data/levels.json` embarqué de 3813 o,
SHA-256 `2f6faaaac12ac033c82a07a7c8201e97b83fbbcd47b2a8c71e8fe366c6bdec52`,
différent de la source courante `94307eb1c5295f55bd0113be1d79b248f9caeb3a24f96a278eb21bc38cb63470`)
documente cet artefact historique, pas un nouvel export.

Les contrôles statiques et les limites sont détaillés dans
[`audit/ANDROID.md`](audit/ANDROID.md). Les empreintes du présent APK et du
présent AAB sont aussi dans [`audit/ANDROID.md`](audit/ANDROID.md) et
[`audit/RELEASE.md`](audit/RELEASE.md) (section historique du 1er décembre).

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
