# Étape 1 — Projet Godot 4 et viewer de référence

> Journal historique. Les commandes ci-dessous utilisent `$GODOT` ; définissez-le
> avec `GODOT="${GODOT:-godot}"` ou le chemin complet du binaire console.

Statut : **terminée et exécutable**. Le projet démarre dans Godot 4.7.2, charge
les 12 JSON, affiche les 11 scènes à leur géométrie d'origine et produit des
rendus 820 × 480 comparables automatiquement aux captures du viewer HTML.

Aucune logique de gameplay, aucune sauvegarde, aucun export n'est inclus dans
cette étape.

## Lancement

```bash
# Viewer interactif (fenêtre 1280 x 720, scène 820 x 480)
"$GODOT" --path .

# Vérification stricte des 12 JSON (code de sortie 0/1)
"$GODOT" --headless --path . -- --verify-data

# Rendu des 11 scènes en PNG 820 x 480
"$GODOT" --path . -- --render-all=docs/renders/godot

# Capture de l'interface complète (preuve de démarrage)
"$GODOT" --path . -- --capture-ui=docs/renders/viewer-ui.png --scene=hangar
```

Le binaire Godot portable peut être placé dans `tools/godot/` (non versionné,
`.gitignore`) ou désigné par `$GODOT`. Le projet s'ouvre aussi avec une
installation Godot 4.x standard.

## Architecture

```text
project.godot                 viewport de référence 820 x 480, autoloads, GL Compatibility
scenes/
  main.tscn                   point d'entrée + ScreenHost
  viewer.tscn                 écran du viewer (UI construite par script)
  render.tscn                 écran CLI de rendu
scripts/
  autoload/app.gd             constantes, chemins, arguments CLI
  autoload/data_store.gd      chargement + validation des 12 JSON, accès lecture seule
  autoload/router.gd          routes -> PackedScene, historique, signaux
  main.gd                     modes verify / render / viewer + capture UI
  viewer/scene_view.gd        dessin récursif d'une scène (Control 820 x 480)
  viewer/viewer_ui.gd         sélection des scènes, état des données
  render/render_all.gd        SubViewport 820 x 480 -> PNG
tools/
  control_viewer.html         viewer HTML de référence (+ mode ?render=1)
  capture_references.py       Edge/Chrome headless -> docs/renders/reference
  compare_renders.py          diff pixel par pixel + rapport JSON
apk-work/.gdignore            empêche l'import des 1 400 assets extraits
tools/.gdignore               exclut les outils du scan Godot
```

### Autoloads

- **App** : `STAGE_SIZE = 820 × 480`, chemins `res://Data` et
  `res://apk-work/decompiled/sprites`, version, options CLI (`--verify-data`,
  `--render-all`, `--scene`, `--capture-ui`).
- **DataStore** : charge les 12 fichiers, vérifie les compteurs du manifeste,
  les références `libReference`, les animations sans sprite, expose
  `get_scene`, `get_object`, `get_texture`, `get_text`, `get_module`, `counts`.
  Les écarts connus sont des **warnings**, pas des erreurs.
- **Router** : `viewer` et `render`, instanciation dans `ScreenHost`, historique,
  signaux `route_changed` / `route_failed`.

### Rendu

`SceneView` applique les règles vérifiées dans `MSprite.as` / `MFillSprite.as` :

