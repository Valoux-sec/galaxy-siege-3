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
frais ; pour 10 routes comparées il est identique à sa référence, et pour
`hangar` il porte l'écart connu des coins vifs (la référence SWF d'origine est
conservée). `farm` et `modules` sont rendus sans référence et ne sont pas
comparés. L'ancien
`records-1920x1080.png`, hors table et sans rendu frais, a été retiré. Les
anciens jeux `viewer/` et `godot/` restent disponibles localement pour la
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

Rapport régénéré le 17 décembre 2026 à partir des instantanés
`docs/renders/screens/`. Les références et les instantanés des cinq scènes à
nébuleuse `l2` (`mapScene`, `trophyRoom`, `shop`, `settings`, `craft`) ont été
régénérés après correction des bordures de décor : `Space_StarF` se raccorde
sans couture et les tuiles `l1`, `l2` et `Pic_grid` sont coupées au cadre. La boutique (`shop`) a aussi été régénérée après restauration des aperçus de
modules dans les cartes ; `--verify-screens` vérifie que chaque carte visible
dessine son aperçu dans la vignette. Le corpus du hangar (référence,
instantané et captures comparatives) a été régénéré après assombrissement de
son arrière-plan et renforcement de la portée des armes ; `compare_hangar.py`
donne 3 configurations OK. La référence `hangar` reste la capture SWF d'origine
(boutons arrondis) ; le rendu Godot utilise des boutons et panneaux à coins
vifs depuis la demande du 17 décembre 2026, écart déclaré dans
`KNOWN_DIFFERENCES` de `tools/compare_renders.py`.
Les références et les instantanés ont été figés après contrôle visuel. Le rendu force la langue anglaise par défaut et les réglages
audio par défaut sans les persister (`_reset_preview_state` dans
`screens_renderer.gd`), donc les images ne dépendent pas du profil local.

| Scène (route) | Écart absolu moyen | Pixels > 16 | Canal max | État |
| --- | ---: | ---: | ---: | :---: |
| hangar (hangar) | 2,287 | 3,425 % | 246 | ÉCART CONNU |
| mapScene (map) | 0,000 | 0,000 % | 0 | OK |
| trophyRoom (trophies) | 0,000 | 0,000 % | 0 | OK |
| shop (shop) | 0,000 | 0,000 % | 0 | OK |
| settings (settings) | 0,000 | 0,000 % | 0 | OK |
| level1 (game) | 0,000 | 0,000 % | 0 | OK |
| mainMenu (main_menu) | 0,000 | 0,000 % | 0 | OK |
| winroom (winroom) | 0,000 | 0,000 % | 0 | OK |
| details (details) | 0,000 | 0,000 % | 0 | OK |
| recordsRoom (records) | 0,000 | 0,000 % | 0 | OK |
| craft (craft) | 0,000 | 0,000 % | 0 | OK |

Le rapport `docs/renders/compare/report.json` indique `ok: true` et
`rawOk: true`, sans erreur, avec un écart connu documenté pour `hangar`
(`knownDifference`). Le contrôle Godot
`--render-screens=build/renders --verify-screens-compare` sort en code 0 avec
tous les écrans comparés OK. Le rapport porte `tool`, `command`, `note`,
`strict: true` et `godotDir: docs/renders/screens`.

Différences amplifiées disponibles pour chaque scène :
`docs/renders/compare/<scene>.diff.png`.

## 2.1 Garde-fou automatique

`python tools/check_visual_guard.py` (appelé par `tools/verify_all.sh`) échoue
si :

- le rapport `docs/renders/compare/report.json` manque ou dépasse l'âge maximal
  (24 h par défaut, option `--max-age-hours`) ;
- `ok` ou `rawOk` n'est pas vrai globalement ou pour une scène (un écart
  connu déclaré dans `KNOWN_DIFFERENCES` reste accepté et publié dans
  `knownDifference` ; aujourd'hui seul `hangar`, coins vifs, en porte un) ;
- une scène de `Data/render_screens.json` manque, ou une scène inconnue
  apparaît, ou un chemin `reference`/`rendered` manque ou est plus récent que
  le rapport ;
- une zone ignorée apparaît hors des quatre scènes portrait connues
  (`hangar`, `mapScene`, `shop`, `level1`) ou son rectangle ne correspond pas
  aux zones connues ;
- la surface cumulée ignorée d'une scène dépasse **5 %** de l'image (environ
  4 % dans l'ancien jeu viewer).

Le rapport strict courant compare l'image entière : aucune zone n'est ignorée
(`0` zone), et le garde-fou passe. Les tests négatifs du garde-fou (rapport
absent, périmé, `rawOk` faux, zone interdite) ont été vérifiés le
15 décembre 2026 : code de sortie 1 dans les quatre cas.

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

La reproduction **statique** des routes est stable, ne présente aucun écart
au-dessus des seuils et reste protégée par le garde-fou automatique. Cette mesure prouve l'absence de régression entre deux
rendus, pas la fidélité au jeu d'origine ; les anciens jeux `viewer/` et
`godot/` restent la référence de design. La fidélité **dynamique** et les
animations ne sont pas démontrées.
