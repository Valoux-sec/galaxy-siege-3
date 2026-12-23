# Remplacement des tuiles et décors spatiaux — 22 décembre 2026

> **Mise à jour du 23 décembre 2026** : les 53 PNG de boutons HD et leur
> manifeste sont remplacés par des créations originales à coins vifs
> (`tools/build_original_buttons.py`, `docs/renders/replacement-boutons-hd/`).
> Compteurs courants : 298 originaux, 73 sous licence, 822 hérités
> (463 décompilés, 359 HD), 0 inconnu. Le bilan ci-dessous reste celui du lot
> du 22 décembre 2026.

Premier lot de la Phase 5 (remplacement des PNG hérités de Galaxy Siege 3),
choisi parmi les éléments les plus visibles en jeu : les quatre atlas de
terrain (`Tiles_s1..s4`), les deux décors d'étoiles (`Space_StarB_pic`,
`Space_StarF_pic`) et les replis 1x des planètes de fond (`Space_p1..p3`).

## 1. Fichiers remplacés ou reclassés

| Texture | Fichiers | Sortie | Origine |
| --- | --- | --- | --- |
| `Tiles_s1` (26) | 2 PNG : `decompiled/` 509×128, `hd/` 2033×509 | `DefineSprite_655_Tiles_s1/1.png` | Procédurale originale (`tools/build_original_world_art.py`) |
| `Tiles_s2` (31) | 2 PNG : `decompiled/` 500×130, `hd/` 2000×517 | `DefineSprite_684_Tiles_s2/1.png` | Procédurale originale (motif plaques) |
| `Tiles_s3` (35) | 2 PNG : `decompiled/` 503×131, `hd/` 2012×523 | `DefineSprite_706_Tiles_s3/1.png` | Procédurale originale (motif nervures) |
| `Tiles_s4` (43) | 2 PNG : `decompiled/` 503×118, `hd/` 2010×469 | `DefineSprite_724_Tiles_s4/1.png` | Procédurale originale (motif alvéoles) |
| `Space_StarB_pic` (25) | 2 PNG : `decompiled/` 258×258, `hd/` 1548×1548 | `DefineSprite_626_Space_StarB_pic/1.png` | Procédurale originale (étoiles sur bleu pur) |
| `Space_StarF_pic` (27) | 2 PNG : `decompiled/` 250×246, `hd/` 1745×1721 | `DefineSprite_628_Space_StarF_pic/1.png` | Procédurale originale (frondaisons sans couture) |
| `Space_p1` (28) | 1 PNG `decompiled/` 182×119 | `DefineSprite_630_Space_p1/1.png` | Réduction Lanczos de la planète HD IA d'origine |
| `Space_p2` (29) | 1 PNG `decompiled/` 119×119 | `DefineSprite_632_Space_p2/1.png` | Réduction Lanczos de la planète HD IA d'origine |
| `Space_p3` (30) | 1 PNG `decompiled/` 122×119 | `DefineSprite_634_Space_p3/1.png` | Réduction Lanczos de la planète HD IA d'origine |

Les planètes HD `Space_p1..p3` étaient déjà des créations IA originales
(`docs/art-sources/space_p1..p3.jpg`, `tools/build_background_planets.py`)
mais `tools/check_export_hygiene.py` les classait encore héritées : elles sont
passées dans la liste blanche `ORIGINAL_HD_PREFIXES`. Le générateur écrit
aussi les replis 1x dans `decompiled/` (même cadrage, réduction Lanczos) pour
que le compteur d'héritage ne contienne plus ces trois PNG.

Bilan de provenance (`python tools/check_export_hygiene.py`) :
**244 originaux** (226 avant), **73 sous licence**, **876 hérités** (894
avant : 463 PNG décompilés, 359 PNG HD, 53 PNG de boutons HD +
`hd_buttons/manifest.json`), **0 provenance inconnue**, 1 193 fichiers au
total. Il reste **875 PNG hérités** (hors manifeste de boutons).

## 2. Générateurs et contraintes

```bash
python tools/build_original_world_art.py     # tuiles + étoiles (graines fixes)
python tools/build_background_planets.py     # planètes HD + replis 1x
```

- **Tuiles** : 16 variantes d'autotile (bits droite=1, haut=2, gauche=4,
  bas=8) dessinées par masques analytiques : base arrondie [7, 57] rayon 8 px,
  bosses en ellipse sur les côtés ouverts (1, 2, 4, 8 et coins 3, 6, 9, 12),
  bandes ondulées (5, 10), monticule/lobes (7, 11, 13, 14) et silhouette
  pleine symétrique (0, 15). Les 4 atlas gardent exactement les dimensions,
  le rognage (`TERRAIN_ATLAS_CROPS`) et la grille 8 × 2 de 64 px logiques
  (50 px de case + débord) : zoom 4 pour `hd/`, zoom 1 pour `decompiled/`.
  Chaque motif (circuit, plaques, nervures, alvéoles) est périodique sur
  64 px. En jeu, `GameView._variation_atlas` convertit l'atlas en luminance
  neutre puis applique la teinte du secteur : seules luminance et alpha
  comptent.
- **`Space_StarB_pic`** : fond bleu pur (0, 0, 255, 255) et 100 étoiles
  blanches enroulées aux bords (plus 5 étoiles à croix). Le pixel (0, 0) reste
  bleu pur pour `_test_space_tint`, et les pixels bleus sont assombris par
  `SceneView` sans toucher les étoiles blanches.
