# Rapport de comparaison visuelle

Version **0.10.0-step10**. Cette comparaison mesure la reproduction
**statique** de symboles et de scènes ; elle ne prouve pas le comportement
d'un écran ni le rendu d'une animation en jeu.

## 1. Ce qui a été comparé

`tools/compare_renders.py` compare, pour les 11 scènes de `Data/scenes.json`,
la référence courante d'une route applicative (`docs/renders/reference/`) et
son rendu Godot 820 × 480. La mesure publiée dans
`docs/renders/compare/report.json` compare les instantanés versionnés
`docs/renders/screens/` avec
`python tools/compare_renders.py --strict --threshold-pct 0.2 --force`
(image entière). `docs/renders/screens/` contient les instantanés exacts des
routes produits par `--render-screens` : chaque PNG est identique au rendu
frais. Les références `hangar`, `mainMenu`, `mapScene`, `trophyRoom`, `shop`,
`winroom`, `craft`, `recordsRoom`, `details` et `level1` conservent l'état
visuel d'origine ou d'avant la refonte à coins vifs ; `settings` est à écart
nul. `farm` et `modules` sont rendus sans référence et ne sont pas comparés.
L'ancien `records-1920x1080.png`, hors table et sans rendu frais, a été retiré.
Les anciens jeux `viewer/` et `godot/` restent disponibles localement pour la
comparaison de design (`viewer/` n'est pas versionné), avec `--references` et
`--godot` explicites.

**Limite capitale :** les images `docs/renders/screens/*.png` sont des rendus
SubViewport des **routes applicatives**, pas des captures d'une session
réelle. Elles prouvent la stabilité des symboles et de leur composition,
pas le comportement d'un écran ni une animation. Toutes les routes comparées
sont couvertes ; `--verify-screens` vérifie en plus leur structure.

## 2. Résultats

Seuils du rapport publié : `meanAbs ≤ 2,0` et `pctOver16 ≤ 0,2 %` sur
l'image entière (`strict: true`). `pctOver16` est le pourcentage de pixels
dont au moins un canal diffère de plus de 16/255.

Rapport régénéré le 18 décembre 2026 à partir des instantanés
`docs/renders/screens/`. La référence `mainMenu` a été restaurée depuis l'état
d'avant la refonte à coins vifs du menu principal (elle n'est plus une copie du
rendu généré). Les références `hangar`, `mapScene`, `trophyRoom`, `shop`,
`winroom`, `craft`, `recordsRoom`, `details` et `level1` gardent également
l'état d'origine ou d'avant les changements de coins vifs. Le rendu force la
langue anglaise par défaut et les réglages audio par défaut sans les persister
(`_reset_preview_state` dans `screens_renderer.gd`), donc les images ne
dépendent pas du profil local.

Chaque écart intentionnel est déclaré dans `knownDifferences` de
`Data/render_screens.json`, source unique lue par `tools/compare_renders.py`
et `scripts/menu/screens_renderer.gd`, avec une raison et deux plafonds,
`maxMeanAbs` et `maxPctOver16`. Un écart n'est accepté que s'il reste sous ses
deux plafonds ; sinon la comparaison échoue (`knownDifferenceExceeded`). Les
plafonds sont publiés dans le rapport (`knownDifferenceLimits`).

| Scène (route) | Écart absolu moyen | Pixels > 16 | Canal max | Plafonds (moy. ; >16) | État |
| --- | ---: | ---: | ---: | ---: | :---: |
| hangar (hangar) | 2,287 | 3,425 % | 246 | 2,80 ; 4,00 % | ÉCART CONNU BORNÉ |
| mapScene (map) | 0,044 | 0,131 % | 144 | 0,25 ; 0,35 % | OK |
| trophyRoom (trophies) | 1,354 | 1,695 % | 255 | 1,70 ; 2,20 % | ÉCART CONNU BORNÉ |
| shop (shop) | 0,167 | 0,346 % | 255 | 0,35 ; 0,50 % | ÉCART CONNU BORNÉ |
| settings (settings) | 0,000 | 0,000 % | 0 | — | OK |
| level1 (game) | 3,781 | 7,965 % | 244 | 4,50 ; 9,00 % | ÉCART CONNU BORNÉ |
| mainMenu (main_menu) | 0,326 | 1,032 % | 176 | 0,50 ; 1,30 % | ÉCART CONNU BORNÉ |
| winroom (winroom) | 0,414 | 0,104 % | 89 | 0,60 ; 0,35 % | OK |
| details (details) | 0,003 | 0,009 % | 68 | 0,25 ; 0,35 % | OK |
| recordsRoom (records) | 0,606 | 0,751 % | 255 | 0,80 ; 1,00 % | ÉCART CONNU BORNÉ |
| craft (craft) | 0,062 | 0,099 % | 140 | 0,20 ; 0,30 % | OK |

