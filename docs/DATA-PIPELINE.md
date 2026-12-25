# Pipeline de données

Les fichiers de `Data/` sont la source de vérité du projet. Les 13 JSON autrefois
extraits de l'APK ont été reformulés le 22 décembre 2026 dans un schéma propre au
projet (`reborn.*`) par `tools/reformulate_data.py`. Les règles et valeurs de jeu
sont conservées ; les noms de classes et de symboles, les identifiants bruts et
les métadonnées d'extraction sont remplacés ou retirés. Les chemins d'assets
existants restent des références vers les fichiers de `assets/`.

## Commandes

```bash
# Reformulation déterministe et idempotente des 13 JSON + manifeste
python tools/reformulate_data.py

# Contrôle des données dans Godot (12 fichiers chargés par DataStore)
tools/godot/Godot_v4.7.2-stable_win64_console.exe --headless --path . -- --verify-data

# Suite complète des contrôles
bash tools/verify_all.sh
```

L'ancien convertisseur `tools/convert_apk.py` et l'extracteur
`tools/build_generator_assets.py` ont été retirés le 25 décembre 2026 : ils
dépendaient de `apk-work/` et ne servent plus au projet. Les données
reformulées de `Data/` sont la seule source.

`Data/manifest.json` contient le schéma du projet, les compteurs et les
empreintes SHA-256 des sorties. Le script n'écrit aucune date : deux exécutions
sur les mêmes données produisent les mêmes fichiers.

## Fichiers de données

| Fichier | Schéma | Contenu |
| --- | --- | --- |
| `Data/manifest.json` | `reborn.data-manifest/1` | Compteurs, sorties, tailles et empreintes SHA-256 |
| `Data/class_registry.json` | `reborn.class-registry/1` | Classes du projet utilisées par les graphes |
| `Data/scenes.json` | `reborn.scene-graph/1` | 11 scènes nommées, arbre complet (classe, attributs, enfants) |
| `Data/objects.json` | `reborn.object-graph/1` | 127 objets réutilisables référencés par `libReference` |
| `Data/textures.json` | `reborn.texture-atlas/1` | 205 textures : nom projet, rectangle logique, milieu, dossier de frames, nombre de frames et taille |
| `Data/symbols.json` | `reborn.symbol-index/1` | 289 entrées neutres (index, type, frames, taille) |
| `Data/sounds.json` | `reborn.audio-catalog/1` | 65 pistes : index, nom projet, fichier importable, musique oui/non |
| `Data/fonts.json` | — | 1 police bitmap Days One (153 glyphes, atlas original) + TTF Days One (OFL 1.1) |
| `Data/texts.json` | `reborn.text-dictionary/1` | 146 clés, langues `default` et `ru` |
| `Data/texts_fr.json` | — | 146 clés françaises du projet |
| `Data/ui_texts.json` | — | Libellés d'interface EN/FR/RU fusionnés après validation |
| `Data/modules.json` | `reborn.module-rules/1` | 20 types : prix, croissance, visuel, déblocages |
| `Data/enemies.json` | `reborn.enemy-rules/1` | Tailles, génération, vagues, plafond d'ennemis |
| `Data/levels.json` | `reborn.level-rules/1` | 128 niveaux, carte, récompenses, économie, port 9×5, sauvegarde et équilibrage |
| `Data/generator_parts.json` | `reborn.generator-parts/1` | Ancrages et frames des pièces des générateurs |
| `Data/ship_modules.json` | `reborn.ship-modules/1` | Catalogue des 20 types, niveaux calculés (variante B) |

`Data/ux_texts.json` et `Data/render_screens.json` complètent les données d'interface et de rendu.

## Conventions

- **Manifeste** : `DataStore` vérifie les compteurs (`scenes`, `objects`,
  `textures`, `texturesWithSprite`, `symbols`, `sounds`, `fonts`, `modules`,
  `textKeys`) et l'empreinte de `Data/texts_fr.json`.
- **Références** : chaque attribut `libReference` d'une scène ou d'un objet doit
  désigner une clé de `Data/objects.json` ; chaque `animation` doit désigner une
  texture avec `sprite`.
- **Rendu des textures** : le quad est centré sur l'origine du nœud et décalé de
  `-mid` ; `rect.x/rect.y` ne servent qu'au packing d'atlas. Les frames sont
  dessinées à leur taille naturelle ; pour un `MFillSprite`, `x_repeat` et
  `y_repeat` répètent la même surface.
- **Transformations** : `x/y`, `r` (radians), `scaleX/scaleY`, `alpha`,
  `visible`. `scale` est redondant avec `scaleX/scaleY` et ne doit pas être
  multiplié avec eux.
- **Textes** : les `MTextField` statiques ne sont pas rendus par le viewer ; les
  libellés dynamiques viennent de `texts.json`, `texts_fr.json` et `ui_texts.json`.
- **Sons** : 65 fichiers (18 musiques, 47 effets), référencés par `file` dans
  `assets/audio/`.
- **Modules** : seul le niveau 1 est certain ; les niveaux supérieurs de
  `ship_modules.json` sont calculés avec la variante B (arithmétique entière non
  signée) et restent à confirmer sur appareil.
- **Équilibrage** : `levels.json > balance.overrides` est reproductible avec
  `tools/balance_overrides.py` et `tools/balance_matrix.py`.

## Limites connues

- `--verify-data` signale 402 entrées `HISTORY:*` exclues de l'étude, 3 textures
  sans sprite (identifiants 0/8 et icône de carburant) et 1 animation sans sprite.
- Les chemins d'assets référencés par les données conservent les noms de dossiers
  existants (`DefineSprite_*`) tant que les images héritées ne sont pas remplacées.
- Les 146 chaînes EN/RU de `Data/texts.json` sont conservées telles quelles pour
  la stabilité des rendus. Les types de ressources (`res_R`, `res_G`, `res_B`,
  etc.) restent les identifiants de règles utilisés par le code de jeu.
- Aucun asset n'est dupliqué dans `Data/` ; `assets/` reste la source unique.