- **`Space_StarF_pic`** : frondaisons bleues calculées par une somme de
  14 sinus périodiques aléatoires (graine fixe), flou gaussien périodique
  (FFT), seuil doux laissant le fond transparent (environ 45 % de pixels
  `alpha = 0`, minimum 0) et 40 étoiles blanches en fondu placées à l'écart
  des bords. Aucune retouche de bordure : le raccord gauche/droite et
  haut/bas (≤ 0,5) reste sous l'écart interne mesuré par `--verify-screens`.
- **Planètes** : le détourage et les dimensions HD existantes ne changent
  pas ; les replis 1x sont dérivés des HD par Lanczos.

## 3. Captures avant et après

Méthode : mêmes commandes, même machine, même instant figé, avant puis après
le remplacement :

```bash
"$GODOT" --path . -- --render-screens=<dossier>
"$GODOT" --path . -- --render-game=<dossier> --no-game-compare
```

- `avant/` et `apres/` : 7 captures d'écran sélectionnées (820 × 480) :
  `level1-start`, `level30-catalog`, `level127`, `settings`, `shop`, `map`,
  `trophies`.
- `montages/<nom>-avant-apres.jpg` : les 7 paires côte à côte, étiquetées
  AVANT / APRÈS.
- `montages/planche-tuiles.jpg` : les 4 atlas HD originaux (16 variantes).
- `montages/planche-decors.jpg` : `Space_StarB_pic`, `Space_StarF_pic` et les
  trois planètes HD.

Sur les 49 captures produites (13 écrans + 36 captures de jeu), 37 diffèrent
visuellement après remplacement (pixels changés au-delà du bruit) :

- **Écrans changés (6/13)** : `craft`, `game` (`level1`), `map`
  (`mapScene`), `settings`, `shop`, `trophies` (`trophyRoom`) — tuiles de
  terrain aux bords du niveau et décors d'étoiles. `winroom`, `details`,
  `hangar`, `main_menu`, `modules`, `records`, `farm` sont inchangés.
- **Captures de jeu changées (31/36)** : bordures de terrain et étoiles de
  fond. `detail-grabber-hold` est identique. Quatre captures ne montrent
  qu'un bruit de rendu résiduel (moyenne ≤ 0,11 niveau par canal, écart
  maximal 5, aucun pixel au-delà de 16) : `defeat`, `victory`,
  `victory-single`, `victory-boss`.
  Les planètes HD étaient déjà les images IA originales ; seuls les replis
  1x ont changé.

## 4. Vérifications effectuées

| Contrôle | Résultat |
| --- | --- |
| `--verify-screens` | 685 contrôles, 0 échec (dont teinte l1/l2 10 contrôles et tuiles de décor 7 contrôles) |
| `--verify-game` | 1 189 contrôles, 0 échec (masques d'autotile, bords, lobes, alignement) |
| `compare_renders.py --strict --threshold-pct 0.2` | 11/11 scènes OK (1 sous seuils, 10 écarts connus bornés) |
| `--render-game` après copie baseline | `golden-report.json` : `ok: true`, 36 captures, 0 échec, diff maximal 0,0004 pour un seuil de 0,0020 ; 2 captures gardent un bruit résiduel (`level1-combat` 159 px, diff 0,000404 ; `level1-flight` 18 px, diff 0,000046), sous le seuil |
| `check_export_hygiene.py` | exit 0 : 244 originaux, 73 licence, 876 hérités, 0 inconnu ; `--strict` reste exit 1 tant que l'héritage > 0 |
| `asset_weight_report.py` | 1 193 fichiers, 187,4 Mio (196 552 976 octets), empreinte `4eacf65fde64c1ea` |
| `check_docs.py`, `check_counters.py`, `check_visual_guard.py` | OK après mise à jour des plafonds et des documents |

Plafonds d'écart connus ajustés dans `Data/render_screens.json` après
régénération de `docs/renders/screens/` : `shop` 13,9 / 35,0 % (12,82 /
33,82), `settings` 10,4 / 35,5 % (9,07 / 34,35), `craft` 9,0 / 30,5 %
(7,78 / 29,18), `trophyRoom` 6,6 / 17,0 % (5,79 / 15,25). Les autres écrans
restent sous leurs plafonds (`mapScene` 51,34 / 97,81 sous 52 / 99 ; `level1`
83,96 / 98,31 sous 90 / 99 ; `details` 35,37 / 78,14 sous 36,5 / 80 ;
`recordsRoom` 12,10 / 11,15 sous 12,5 / 11,5 ; `mainMenu` 47,43 / 86,20 sous
48,5 / 88 ; `hangar` 15,40 / 40,36 sous 16 / 42 ; `winroom` 0,44 / 0,14 sous
les seuils).

## 5. Limites

- Lot partiel : **875 PNG hérités** restent dans `assets/sprites/`
  (décompilés, HD, boutons HD) ; les 13 JSON `Data/` ont été reformulés
  dans le schéma projet (0 dérivé listé).
- Aucun test sur appareil Android réel, aucune session humaine jouée : les
  contrôles sont des suites automatiques, des rendus déterministes et une
  inspection visuelle des captures.
- Les planètes de fond HD n'ont pas changé de pixels ; seules leurs versions
  1x et leur classement de provenance ont évolué.
