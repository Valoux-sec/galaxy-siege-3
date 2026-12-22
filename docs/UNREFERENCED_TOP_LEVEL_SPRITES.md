# Sprites top-level non référencés — supprimés le 22 décembre 2026

Vérification et suppression du 22 décembre 2026. **Tous les fichiers listés
ci-dessous ont été retirés de `assets/`** ; aucune référence de jeu ne les
utilisait.

## Correction du chiffre « 125 »

Le premier repérage comptait 125 PNG top-level non référencés parce qu'il ne
cherchait que des chemins littéraux `assets/sprites/<fichier>.png`. Il ratait
les motifs dynamiques chargés par le code (`baseniveau%d.png`, `fuellevel%d.png`,
`shield%d.png`, `protoshield%d.png`, `grabber%d.png`, `roquette_base%d.png`,
`roquette_niveau%d.png`, `%s_tier%d.png`).

Avec `tools/asset_weight_report.py::scan_references` (références littérales +
motifs dynamiques du dépôt), il restait **95 candidats** dans tout `assets/`,
dont **35 fichiers top-level** (`assets/sprites/<nom>` sans sous-dossier) :

- **34 PNG** (6,78 Mio) + **`fonddujeu.webp`** (137 Kio) = 7,04 Mio ;
- 35 fichiers `.import` associés (33 Kio), soit 70 fichiers ;
- 1 doublon exact : `selection_outline.png` et `SelectionOutline_-88034706390.png`
  (même SHA-256, 4 403 octets chacun).

Les 60 autres candidats sont dans des sous-dossiers (`turrets/scatter`,
`railgun`, `tesla`, `vfx/README.md`, `hd/manifest-sprites.json`, kits) et
restent en place : ils sont couverts par des manifestes ou des README.

## Fichiers retirés

### Top-level non référencés (37 fichiers + 37 `.import`)

Les 35 candidats confirmés par `scan_references`, plus `explosion_1.png` et
`explosion_2.png` (import initial GS3 du 1er décembre, non référencés ; les VFX
actifs sont dans `assets/sprites/vfx/`), et leurs fichiers `.import` :

- `fonddujeu.webp` ; `explosion_1.png` à `explosion_8.png` ;
- `fuelreserve.png` (le cadre de réserve n'est plus utilisé ; les réservoirs
  actifs sont `fuellevel1..10.png`), `cabin.png`, `alien_head.png`,
  `shield.png`, `star_big.png`, `rocket.png`, `magnet.png`, `plasma.png`,
  `shield_front.png`, `aliengun.png`, `beam.png`, `gun.png`, `fuel.png`,
  `laser.png`, `rock.png`, `engine.png`, `bullet.png`, `nabula1.png`,
  `nabula4.png` ;
- `selection_outline.png` et `SelectionOutline_-88034706390.png` (doublon
  exact).

### Dossiers `assets/sprites/decompiled/` jamais chargés (210 dossiers, 293 PNG)

Règle appliquée : un dossier `DefineSprite_*` était supprimé s'il n'était ni
dans `Data/textures.json`, ni dans `Data/generator_parts.json`, ni cité par un
littéral `DefineSprite_*` des scripts et scènes. 210 dossiers (293 PNG + 289
`.import`) ont été retirés. Les 473 PNG décompilés restants sont les 428
chargés par les registres ou littéraux, l'atlas de police Days One (texture 16)
et 44 fichiers conservés dans des dossiers encore référencés ; après le lot du
22 décembre 2026, 10 de ces PNG sont originaux (atlas Days One, 4 tuiles,
2 décors d'étoiles, 3 replis 1x de planètes) et 463 restent hérités (419
chargés + 44 conservés).

### Bilan

- **656 fichiers supprimés** (37 top-level + 293 décompilés + 326 `.import`),
  **8 828 653 octets** (8,42 Mio) ;
- rapport de poids : **1 523 → 1 193 fichiers**, 195,9 → 187,7 Mio,
  47 → 19 doublons, 95 → 60 candidats non référencés (tous en sous-dossier) ;
- aucun changement visuel attendu : les fichiers n'étaient pas chargés.

## Contre-vérification Data/ et exports

- **`Data/*.json`** : aucune occurrence de ces noms top-level (ni chemin, ni
  chaîne entre guillemets, ni clé). `Data/textures.json` résout les ids vers
  `decompiled/` et `hd/` via les manifestes, jamais vers le top-level.
- **`assets/**/*.json`** : aucun manifeste (dont `hd/manifest*.json` et
  `turrets/manifest.json`) ne pointe vers ces fichiers.
- **`scripts/`, `scenes/`, `project.godot`** : zéro référence exacte, y compris
  dans les tests et les scripts de rendu.

## Suites

- `docs/APP-WEIGHT-REPORT.md` et `docs/asset-weight-report.json` régénérés le
  22 décembre 2026 (1 193 fichiers, 187,4 Mio après le lot tuiles/décors,
  19 doublons, 60 candidats).
- `docs/ASSET-REPLACEMENT_PLAN.md` : ligne « Réservoirs » corrigée (plus de
  `fuelreserve.png`), sprites top-level hérités passés à 0.
- `docs/STEP4.md` : mention de `fuelreserve.png` mise à jour.
- Les fichiers supprimés restent dans l'historique Git : la suppression allège
  les exports futurs, pas les objets Git déjà créés.
