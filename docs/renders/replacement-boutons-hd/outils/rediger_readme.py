"""Écrit le README du dossier docs/renders/replacement-boutons-hd."""
from __future__ import annotations

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[4]
WORK = ROOT / "build" / "buttons-hd-plan"
DOCS = ROOT / "docs" / "renders" / "replacement-boutons-hd"
OLD = json.loads((ROOT / "assets" / "sprites" / "hd_buttons" / "manifest.json").read_text(encoding="utf-8"))
NEW = json.loads((WORK / "apres_assets" / "manifest.json").read_text(encoding="utf-8"))
MODULE_METRICS = json.loads((DOCS / "mesures-modules.json").read_text(encoding="utf-8"))

old2 = OLD["records"][0]
new2 = NEW["records"][0]
example_before = (
    '{\n'
    f'  "textureId": {old2["textureId"]}, "name": "{old2["name"]}", "dir": "{old2["dir"]}", "frame": {old2["frame"]},\n'
    f'  "source": "{old2["source"]}",\n'
    f'  "sourceSize": {json.dumps(old2["sourceSize"])}, "output": "{old2["output"]}",\n'
    f'  "outputSize": {json.dumps(old2["outputSize"])}, "scale": {old2["scale"]},\n'
    f'  "sha256": "{old2["sha256"][:12]}…"\n'
    '}'
)
example_after = (
    '{\n'
    f'  "textureId": {new2["textureId"]}, "name": "{new2["name"]}", "dir": "{new2["dir"]}", "frame": {new2["frame"]},\n'
    f'  "source": "{new2["source"]}",\n'
    f'  "sourceSize": {json.dumps(new2["sourceSize"])}, "output": "{new2["output"]}",\n'
    f'  "outputSize": {json.dumps(new2["outputSize"])}, "scale": {new2["scale"]},\n'
    f'  "sha256": "{new2["sha256"][:12]}…"\n'
    '}'
)