Le rapport `docs/renders/compare/report.json` indique `ok: true` et
`rawOk: true`, sans erreur, avec six écarts connus bornés et documentés
(`hangar`, `trophyRoom`, `shop`, `recordsRoom`, `level1`, `mainMenu`) et cinq
scènes sous les seuils. Le contrôle Godot
`--render-screens=build/renders --verify-screens-compare` sort en code 0 avec
tous les écrans comparés OK (écarts connus bornés acceptés). Le rapport porte
`tool`, `command`, `note`, `strict: true` et `godotDir: docs/renders/screens`.

Différences amplifiées disponibles pour chaque scène :
`docs/renders/compare/<scene>.diff.png`.

## 2.1 Garde-fou automatique

`python tools/check_visual_guard.py` (appelé par `tools/verify_all.sh`) échoue
si :

- le rapport `docs/renders/compare/report.json` manque ou dépasse l'âge maximal
  (24 h par défaut, option `--max-age-hours`) ;
- `ok` ou `rawOk` n'est pas vrai globalement ou pour une scène ;
- un écart dépasse les seuils sans être déclaré dans `knownDifferences`, ou un
  écart connu dépasse ses plafonds `maxMeanAbs` / `maxPctOver16`, ou ses
  plafonds publiés diffèrent de `Data/render_screens.json` ;
- les métriques publiées diffèrent de leur recalcul depuis `reference` et
  `rendered` (le garde-fou ne fait pas confiance au JSON seul) ;
- la référence d'un écart connu est identique au rendu généré (il faut
  restaurer une vraie référence) ;
- une scène de `Data/render_screens.json` manque, ou une scène inconnue
  apparaît, ou un chemin `reference`/`rendered` manque ou est plus récent que
  le rapport ;
- une zone ignorée apparaît hors des quatre scènes portrait connues
  (`hangar`, `mapScene`, `shop` et `level1`) ou son rectangle ne correspond pas
  aux zones connues ;
- la surface cumulée ignorée d'une scène dépasse **5 %** de l'image (environ
  4 % dans l'ancien jeu viewer).

Le rapport strict courant compare l'image entière : aucune zone n'est ignorée
(`0` zone), et le garde-fou passe. La commande
`python tools/check_visual_guard.py --self-test` (appelée par
`tools/verify_all.sh`) rejoue quatre tests négatifs :
hangar au-delà de ses plafonds, mainMenu hors seuil sans écart déclaré,
métriques falsifiées par rapport au recalcul des images, et référence
`mainMenu` copiée sur le rendu. Les tests négatifs historiques du garde-fou
(rapport absent, périmé, `rawOk` faux, zone interdite) ont été vérifiés le
15 décembre 2026 : code de sortie 1 dans les quatre cas. La comparaison Python
refuse de même un écart connu au-delà de son plafond
(`knownDifferenceExceeded`).

## 3. Captures applicatives réelles

Les routes Windows finales ont été capturées dans [`captures/`](captures/) :

- `windows-standalone-090.png` : hangar depuis un dossier vide, profil neuf ;
- `windows-hangar-090.png` : hangar avec le profil de validation ;
- `windows-game-090.png` : partie réelle au niveau 0 ;
- `windows-map-090.png` : carte ;
- `windows-shop-090.png` : boutique ;
- `windows-settings-090.png` : réglages ;
- `windows-fullscreen-090.png` : plein écran 1920 × 1080 ;
- `windows-800x600-090.png` et `windows-1920x1080-090.png` : résolutions ;
- `windows-valid-save-090.png` et `windows-corrupt-save-090.png` : sauvegarde.

Ces captures ont été inspectées visuellement : le hangar, la carte, la
boutique, les réglages et le jeu sont dessinés et non vides, avec les éléments
d'interface attendus. Elles ne constituent pas un pixel-diff : l'état du
profil, les modules installés, le niveau et les textes dynamiques diffèrent
légitimement des références de routes.

## 4. Animations, transitions et effets

Aucune séquence vidéo de l'APK original n'a été fournie. Les comparaisons
suivantes restent donc **non vérifiables** :

- durée et cadence des animations de vaisseau, aliens, boss et explosions ;
- transitions de scène et temps de fondu ;
- effets de glow, flashs, faisceaux et rayons ;
- animations de l'interface (survol, sélection, récompenses) ;
- positions exactes des particules et des modules générés au runtime.

Les assets et les rendus statiques sont présents, mais une image fixe ne
remplace pas une comparaison temporelle. Les rapports existants
`docs/renders/game/comparison-report.json` et
`docs/renders/enemies/comparison-report.json` indiquent explicitement
`comparableToGameplayVideo = false`.

## 5. Conclusion visuelle

La reproduction **statique** des routes est stable : les écarts intentionnels
sont bornés et publiés, et le garde-fou automatique rejette tout dépassement.
Cette mesure prouve l'absence de régression entre deux rendus, pas la fidélité
au jeu d'origine ; les anciens jeux `viewer/` et `godot/` restent la référence
de design. La fidélité **dynamique** et les animations ne sont pas démontrées.
