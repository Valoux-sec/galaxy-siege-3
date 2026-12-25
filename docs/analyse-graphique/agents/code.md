# Analyse du code — Galaxy Siege: Reborn

Date : 24 décembre 2026. Périmètre : `scripts/**/*.gd`, `scenes/*.tscn`, `project.godot`, `scripts/autoload/router.gd`. Données complètes : `docs/analyse-graphique/agents/code.json`.

## Constats clés

- **178 scripts `.gd`** dans **18 dossiers**, **93 207 lignes** au total.
- **Production : 160 fichiers, 61 169 lignes (65,6 %)** ; **tests et outils : 18 fichiers, 32 038 lignes (34,4 %)** (14 `*_tests.gd` + `balance_simulation.gd`, `level_audit.gd`, `screen_layout_audit.gd`, `farm_bench.gd`).
- **21 scènes `.tscn`** : 18 scènes de route, plus `main.tscn` (entrée), `fuel_preview_capture.tscn` et `game_win_panel.tscn`.
- **78 `class_name`**, **290 références explicites** `preload`/`load("res://*.gd")`, **528 couples fichier→fichier** et **3 761 occurrences** de classes dans le code (hors commentaires et chaînes).
- **18 routes** dans `Router.ROUTES` ; `render` n'a aucun appel statique `Router.goto("render")` (chargée directement par `main.gd` via `load("res://scenes/render.tscn")`).
- Routes les plus appelées (occurrences statiques, tests compris) : `game` 19, `map` 13, `hangar` 11, `main_menu` 10, `loading` 5, `language_select` 4, `farm`/`modules`/`settings` 3. Appelants de `game` : `game` 11, `farm` 2, `hangar` 2, `progression` 2, `main` 2.

### Dossiers (lignes totales / production / tests)

| Dossier | Fichiers | Lignes | Prod | Tests | Plus gros fichier |
| --- | ---: | ---: | ---: | ---: | --- |
| `scripts/game` | 58 | 35 336 | 23 355 | 11 981 | `game_tests.gd` (7 675) |
| `scripts/menu` | 33 | 13 091 | 6 480 | 6 611 | `menu_tests.gd` (6 367) |
| `scripts/hangar` | 10 | 11 003 | 7 545 | 3 458 | `hangar_interaction_tests.gd` (3 458) |
| `scripts/progression` | 11 | 6 313 | 2 525 | 3 788 | `progress_tests.gd` (2 256) |
| `scripts/ship` | 7 | 5 553 | 3 952 | 1 601 | `ship_state.gd` (2 442) |
| `scripts/shop` | 5 | 3 423 | 3 423 | 0 | `shop_overlay.gd` (2 011) |
| `scripts/farm` | 3 | 3 091 | 803 | 2 288 | `farm_tests.gd` (1 258) |
| `scripts/viewer` | 8 | 2 586 | 2 211 | 375 | `scene_view.gd` (734) |
| `scripts/autoload` | 6 | 2 343 | 2 343 | 0 | `audio.gd` (684) |
| `scripts/generators` | 5 | 2 141 | 2 141 | 0 | `texture_generator.gd` (754) |
| `scripts/craft` | 5 | 1 661 | 1 661 | 0 | `craft_overlay.gd` (933) |
| `scripts/ui` | 9 | 1 442 | 1 285 | 157 | `safe_area_screen.gd` (253) |
| `scripts/settings` | 5 | 1 192 | 1 192 | 0 | `settings_overlay.gd` (574) |
| `scripts/ux` | 7 | 1 164 | 1 164 | 0 | `tutorial_overlay.gd` (538) |
| `scripts/audit` | 2 | 1 096 | 0 | 1 096 | `balance_simulation.gd` (580) |
| `scripts/audio` | 2 | 956 | 273 | 683 | `audio_tests.gd` (683) |
| `scripts` (racine) | 1 | 749 | 749 | 0 | `main.gd` (749) |
| `scripts/render` | 1 | 67 | 67 | 0 | `render_all.gd` (67) |

### Autoloads (7)

| Autoload | Fichier | Lignes | Références (prod) | Dossiers clients |
| --- | --- | ---: | ---: | ---: |
| `App` | `scripts/autoload/app.gd` | 593 | 616 | 17 |
| `Audio` | `scripts/autoload/audio.gd` | 684 | 397 | 10 |
| `DataStore` | `scripts/autoload/data_store.gd` | 401 | 370 | 15 |
| `Router` | `scripts/autoload/router.gd` | 251 | 289 | 11 |
| `Localizer` | `scripts/autoload/localizer.gd` | 129 | 131 | 10 |
| `UxState` | `scripts/ux/ux_state.gd` | 184 | 99 | 5 |
| `GeneratorAssets` | `scripts/autoload/generator_assets.gd` | 285 | 55 | 3 |

### Plus gros fichiers de production