template = r"""# Boutons HD hérités — inventaire, usages et préparation du remplacement

Date : 23 décembre 2026. Statut : **préparation terminée, aucun asset modifié**.

Ce dossier prépare le remplacement des 53 PNG de boutons HD et de leur manifeste
(`assets/sprites/hd_buttons/`). Il ne modifie pas encore les assets : les
captures « après » viennent d'un prototype original généré hors `assets/` et
rendu dans un projet miroir temporaire.

| Élément | Valeur |
| --- | --- |
| PNG hérités | 53 PNG dans 34 dossiers + `manifest.json` |
| Fichiers suivis | 54 (53 PNG + manifeste) ; 53 `.import` locaux, ignorés par Git |
| Poids des 53 PNG (actuel) | 4 746 218 octets |
| Poids des 53 PNG (prototype) | 708 669 octets (−4 037 549 o, −85,1 %) |
| Textures utilisées | 18 textures / 31 frames : 14 / 24 dans les 13 captures, 4 / 7 pour les modules 55/56/57 |
| Textures masquées | 10 textures / 16 frames (scènes ou menu, remplacées par du vectoriel) |
| Textures sans usage | 6 textures / 6 frames (aucune animation, aucun script, aucun appel `module_layers`) |
| Écrans changés | 8/13 en 820×480 ; labo complet `--render-modules` : lignes 55/56/57 |
| Générateur préparé | `tools/build_original_buttons.py` : `--out` (aperçu) ou `--apply` (remplacement validé) |

## 1. Manifeste actuel

`assets/sprites/hd_buttons/manifest.json` contient :

- `generator` : `tools/build_hd_buttons.py` (générateur hérité) ;
- `count` : `53` ; `textures` : `34` ;
- `records` : 53 objets à 10 clés : `textureId`, `name`, `dir`, `frame`,
  `source`, `sourceSize`, `output`, `outputSize`, `scale`, `sha256`.

Contrôles du 23 décembre 2026 : 53 dimensions et 53 `sha256` conformes aux PNG
sur disque, 53 sources distinctes, aucun PNG manquant ou en trop, 54 fichiers
suivis. Les 53 `.import` locaux sont ignorés par Git (`.gitignore`, `*.import`)
et régénérés par Godot ; ils ne font pas partie du remplacement.

Le manifeste n'est pas lu à l'exécution : `HangarAssets.hd_button_path()` calcule
le chemin depuis le dossier du sprite et le numéro de frame, et
`Data/textures.json` fournit `dir`, `frames` et la taille logique. Le manifeste
sert de métadonnées de génération, de provenance et de contrôle (sha256,
dimensions). Les lecteurs actuels sont `tools/build_hd_buttons.py` (liste des
`textureId`), `tools/square_ui_corners.py` (mise à jour de `sha256` et
`outputSize`), `tools/check_export_hygiene.py` (comptage des fichiers) et le
générateur proposé `tools/build_original_buttons.py` (validation en entrée).

## 2. Inventaire des fichiers

### 2.1 Les 34 textures

Taille logique = `sprite.size` de `Data/textures.json` ; taille HD = `outputSize`
du manifeste. Les octets sont ceux des PNG, avant et après le prototype.
« Utilisée (module) » = appelée par `HangarAssets.module_layers()` pour les
modules 55/56/57 ; « Masquée » = présente dans une scène ou le menu, mais
masquée par l'écran ; « Inutilisée » = aucune animation, aucune référence de
script et aucun appel `module_layers()`.

| ID | Nom | Dossier | Frames | Logique | HD | Échelle | Octets avant | Octets après | Statut | Écrans |
| ---: | --- | --- | ---: | --- | --- | ---: | ---: | ---: | --- | --- |
@@TABLE_TEXTURES@@

### 2.2 Les 53 PNG

Chemin commun : `assets/sprites/hd_buttons/`. Les empreintes complètes sont dans
`inventaire.json` ; le tableau donne les 12 premiers caractères avant → après.

| N° | PNG | ID | F. | Logique | HD | Éch. | Avant (o) | Après (o) | SHA-256 avant → après |
| ---: | --- | ---: | ---: | --- | --- | ---: | ---: | ---: | --- |
@@TABLE_PNG@@

Total : **4 746 218 octets avant**, **708 669 octets après** (prototype),
soit une baisse de 4 037 549 octets (−85,1 %). Les 53 chemins, les 53 nombres
de frames et les 53 dimensions de sortie sont identiques.

## 3. Usages

Méthode : croisement des 34 `textureId` avec les animations de
`Data/scenes.json`, les constantes et appels des scripts (dont
`HangarAssets.module_layers()`), les listes de masquage des écrans, puis
contrôle par comparaison pixel à pixel des 13 rendus `--render-screens` et du
rendu complet `--render-modules` avant/après.

### 3.1 Textures visibles dans les 13 captures (14 textures, 24 frames)

| ID | Nom | Frames | Écrans | Accès code / scène | Rôle |
| ---: | --- | --- | --- | --- | --- |
| 2 | `Pic_arrow_btn` | f1 | `trophies` | `Data/scenes.json` : `trophyRoom/scrollLeft` (miroir `scaleX=-1`) et `scrollRight` ; `records_screen.gd` masque `waiter` | Défilement des trophées |
| 4 | `Pic_close_btn` | f1, f2 | `shop`, `trophies`, `records`, `winroom` | `shop_screen.gd` (`CLOSE_ANIMATION = 4`, f1) ; scènes `close` anim 4 frame 3, ramenée à la dernière frame (f2) | Fermer |
| 7 | `Pic_fx_btn` | f1–f4 | `settings` | `settings_geometry.gd` (`FX_TEXTURE`) ; `AudioCatalog.volume_frame` | Effets : coupé + 3 volumes |
| 9 | `Pic_mus_btn` | f1–f4 | `settings` | `settings_geometry.gd` (`MUSIC_TEXTURE`) ; `AudioCatalog.volume_frame` | Musique : coupé + 3 volumes |
| 11 | `Pic_replay_btn` | f1 | `settings` | `settings_geometry.gd` (`RESET_TEXTURE`) ; `settings_skin.gd` | Réinitialiser (corbeille) |
| 100 | `Btn_back` | f1 (f2 non sélectionnée) | `map`, `craft`, `details` | `map_geometry.gd` (`CANCEL_TEXTURE`), `details_geometry.gd` (`BACK_TEXTURE`), scène `craft` | Retour / annuler |
| 105 | `Btn_view` | f1 (f2 non sélectionnée) | `map` | `map_geometry.gd` (`INFO_TEXTURE`) ; `map_skin.gd` | Info |
| 144 | `Pic_ok_btn` | f1 (f2 non sélectionnée) | `map`, `craft` | `map_geometry.gd` (`OK_TEXTURE`) ; scène `craft` | Valider |
| 145 | `UI_cryG` | f1 | `craft` | `Data/scenes.json` : `craft` anim 145 | Cristaux bleus |
| 146 | `UI_cryR` | f1 | `craft` | `Data/scenes.json` : `craft` anim 146 | Cristaux rouges |
| 147 | `UI_cryY` | f1 | `craft` | `Data/scenes.json` : `craft` anim 147 | Cristaux jaunes |
| 174 | `Pic_contBtn` | f1 | `settings` | `settings_geometry.gd` (`CONT_TEXTURE`) | Continuer |
| 175 | `Pic_homeBtn` | f1 | `settings` | `settings_geometry.gd` (`HOME_TEXTURE`) | Accueil |
| 203 | `Pic_add` | f1 | `shop`, `craft` | `shop_screen.gd` (`CRYSTAL_PLUS_ANIMATION = 203`) ; `craft` anim 203 (3 nœuds) ; masqué dans `hangar` | « + » de cristaux |

Les frames 2 de 100, 105 et 144 ne sont pas choisies par le code actuel ; elles
sont remplacées pour garder les mêmes fichiers et la même compatibilité.

### 3.2 Textures des modules 55/56/57 (4 textures, 7 frames)

| ID | Nom | Frames | Écrans / états* | Accès code | Rôle |
| ---: | --- | --- | --- | --- | --- |
| 154 | `Module_btn_c` | f1 | `modules` (grille complète), `hangar`, `craft`, `shop`, `game`, `winroom` | `HangarAssets.module_layers()` (`hangar_assets.gd:1276-1283`) : `texture(154, 0)` pour les types 55, 56 et 57 ; `texture()` → `hd_button_texture()` (`hangar_assets.gd:622`) | Châssis des trois modules |
| 155 | `Module_btn_nuke` | f1 (f2 non sélectionnée) | idem | `texture(155, 0)` dans la branche 55, 56, 57 | Bouton du module 55 (ATOMIC BOMB, clé NUKE) |
| 158 | `Module_btn_heal` | f1 (f2 non sélectionnée) | idem | `texture(158, 0)` pour le type 56 | Bouton du module 56 (REPAIR MODULE, clé HEAL) |
| 160 | `Module_btn_call` | f1 (f2 non sélectionnée) | idem | `texture(160, 0)` pour le type 57 | Bouton du module 57 (SUPPORT CALL, clé CALL) |

\* `modules` : rendu `--render-modules` (grille complète, toujours présent).
`hangar` (`hangar_overlay.gd:1139-1140`), `craft` (`craft_skin.gd:81`), `shop`
(`shop_skin.gd:803` via `shop_overlay.gd`), `game` (`game_renderer.gd:255,310`,
`game_view.gd:3133`) et `winroom` (`game_win_skin.gd:195`) peuvent afficher ces
modules si un module 55/56/57 est présent ou sélectionné ; les états par défaut
des 13 captures 820×480 n'en contiennent aucun, d'où 0 pixel changé sur
`hangar`, `game` et le rendu `modules` 820×480. Le labo complet et la capture
ciblée (§5.2 et §5.3) les couvrent.

Les frames 2 de 155, 158 et 160 sont des variantes de survol conservées pour la
compatibilité ; le code actuel passe toujours la frame 0 (`frame 1`).

### 3.3 Textures masquées (10 textures, 16 frames)

| ID | Nom | Frames | Masquage | Preuve |
| ---: | --- | ---: | --- | --- |
| 3 | `Pic_button` | 2 | `shop` : `restoreBtn` dans `HIDDEN_BASE_NAMES` (`shop_geometry.gd`) ; `records` : animation 3 masquée (`GPLAY_ANIMATION`, `records_screen.gd`) | Aucun pixel changé hors croix de records et « + » de shop |
| 18 | `Pic_trophy_btn` | 1 | `mainMenu` : `HIDDEN_ANIMATIONS` (`main_menu_geometry.gd`) ; bouton redessiné en vectoriel | `main_menu` : 0 pixel changé |
| 101 | `Btn_launch` | 2 | `hangar` : `HIDDEN_BASE_ANIMATIONS` (`hangar_screen.gd`) | `hangar` : 0 pixel changé |
| 102 | `Btn_map` | 2 | `hangar` : animation 102 et nœud `mapBtn` masqués | `hangar` : 0 pixel changé |
| 103 | `Btn_settings` | 2 | `hangar` : animation 103 masquée | `hangar` : 0 pixel changé |
| 104 | `Btn_shop` | 2 | `hangar` : animation 104 masquée | `hangar` : 0 pixel changé |
| 143 | `Btn_craft` | 2 | `hangar` : nœud parent `labBtn` masqué | `hangar` : 0 pixel changé |
| 171 | `UI_playBtn` | 1 | `mainMenu` : `HIDDEN_ANIMATIONS` ; bouton redessiné en vectoriel | `main_menu` : 0 pixel changé |
| 172 | `UI_m_settings` | 1 | `mainMenu` : `HIDDEN_ANIMATIONS` ; bouton redessiné en vectoriel | `main_menu` : 0 pixel changé |
| 173 | `UI_mm_info` | 1 | `mainMenu` : nœud `moreGames` masqué (`MOREGAMES_ANIMATION`) | `main_menu` : 0 pixel changé |

### 3.4 Textures sans usage (6 textures, 6 frames)

| ID | Nom | Frames | Logique → HD |
| ---: | --- | ---: | --- |
| 17 | `UI_resume` | 1 | 207×207 → 828×828 |
| 22 | `Pic_play_btn` | 1 | 124×124 → 992×992 |
| 24 | `Pic_scores_btn` | 1 | 62×62 → 496×496 |
| 71 | `UI_menuBtn` | 1 | 42×42 → 336×336 |
| 161 | `Pic_btn_lvl2` | 1 | 31×15 → 248×120 |
| 162 | `Pic_btn_lvl` | 1 | 15×15 → 120×120 |

Aucune de ces 6 textures n'apparaît dans `Data/scenes.json`, n'est référencée
par un script ou par `HangarAssets.module_layers()` ; seule leur entrée
`Data/textures.json` subsiste. `HangarAssets.is_button_art()` reconnaît
exactement les 34 dossiers du manifeste : il n'y a pas de bouton HD hors
manifeste.

### 3.5 Écrans

- **13 captures 820×480 — écrans changés (8)** : `settings` (7, 9, 11, 174,
  175), `map` (100, 105, 144), `craft` (100, 144, 145, 146, 147, 203),
  `trophies` (2, 4), `records` (4), `winroom` (4), `shop` (4, 203), `details`
  (100).
- **13 captures 820×480 — écrans identiques (5)** : `hangar`, `main_menu`,
  `game`, `modules`, `farm` (0 pixel d'écart > 16). Pour `hangar` et
  `main_menu`, les boutons sont vectoriels ou masqués §3.3 ; pour `game`,
  `hangar` et `modules`, l'état par défaut n'affiche aucun module 55/56/57 (la
  fenêtre `modules` 820×480 ne montre que le haut de la grille).
- **Labo complet `--render-modules` (2000×1700)** : les lignes 55/56/57
  changent, avec @@MODULES_CHANGED@@ pixels modifiés sur @@MODULES_SIZE@@
  (soit @@MODULES_PCT@@ %, moyenne @@MODULES_MEAN@@, boîte @@MODULES_BBOX@@),
  tous dans ces trois lignes, aucun ailleurs.

@@TABLE_MODULES@@

Rapports `--render-modules` avant et après : `ok=true`, 20 types, 347 modules,
1 298 couches, aucun art manquant. `loading` et `language_select` ne
référencent aucun bouton HD.

## 4. Prototype et manifeste proposé

### 4.1 Art original

Le prototype est généré par `tools/build_original_buttons.py` (PIL, suréchantillonnage
4×, aucune image source décompilée). Style : panneaux sombres à coins vifs
(`#0f1b2b` → `#080f1a`), bordure d'accent (sarcelle, or, rouge, vert, bleu, ambre,
acier), liseré supérieur clair, icône vectorielle géométrique claire. Les
cristaux 145–147, les étoiles 161–162 et le « + » 203 restent sur fond
transparent. Les variantes de frames sont conservées :

- 3 (`Pic_button`) : barre verte (f1) / ambre (f2) ;
- 4 (`Pic_close_btn`) : croix rouge (f1) / or (f2) ;
- 7 et 9 : coupé (f1) puis 1, 2 et 3 ondes (f2–f4) ;
- 100 : rouge (f1) / or (f2) ; 105 : bleu (f1) / ambre (f2) ; 144 : vert (f1) /
  ambre (f2) ; 155 : rouge (f1) / or (f2) ; 158 : vert (f1) / ambre (f2) ;
  160 : bleu (f1) / ambre (f2) ;
- 101–104, 155, 158 et 160 : frame 2 en survol (fond et bordure plus clairs) —
  154 n'a qu'une seule frame.

Deux modes explicites, aucune écriture par défaut :

```bash
# Aperçu hors assets/ (recommandé pour valider l'art)
python tools/build_original_buttons.py --out build/buttons-hd-plan/apres_assets

# Remplacement réel dans assets/sprites/hd_buttons/, après validation
python tools/build_original_buttons.py --apply
```

Sans `--out` ni `--apply`, le script s'arrête avec une erreur d'usage (code 2).
Avant toute écriture, il contrôle le manifeste source contre
`Data/textures.json` : 53 enregistrements, 34 textures, unicité
`(textureId, frame)` et des sorties, dossiers, frames, tailles et `outputSize`.
Il génère et vérifie les 53 PNG dans un dossier temporaire, puis les recopie
dans la cible via des fichiers `.tmp` remplacés un par un (manifeste en
dernier) ; `--apply` ne touche pas aux `.import`. Une erreur de validation ou
de génération laisse la cible inchangée.

### 4.2 Manifeste proposé

Le manifeste d'essai est dans `manifest-propose.json`. Il garde les clés
existantes et ajoute `origin: "original"` ; chaque enregistrement garde ses
10 clés, avec `output`, `outputSize`, `scale`, `sourceSize`, `dir`, `frame`,
`textureId` et `name` inchangés. Seuls `source` (nom du générateur) et `sha256`
changent ; `generator` passe à `tools/build_original_buttons.py`.

Exemple (premier enregistrement) :

```json
// Avant
@@EXAMPLE_BEFORE@@

// Après (proposé)
@@EXAMPLE_AFTER@@
```

Conséquences : aucun changement dans `Data/textures.json`,
`Data/scenes.json`, `Data/ui/*.json`, `HangarAssets`, `SceneView` ni dans les
`.import`. Les 53 PNG et le manifeste sont les seuls fichiers de `assets/`
concernés. Le manifeste complet proposé est validé : 53 enregistrements,
34 textures, 53 `sha256` conformes, 53 dimensions conformes, mêmes sorties.

## 5. Captures avant et après

### 5.1 Méthode

Captures « avant » (assets actuels) et « après » (prototype), même machine,
même mode rendu figé. Les captures d'écran sont en 820×480 ; le labo des
modules est rendu en 2000×1700 (`--render-modules`).

```bash
# Avant, depuis le projet d'origine
"$GODOT" --path . --resolution 820x480 -- --render-screens=build/buttons-hd-plan/avant
"$GODOT" --path . --resolution 820x480 -- --render-modules=build/buttons-hd-plan/avant_modules

# Projet miroir temporaire dans %TEMP% (scripts/Data/scenes copiés, assets liés
# physiquement sauf hd_buttons remplacé par les 53 PNG de staging et le manifeste
# proposé ; .godot copié puis --headless --import), sans toucher assets/
SHADOW="$(python docs/renders/replacement-boutons-hd/outils/faire_projet_miroir.py)"
"$GODOT" --headless --path "$SHADOW" --import
# Les sorties du projet miroir doivent être des chemins absolus (sinon Godot
# écrit dans le projet miroir).
ROOT_POSIX="$(pwd -W)"   # exemple : M:/Projets/galaxy-siege-3
"$GODOT" --path "$SHADOW" --resolution 820x480 -- --render-screens="$ROOT_POSIX/build/buttons-hd-plan/apres"
"$GODOT" --path "$SHADOW" --resolution 820x480 -- --render-modules="$ROOT_POSIX/build/buttons-hd-plan/apres_modules"
```

Les deux rendus `--render-screens` retournent
`SCREENS_RENDER {"ok":true,"screens":13}` ; les deux rapports
`--render-modules` retournent `ok=true` avec 1 298 couches. Le projet miroir
temporaire a été supprimé après les captures. Les scripts de régénération des
mesures, montages et du README sont dans `outils/` (§5.3).

### 5.2 Mesures pixel à pixel

Pixels dont l'écart maximal par canal dépasse 16/255 sur les 820 × 480
(393 600 pixels) ; moyenne = écart absolu moyen par canal. Le JSON complet est
dans `mesures-ecrans.json`.

| Écran | Pixels changés | % écran | Moyenne | Boîte englobante (x0, y0, x1, y1) | État |
| --- | ---: | ---: | ---: | --- | --- |
@@TABLE_ECRANS@@

Sur `map`, 7 888 des 7 997 pixels changés sont dans les rectangles des trois
boutons ; 109 pixels isolés dans le fond animé (hors rectangles des boutons)
expliquent le reste, sans autre bouton en cause. Les 8 écrans changés
correspondent exactement aux usages §3.1 ; les 5 écrans identiques confirment
les masques §3.3 et l'absence de modules 55/56/57 dans les états par défaut.
Le labo complet est mesuré dans `mesures-modules.json` (tableau §3.5) : lignes
55, 56 et 57 uniquement, 0 pixel changé ailleurs.

### 5.3 Fichiers de captures et outils

- `avant/<ecran>.png` et `apres/<ecran>.png` : 8 paires 820×480 (`craft`,
  `details`, `map`, `records`, `settings`, `shop`, `trophies`, `winroom`).
- `avant/module-lab.png` et `apres/module-lab.png` : rendu complet
  `--render-modules` 2000×1700 (20 types × 20 niveaux).
- `avant/modules-55-57.png` et `apres/modules-55-57.png` : recadrage 392×212
  des lignes 55/56/57 (labels + niveaux N1–N3).
- `montages/<ecran>-avant-apres.jpg` : les 8 paires d'écrans côte à côte,
  étiquetées AVANT / APRÈS.
- `montages/modules-55-57-avant-apres.jpg` : recadrage modules 55/56/57 avant /
  après, agrandi ×2.
- `montages/planche-boutons-visibles.jpg` : 14 textures / 24 frames visibles
  dans les 13 captures.
- `montages/planche-boutons-modules.jpg` : 4 textures / 7 frames des modules
  55/56/57.
- `montages/planche-boutons-masques.jpg` : 10 textures / 16 frames masquées.
- `montages/planche-boutons-inutilises.jpg` : 6 textures / 6 frames sans usage.
- `montages/ecrans-inchanges.jpg` : les 5 écrans 820×480 à 0 pixel changé.
- `inventaire.json`, `manifest-propose.json`, `mesures-ecrans.json`,
  `mesures-modules.json` : données complètes (empreintes SHA-256 complètes,
  manifeste proposé, mesures).
- `outils/` : `faire_projet_miroir.py` (projet miroir temporaire),
  `mesurer_ecrans.py` (→ `build/buttons-hd-plan/mesures.json`),
  `assembler_livrables.py` (copies, planches, mesures modules, tableau) et
  `rediger_readme.py` (ce README).

## 6. Ordre de remplacement

1. **Valider le prototype** (art, planches, capture modules 55/56/57,
   manifeste). Si l'art change : relancer
   `python tools/build_original_buttons.py --out build/buttons-hd-plan/apres_assets`,
   refaire les captures §5.1, puis `outils/mesurer_ecrans.py`,
   `outils/assembler_livrables.py` et `outils/rediger_readme.py`. Vérifier que
   8 écrans sur 13 changent, 5 restent identiques et que les lignes 55/56/57 du
   labo complet changent. Aucun asset n'est encore touché.
2. **Appliquer les 53 PNG et le manifeste** dans un seul lot :
   `python tools/build_original_buttons.py --apply`. Le script valide d'abord
   le manifeste source contre `Data/textures.json`, génère et vérifie les
   53 PNG en dossier temporaire, puis remplace les fichiers via des `.tmp`
   (manifeste en dernier). Vérifier
   que seuls les 53 PNG et `assets/sprites/hd_buttons/manifest.json` changent
   dans `assets/`, que les 53 chemins, nombres de frames et dimensions restent
   identiques et que les 53 `sha256` correspondent, puis lancer
   `godot --headless --import` pour régénérer les `.import` et le cache.
3. **Désarmer l'ancien chemin** dans le même lot, avant toute exécution
   suivante :
   - retirer ou neutraliser `tools/build_hd_buttons.py` (il régénère les boutons
     hérités par Lanczos depuis `assets/sprites/decompiled/` et réécrirait le
     manifeste hérité) ;
   - retirer de `tools/square_ui_corners.py` la partie boutons
     (`BUTTON_MITER_CORNERS`, `ARROW_BUTTON`, `update_button_manifest` et la
     boucle associée) : ses boîtes de coins et son disque flèche sont calés sur
     l'ancien art et abîmeraient les nouveaux PNG. La partie sprites HD reste
     valable. `tools/build_hd_sprites.py` peut rester tel quel (il ignore les
     dossiers présents dans `hd_buttons/`).
4. **Mettre à jour la provenance et les documents** :
   - `tools/check_export_hygiene.py` : classer `assets/sprites/hd_buttons/`
     (53 PNG + manifeste) en original au lieu de `legacy`. Comptes attendus
     après remplacement : 1 193 fichiers, **298 originaux**, 73 sous licence,
     **822 hérités** (463 décompilés + 359 HD, 0 bouton HD), 0 inconnu ;
     `--strict` reste en exit 1 tant que les 822 fichiers hérités subsistent.
   - mettre à jour tous les documents qui citent encore 876 fichiers hérités
     ou les 53 boutons HD (recherche : `git grep -n "876"` et
     `git grep -n "hd_buttons"`) : en particulier `README.md` (racine,
     lignes 7 et 114), `docs/ASSET_REPLACEMENT_PLAN.md`,
     `docs/COMMERCIAL_READINESS.md`, `docs/ASSET-INVENTORY.md`,
     `docs/PERMISSION_REQUEST_MYPLAYYARD.md`, `docs/TECHNICAL.md` (§ coins
     vifs, § bilan des assets), `docs/renders/replacement/README.md`,
     `docs/audit/{ANDROID,ANOMALIES,LIMITATIONS,RESOURCES,STEP10-REGISTRY}.md`
     et les autres rapports qui reprennent ces totaux. `docs/TECHNICAL.md`
     doit préciser que `square_ui_corners.py` ne traite plus les boutons, nés à
     coins vifs.
   - instantané propre : `tools/check_docs.py` (la fonction
     `check_clean_snapshot` exige la chaîne `"876"` et 317 fichiers / 244
     originaux → passer à `"822"`, 371 fichiers, 298 originaux) ;
     `tools/prepare_clean_repo.py` (docstrings et modèle de note : 876 → 822,
     317 → 371, 298 originaux) ; `CLEAN-SNAPSHOT.md` s'il existe.
   - régénérer `docs/APP-WEIGHT-REPORT.md` et `docs/asset-weight-report.json`
     avec `python tools/asset_weight_report.py` (l'empreinte des sources et le
     poids changent : −4,04 Mo environ).
   - régénérer les rendus de référence concernés : `docs/renders/screens/`
     (`--render-screens`) et `docs/renders/progress/` (`--render-progress`),
     puis ajuster les raisons/plafonds de `Data/render_screens.json` et lancer
     les comparaisons. Régénérer aussi `docs/renders/modules/` avec
     `--render-modules` (lignes 55/56/57 modifiées, rapport `ok=true`). Les
     rendus `docs/renders/game/` ne changent pas pour l'état par défaut
     (`--render-game`, 0 pixel d'écart mesuré ici).
5. **Vérifier après application** :
   - `check_export_hygiene.py` (exit 0, comptes ci-dessus), `check_docs.py`,
     `check_counters.py`, `check_visual_guard.py`, `asset_weight_report.py` ;
   - suites ciblées des écrans et de la carte/atelier/progression utilisées aux
     lots précédents (`--verify-screens`, `--verify-map-nav`, `--verify-progress`,
     `--verify-farm`, `--verify-game`, `--verify-modules`) ;
   - rendus et comparaisons : `--render-screens` + `compare_renders.py`,
     `--render-progress`, `--render-modules` (contrôler les lignes 55/56/57 et
     le rapport), `--render-game` (baseline inchangée attendue pour l'état par
     défaut) ;
   - relire les planches et la capture ciblée `modules-55-57`.
6. **Retour arrière** : restaurer les 53 PNG et `manifest.json` depuis Git
   (`git restore assets/sprites/hd_buttons`), puis relancer l'import Godot.
   Aucun changement de `Data/` n'est nécessaire : les chemins, frames et
   tailles logiques n'ont pas changé.

## 7. Contrôles effectués pour cette préparation

| Contrôle | Résultat |
| --- | --- |
| Manifeste actuel | 53/53 `sha256` et 53/53 dimensions conformes ; 34 textures ; 53 `.import` locaux |
| Inventaire | 34 textures / 53 PNG : 18 utilisées (31 frames : 14/24 dans les captures + 4/7 modules 55/56/57), 10 masquées (16), 6 sans usage (6) |
| Staging `--out` | 53 PNG + manifeste ; 53/53 `sha256` et dimensions conformes ; même manifeste et mêmes PNG que la référence (708 669 o) |
| Validation du générateur | sans argument : code 2 ; manifeste réduit à 1 enregistrement : code 1, aucune sortie créée ; 53/34/unicité/dossiers/frames/tailles/sorties contrôlés |
| Rendu écrans avant | `SCREENS_RENDER {"ok":true,"screens":13}` |
| Rendu écrans après (miroir) | `SCREENS_RENDER {"ok":true,"screens":13}` ; 8 écrans changés, 5 identiques |
| Rendu modules avant/après | `ok=true` (20 types, 347 modules, 1 298 couches, 0 art manquant) ; 14 307 px changés dans les lignes 55/56/57, 0 ailleurs |
| Assets d'origine | `git status --short assets/sprites/hd_buttons` vide ; SHA-256 du manifeste inchangé (`3491240c2deff5ab…`) |
| Autres fichiers suivis | 88 fichiers déjà modifiés avant la tâche : inchangés ; aucun commit ni push |
| `python -m py_compile tools/build_original_buttons.py` | OK |
| `python tools/check_export_hygiene.py` | exit 0 avant remplacement : 244 originaux, 73 licences, 876 hérités (hd_buttons 54), 0 inconnu |
| `python tools/check_docs.py` | exit 0 : 15 suites, 5 099 contrôles, documentation cohérente |
| `python tools/check_counters.py` | exit 0 : 15 suites, 5 099 contrôles, 0 échec |
| `python tools/check_visual_guard.py` | exit 0 : garde-fou visuel, 11 scènes, 0 zone portrait bornée |

Les suites de jeu (`--verify-*`) et les rendus de référence n'ont pas été
relancés pour cette préparation : aucun code de jeu, aucune donnée et aucun
asset n'ont changé. `--apply` n'a pas été exécuté. Ils sont à exécuter après
l'application réelle (§6.5).

## 8. Limites

- Captures d'écran limitées au format 820×480 (bureau 16:9) ; pas de capture
  mobile 20:9, zone sûre, survol, appui ou focus.
- Les modules 55/56/57 sont prouvés visuellement par le labo complet
  `--render-modules` et son recadrage ; il n'y a pas de capture 820×480 d'un
  vaisseau équipé de ces modules dans le hangar, la boutique, l'atelier, le jeu
  ou l'écran de fin. Ces usages sont établis par les appels de
  `HangarAssets.module_layers()` et `texture()` dans le code.
- Les frames de volume 7/9 ne montrent qu'un état dans les captures ; les
  4 frames sont vérifiées sur les planches. Les frames 2 de 100, 105, 144, 155,
  158 et 160 ne sont pas sélectionnées par le code actuel.
- Les boutons masqués et sans usage ne sont pas visibles dans les captures
  d'écran ; ils sont contrôlés par les planches et par les 0 pixel d'écart des
  écrans `hangar` et `main_menu`.
- Le prototype est une proposition artistique : il doit être validé avant
  l'application. Aucun essai sur appareil Android réel ni session humaine jouée.
- Les captures « après » valident le rendu avec un projet miroir et les PNG de
  staging ; l'application réelle remplace les assets et doit refaire les rendus
  de référence (§6.4). Le mode `check_docs.py` de l'instantané propre n'a pas
  été exercé ici (pas de `CLEAN-SNAPSHOT.md` dans l'arbre courant) ; les valeurs
  à mettre à jour sont listées §6.4.
"""

