# Rapport de comparaison visuelle

Version **0.10.0-step10**. Cette comparaison mesure la reproduction
**statique** de symboles et de scènes ; elle ne prouve pas le comportement
d'un écran ni le rendu d'une animation en jeu.

## 1. Ce qui a été comparé

`tools/compare_renders.py` compare, pour les 11 scènes de `Data/scenes.json`,
la référence courante d'une route applicative et son rendu Godot 820 × 480
(`docs/renders/reference/` et `docs/renders/screens/`). Les différences sont
enregistrées dans `docs/renders/compare/`. Les anciens jeux `viewer/` et
`godot/` restent disponibles localement pour la comparaison de design (`viewer/` n'est pas versionné), avec
`--references` et `--godot` explicites.

**Limite capitale :** les images `docs/renders/screens/*.png` sont des rendus
SubViewport des **routes applicatives**, pas des captures d'une session
réelle. Elles prouvent la stabilité des symboles et de leur composition,
pas le comportement d'un écran ni une animation. Les 11 routes comparées
sont couvertes ; `--verify-screens` vérifie en plus leur structure.

## 2. Résultats des 11 scènes

Seuils du rapport : `meanAbs ≤ 2,0` et `pctOver16 ≤ 1,5 %`.

Rapport régénéré le 13 décembre 2026 après un **nouveau rendu des onze
routes** (`--render-screens`) et la régénération des références. Les quatre
scènes à portrait (`hangar`, `mapScene`, `shop`, `level1`) gardent la zone du
portrait exclue pour l'ancien jeu viewer ; avec les références de routes,
l'écart est nul et `raw` passe aussi.

| Scène | Écart absolu moyen | Pixels > 16 | Canal max | État |
| --- | ---: | ---: | ---: | :---: |
| hangar | 0,000 | 0,00 % | 0 | OK |
| mapScene | 0,000 | 0,00 % | 0 | OK |
| trophyRoom | 0,000 | 0,00 % | 0 | OK |
| shop | 0,000 | 0,00 % | 0 | OK |
| settings | 0,000 | 0,00 % | 0 | OK |
| level1 | 0,000 | 0,00 % | 0 | OK |
| mainMenu | 0,000 | 0,00 % | 0 | OK |
| winroom | 0,000 | 0,00 % | 0 | OK |
| details | 0,000 | 0,00 % | 0 | OK |
| recordsRoom | 0,000 | 0,00 % | 0 | OK |
| craft | 0,000 | 0,00 % | 0 | OK |

**11/11 scènes sous les deux seuils**, `report.ok = true`, aucune erreur de
taille ou de fichier. L'écart est nul sur les onze scènes : les rendus et les
références viennent de la même route et du même état. `--strict` compare
l'image entière ; `rawOk` conserve ce verdict dans le rapport courant.

Différences amplifiées disponibles pour chaque scène :
`docs/renders/compare/<scene>.diff.png`.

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

La reproduction **statique** des routes est stable : 11 scènes sur 11 à écart
nul. Cette mesure prouve l'absence de régression entre deux rendus, pas la
fidélité au jeu d'origine ; les anciens jeux `viewer/` et `godot/` restent la
référence de design. La fidélité **dynamique** et la validation des écrans
absents ne sont pas démontrées.
