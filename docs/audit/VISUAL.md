# Rapport de comparaison visuelle

Version **0.10.0-step10**. Cette comparaison mesure la reproduction
**statique** de symboles et de scènes ; elle ne prouve pas le comportement
d'un écran ni le rendu d'une animation en jeu.

## 1. Ce qui a été comparé

`tools/compare_renders.py` compare, pour les 11 scènes de `Data/scenes.json`,
une référence du viewer HTML extrait de l'APK et un rendu Godot 820 × 480
(`docs/renders/reference/` et `docs/renders/godot/`). Les différences sont
enregistrées dans `docs/renders/compare/`.

**Limite capitale :** les images `docs/renders/godot/*.png` sont des rendus
SubViewport du **viewer statique**, pas des captures des routes applicatives.
Elles prouvent la fidélité des symboles et de leur composition. Depuis
l'étape 10, `mainMenu`, `winroom` et `trophyRoom` sont en plus vérifiés par
des captures de routes réelles et `--verify-screens` ; `details` et
`recordsRoom` restent absents **des routes applicatives**, mais figurent bien
dans les rendus statiques ci-dessous. `craft` est présent et couvert par la
table ci-dessous.

## 2. Résultats des 11 scènes

Seuils du rapport : `meanAbs ≤ 2,0` et `pctOver16 ≤ 1,5 %`.

Rapport régénéré le 5 décembre 2026 après un **nouveau rendu des onze
scènes** ; les valeurs précédentes provenaient de PNG du 1er décembre,
antérieurs au nettoyage du portrait de transition. Les quatre scènes à
portrait (`hangar`, `mapScene`, `shop`, `level1`) excluent la zone du portrait
recomposée par le rendu Godot ; les métriques brutes correspondantes restent
publiées dans `raw`.

| Scène | Écart absolu moyen | Pixels > 16 | Canal max | État |
| --- | ---: | ---: | ---: | :---: |
| hangar | 0,224 | 0,07 % | 255 | OK |
| mapScene | 0,211 | 0,02 % | 178 | OK |
| trophyRoom | 0,309 | 0,23 % | 34 | OK |
| shop | 0,197 | 0,02 % | 255 | OK |
| settings | 0,168 | 0,01 % | 41 | OK |
| level1 | 0,125 | 0,02 % | 156 | OK |
| mainMenu | 0,042 | 0,03 % | 155 | OK |
| winroom | 0,159 | 0,17 % | 133 | OK |
| details | 0,206 | 0,04 % | 62 | OK |
| recordsRoom | 0,135 | 0,15 % | 87 | OK |
| craft | 0,202 | 0,20 % | 255 | OK |

**11/11 scènes sous les deux seuils**, `report.ok = true`, aucune erreur de
taille ou de fichier. Les écarts sont très faibles en moyenne ; les valeurs
maximales 255 correspondent à des pixels isolés (bords, transparence,
antialiasing) et non à un décalage structurel visible sur la planche de
comparaison. Sur les quatre scènes à portrait, la zone exclue porte le bruit
de transition : sans elle, `raw.pctOver16` vaut environ 2 % (contre moins de
0,1 % dans le reste de l'image). `--strict` refuse cette exclusion et
applique les seuils à l'image entière ; `rawOk` conserve ce verdict dans le
rapport courant.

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
légitimement du viewer statique.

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

La reproduction **statique** est très proche : 11 scènes sur 11 sous les
seuils, avec des compositions, tailles et couleurs cohérentes. La fidélité
**dynamique** et la validation des écrans absents ne sont pas démontrées.