- quad `[-1,1]`, position centrée sur le nœud, décalage `-mid` ;
- taille **naturelle** de la frame PNG (pas d'étirement au rectangle greest) ;
- `MFillSprite` : tuiles `x_repeat × y_repeat` sur la surface ;
- transformation `x, y, r, scaleX, scaleY, alpha, visible` ; `scale` ignoré
  (redondant) ;
- `libReference` : dessin des enfants de l'objet, avec garde anti-cycle ;
- `fader` ignoré ;
- textes non rendus (police bitmap + contenu dynamique), tuiles et assemblages
  runtime absents.

## Tests réalisés

| Test | Commande | Résultat |
| --- | --- | --- |
| Import Godot | `--headless --import` | OK, 38 ressources importées |
| Chargement JSON | `--headless -- --verify-data` | **OK**, 12/12 fichiers, 0 erreur |
| Rendu des scènes | `--render-all` | **11/11**, PNG 820 × 480, 0 erreur de script |
| Références HTML | `capture_references.py` | **11/11**, PNG 820 × 480 |
| Comparaison | `compare_renders.py` | **11/11 OK** (4 zones portrait exclues, `raw` conservé) |
| Démarrage UI | `--capture-ui` | **OK**, 1280 × 720, route `viewer` |

Compteurs chargés : 11 scènes, 127 objets, 205 textures (202 liées),
289 symboles, 62 sons, 2 polices, 17 modules, 143 textes EN + 143 RU (FR ajouté ensuite par la reconstruction),
0 `libReference` non résolue.

### Comparaison pixel

Seuils : écart moyen ≤ 2,0 / 255 et ≤ 1,5 % de pixels à plus de 16 niveaux
d'écart. Résultats (`docs/renders/compare/report.json`) :

| Scène | Écart moyen | > 16 | Scène | Écart moyen | > 16 |
| --- | ---: | ---: | --- | ---: | ---: |
| hangar | 0,414 | 0,40 % | mainMenu | 0,113 | 0,31 % |
| mapScene | 0,422 | 0,09 % | winroom | 0,146 | 0,17 % |
| trophyRoom | 0,343 | 0,33 % | details | 0,494 | 0,34 % |
| shop | 0,390 | 0,48 % | recordsRoom | 0,192 | 0,32 % |
| settings | 0,367 | 0,28 % | craft | 0,365 | 0,66 % |
| level1 | 0,302 | 0,36 % | | | |

Les écarts restants sont des franges d'anticrénelage et de filtrage, pas des
décalages de position ou de texture.

## Problèmes restants (non bloquants)

- **Viewer statique** : vaisseau, modules du port, tuiles de carte, textes et
  animations construits au runtime ne sont pas dessinés. `MTileGrid` n'est pas
  rendu (la carte de `level1` est vide dans les données).
- **Assets hors build** : les PNG sont lus par chemin absolu depuis
  `apk-work/` (ignoré par Godot). L'étape 8 devra les empaqueter ou les copier
  dans un dossier importable.
- **Textures sans sprite** : 3 (dont `InG_resur_ fuel`, utilisée par une
  animation) ; avertissement explicite.
- **RNG AS3 non validé** : les stats de modules au-delà du niveau 1 et les
  cartes restent calculées (variantes A/B). Le viewer et les données ne bloquent
  pas : les valeurs de niveau 1 sont certaines. Validation à faire via captures
  de l'original (hangar, module niveau 3-5, carte connue).
- **Achats intégrés exclus** : les modules premium restent documentés sans
  mode d'acquisition.
- **Pas de tests d'interaction UI** : seuls le rendu CLI, la capture et le
  démarrage sont vérifiés ; les clics sur les 11 boutons ne sont pas testés
  automatiquement.
- **Pas de projet d'export** : presets Windows/Android à créer à l'étape 8.

## Fichiers touchés

Créés : `project.godot`, `icon.svg`, `.gitignore`, `scenes/*.tscn`,
`scripts/autoload/*.gd`, `scripts/main.gd`, `scripts/viewer/*.gd`,
`scripts/render/render_all.gd`, `tools/compare_renders.py`,
`tools/capture_references.py`, `docs/STEP1.md`, `apk-work/.gdignore`,
`tools/.gdignore`, `docs/renders/reference/*`, `docs/renders/godot/*`,
`docs/renders/compare/report.json`, `docs/renders/viewer-ui.png`.

Modifiés : `tools/control_viewer.html` (mode `?render=1`, suppression des
ancrages de texte), `Data/control/index.html` (recopie générée),
`Data/manifest.json` (empreinte du viewer).

## Prochaine étape

**Étape 2 — générateurs de textures** (armes, modules, aliens), avec
comparaison de silhouettes/palettes sur 10 à 20 seeds. Ne pas démarrer avant
validation explicite de cette étape 1.