metrics = MODULE_METRICS
bbox = metrics["bbox"]
text = template
text = text.replace("@@TABLE_TEXTURES@@", (WORK / "table_textures.md").read_text(encoding="utf-8").rstrip())
text = text.replace("@@TABLE_PNG@@", (WORK / "table_png.md").read_text(encoding="utf-8").rstrip())
text = text.replace("@@TABLE_ECRANS@@", (WORK / "table_ecrans.md").read_text(encoding="utf-8").rstrip())
text = text.replace("@@TABLE_MODULES@@", (WORK / "table_modules.md").read_text(encoding="utf-8").rstrip())
text = text.replace("@@EXAMPLE_BEFORE@@", example_before)
text = text.replace("@@EXAMPLE_AFTER@@", example_after)
text = text.replace("@@MODULES_CHANGED@@", f"{metrics['changedPixels']:,}".replace(",", " "))
text = text.replace("@@MODULES_SIZE@@", f"{metrics['render']['size'][0] * metrics['render']['size'][1]:,}".replace(",", " "))
text = text.replace("@@MODULES_PCT@@", f"{metrics['pctChanged']:.3f}".replace(".", ","))
text = text.replace("@@MODULES_MEAN@@", f"{metrics['meanAbs']:.4f}".replace(".", ","))
text = text.replace("@@MODULES_BBOX@@", "(" + ", ".join(str(v) for v in bbox) + ")")
(DOCS / "README.md").write_text(text + "\n", encoding="utf-8")
print("README écrit :", DOCS / "README.md", len(text), "caractères")