`hangar_overlay.gd` 3 281 · `game_view.gd` 3 147 · `ship_state.gd` 2 442 · `game_screen.gd` 2 238 · `shop_overlay.gd` 2 011 · `hangar_assets.gd` 1 998 · `game_renderer.gd` 1 246 · `boss_controller.gd` 1 094 · `game_win_skin.gd` 1 021 · `enemy_level_config.gd` 944 · `craft_overlay.gd` 933 · `game_controller.gd` 910.

## Graphe de dépendances

**Méthode** (analyse statique Python, reproductible sur les sources) :

1. références explicites `preload("res://…gd")` et `load("res://…gd")` (290 occurrences) ;
2. identifiants des 78 `class_name` cherchés dans le code après retrait des commentaires et des chaînes (528 couples, 3 761 occurrences) ;
3. noms des 7 autoloads cherchés de la même façon, agrégés vers un nœud `autoload:<Nom>`.

Chaque arête est orientée `source → cible` et pondérée par le nombre d'occurrences ; les cibles sont un dossier `scripts/<domaine>` ou un autoload. `dependencyEdges` dans `code.json` **exclut les tests** (134 arêtes) ; `allDependencyEdges` les inclut (163 arêtes).

**Arêtes de production les plus fortes** : `game → hangar` 150 (surtout `HangarAssets` : `game_view` 66, `game_renderer` 46, `game_hud_skin` 13, `environment_controller` 7), `game → ship` 102, `hangar → ship` 87, `menu → ship` 64, `game → generators` 63, `shop → ship` 52, `menu → hangar` 28, `progression → ship` 26, `craft → ship` 24, `progression → hangar` 18, `game → progression` 18, `ship → progression` 18. Côté autoloads : `menu → App` 85, `menu → DataStore` 50, `generators → GeneratorAssets` 50, `hangar → Audio` 45, `menu → Audio` 39, `game → Audio` 32, `settings → Audio` 31.

**Cycles de production (2-cycles)** : `game ↔ hangar` (150 / 2), `progression ↔ ship` (26 / 18), `menu ↔ ui` (10 / 1), `hangar ↔ ux` (7 / 2), `hangar ↔ ui` (4 / 5), `hangar ↔ menu` (1 / 28), `hangar ↔ progression` (1 / 18), `hangar ↔ viewer` (1 / 15), `progression ↔ viewer` (1 / 3). Huit dossiers forment une seule composante fortement connexe : `game`, `hangar`, `menu`, `progression`, `ship`, `ui`, `ux`, `viewer`.

**Limites** : analyse lexicale statique. Elle ne voit pas les `load("res://scenes/…")` de scènes, les liaisons par signaux/`Callable`, les appels par nom (`call("setup")`), les routes passées par variable, ni les chaînes de données ; elle peut compter un identifiant de classe homonyme d'une variable locale (rare ici) et agrège au dossier, ce qui masque les cycles fichier→fichier. Les scènes référencent leurs scripts via `ext_resource` : ce lien figure dans `scenes[]` mais pas dans `dependencyEdges`.

## Points forts et risques

**Points forts**

- Découpage par domaine clair (jeu, hangar, menu, progression, vaisseau, boutique, atelier, UI, UX, générateurs).
- Modèles isolés et testables (`ShipState`, `MapModel`, `ProgressRules`, `ShipStats`, `GameState`) ; motifs d'écran en 3 fichiers géométrie / skin / overlay.
- Services globaux centralisés par 7 autoloads, avec `Router` transactionnel et `DataStore` validateur.
- Effort de test élevé : 34,4 % des lignes, 14 suites `*_tests.gd` + 4 outils d'audit/bench.

**Risques**

- Fort couplage `game → hangar` : le jeu dépend de `HangarAssets` (150 références) ; le dossier `hangar` devient une dépendance transverse.
- Fichiers massifs : `hangar_overlay.gd` (3 281), `game_view.gd` (3 147), `ship_state.gd` (2 442), `game_screen.gd` (2 238).
- Une composante fortement connexe de 8 dossiers et 9 cycles croisés rendent les changements transverses risqués.
- `App` est référencé 616 fois dans 17 dossiers (mode test, drapeaux CLI, chemins) : point de passage unique très sollicité.
- Les appels `Router.goto("…")` en chaîne ne sont pas vérifiés par le compilateur ; une route mal orthographiée n'échoue qu'à l'exécution.

## 5 idées de graphiques

1. **Treemap des 18 dossiers** : surface = lignes de production, liseré = part de tests ; met en avant `game`, `menu`, `hangar`.
2. **Diagramme de flux des routes** : appelants → 18 routes, épaisseur = occurrences ; montre `game`, `map`, `hangar` et `main_menu` comme hubs.
3. **Graphe orienté dossiers + autoloads** : épaisseur = occurrences, flèches rouges pour les cycles ; met en évidence `game → hangar` et la composante de 8 dossiers.
4. **Barres comparées production / tests** pour les 12 plus gros fichiers.
5. **Matrice dossiers × 7 autoloads** (heatmap des occurrences) : montre la domination de `App`, `DataStore`, `Audio` et `Router`.
