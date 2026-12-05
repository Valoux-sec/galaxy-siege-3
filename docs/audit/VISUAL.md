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
`recordsRoom` restent absents. `craft` est présent et couvert par la table
ci-dessous.

## 2. Résultats des 11 scènes

Seuils du rapport : `meanAbs ≤ 2,0` et `pctOver16 ≤ 1,5 %`.

Rapport régénéré le 5 décembre 2026 ; les onze scènes restent sous les deux
seuils, avec les mêmes valeurs que la passe précédente.

| Scène | Écart absolu moyen | Pixels > 16 | Canal max | État |
| --- | ---: | ---: | ---: | :---: |
| hangar | 0,414 | 0,40 % | 255 | OK |
| mapScene | 0,422 | 0,09 % | 178 | OK |
| trophyRoom | 0,343 | 0,33 % | 52 | OK |
| shop | 0,390 | 0,48 % | 255 | OK |
| settings | 0,367 | 0,28 % | 54 | OK |
| level1 | 0,302 | 0,36 % | 156 | OK |
| mainMenu | 0,113 | 0,31 % | 156 | OK |
| winroom | 0,146 | 0,17 % | 133 | OK |
| details | 0,494 | 0,34 % | 62 | OK |
| recordsRoom | 0,192 | 0,32 % | 134 | OK |
| craft | 0,365 | 0,66 % | 255 | OK |

**11/11 scènes sous les deux seuils**, `report.ok = true`, aucune erreur de
taille ou de fichier. Les écarts sont très faibles en moyenne ; les valeurs
maximales 255 correspondent à des pixels isolés (bords, transparence,
antialiasing) et non à un décalage structurel visible sur la planche de
comparaison.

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
