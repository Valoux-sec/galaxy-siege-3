# Grille de validation des 128 niveaux

Générée par `tools/render_level_audit.py` depuis `docs/audit/levels.json`.
La colonne **Victoire** signifie qu'un projectile de test a suivi le même
chemin de collision qu'un tir de joueur et détruit le cœur activé ; le
vaisseau est téléporté par l'outil, donc ce n'est pas un parcours manuel
complet. **Présence** : S = petit, M = moyen, B = grand ; `---` signifie
qu'aucune taille n'est active dans `Galaxy.generate`.

- Version : **0.10.0-step10**
- Niveaux audités : **128**
- Niveaux conformes à l'audit automatisé : **128**
- Échecs : **0**
- Les niveaux 64 et 68 ont zéro ennemi de vague : ce cas est autorisé par
  `Galaxy.generate` (les trois tailles peuvent être désactivées). Ils gardent
  deux espions et la base-boss.

| Niveau | Seed | Taille | Récompense | Présence | Vagues | Ennemis prévus | Boss | Ressources | Corridor | Victoire | État |
| ---: | ---: | --- | ---: | :---: | ---: | ---: | ---: | ---: | :---: | :---: | :---: |
| 0 | 266226 | 18×42 | 15 | S-- | 3 | 26 | 0 | 6 | oui | oui | OK |
| 1 | 266243 | 18×52 | 10 | S-- | 2 | 46 | 0 | 16 | oui | oui | OK |
| 2 | 266260 | 18×56 | 13 | SM- | 2 | 33 | 2 | 17 | oui | oui | OK |
| 3 | 266277 | 18×60 | 15 | SM- | 3 | 44 | 2 | 17 | oui | oui | OK |
| 4 | 266294 | 18×60 | 18 | S-B | 3 | 46 | 4 | 94 | oui | oui | OK |
| 5 | 266311 | 18×64 | 13 | SM- | 3 | 69 | 4 | 94 | oui | oui | OK |
| 6 | 266328 | 18×70 | 17 | SMB | 2 | 62 | 6 | 95 | oui | oui | OK |
| 7 | 266345 | 18×76 | 19 | -MB | 2 | 28 | 6 | 96 | oui | oui | OK |
| 8 | 266362 | 18×74 | 15 | S-B | 3 | 66 | 9 | 95 | oui | oui | OK |
| 9 | 266379 | 18×76 | 17 | --B | 3 | 14 | 9 | 95 | oui | oui | OK |
| 10 | 266396 | 19×82 | 21 | SMB | 3 | 88 | 11 | 96 | oui | oui | OK |
| 11 | 266413 | 19×76 | 16 | SM- | 2 | 213 | 11 | 97 | oui | oui | OK |
| 12 | 266430 | 19×82 | 19 | S-B | 2 | 101 | 11 | 97 | oui | oui | OK |
| 13 | 266447 | 19×86 | 21 | SM- | 2 | 199 | 11 | 94 | oui | oui | OK |
| 14 | 266464 | 19×80 | 19 | -MB | 3 | 48 | 11 | 95 | oui | oui | OK |
| 15 | 266481 | 19×86 | 21 | -M- | 3 | 83 | 10 | 96 | oui | oui | OK |
| 16 | 266498 | 19×84 | 24 | -MB | 2 | 63 | 15 | 98 | oui | oui | OK |
| 17 | 266515 | 19×106 | 19 | S-B | 2 | 246 | 14 | 95 | oui | oui | OK |
| 18 | 266532 | 19×104 | 22 | -M- | 2 | 98 | 15 | 96 | oui | oui | OK |
| 19 | 266549 | 19×94 | 24 | S-B | 3 | 196 | 14 | 96 | oui | oui | OK |
| 20 | 266566 | 20×116 | 28 | SM- | 3 | 147 | 14 | 95 | oui | oui | OK |
| 21 | 266583 | 20×122 | 23 | S-B | 2 | 281 | 15 | 95 | oui | oui | OK |
| 22 | 266600 | 20×102 | 27 | S-B | 2 | 316 | 14 | 96 | oui | oui | OK |
| 23 | 266617 | 20×114 | 29 | SM- | 2 | 294 | 15 | 95 | oui | oui | OK |
| 24 | 266634 | 20×114 | 25 | SMB | 3 | 98 | 16 | 95 | oui | oui | OK |
| 25 | 266651 | 20×128 | 27 | SM- | 3 | 316 | 17 | 96 | oui | oui | OK |
| 26 | 266668 | 20×110 | 30 | -MB | 2 | 107 | 16 | 95 | oui | oui | OK |
| 27 | 266685 | 20×128 | 25 | SM- | 2 | 437 | 17 | 96 | oui | oui | OK |
| 28 | 266702 | 20×128 | 28 | SMB | 2 | 151 | 16 | 95 | oui | oui | OK |
| 29 | 266719 | 20×116 | 30 | S-B | 3 | 426 | 17 | 94 | oui | oui | OK |
| 30 | 266736 | 21×128 | 30 | -MB | 3 | 89 | 17 | 95 | oui | oui | OK |
| 31 | 266753 | 21×114 | 32 | S-B | 3 | 106 | 16 | 98 | oui | oui | OK |
| 32 | 266770 | 21×128 | 35 | S-- | 2 | 666 | 23 | 97 | oui | oui | OK |
| 33 | 266787 | 21×128 | 30 | SMB | 2 | 260 | 22 | 95 | oui | oui | OK |
| 34 | 266804 | 21×126 | 33 | SM- | 3 | 448 | 22 | 94 | oui | oui | OK |
| 35 | 266821 | 21×128 | 35 | SM- | 3 | 366 | 22 | 96 | oui | oui | OK |
| 36 | 266838 | 21×114 | 31 | SM- | 4 | 434 | 22 | 97 | oui | oui | OK |
| 37 | 266855 | 21×128 | 33 | SMB | 2 | 235 | 22 | 97 | oui | oui | OK |
| 38 | 266872 | 21×128 | 37 | SM- | 2 | 351 | 21 | 97 | oui | oui | OK |
| 39 | 266889 | 21×124 | 32 | S-B | 3 | 566 | 22 | 97 | oui | oui | OK |
| 40 | 266906 | 22×128 | 36 | S-- | 3 | 826 | 23 | 94 | oui | oui | OK |
| 41 | 266923 | 22×112 | 38 | -M- | 2 | 212 | 24 | 97 | oui | oui | OK |
| 42 | 266940 | 22×128 | 41 | SM- | 2 | 395 | 24 | 97 | oui | oui | OK |
| 43 | 266957 | 22×128 | 36 | -MB | 2 | 183 | 24 | 97 | oui | oui | OK |
| 44 | 266974 | 22×124 | 39 | S-- | 2 | 906 | 23 | 95 | oui | oui | OK |
| 45 | 266991 | 22×128 | 41 | -M- | 3 | 233 | 23 | 96 | oui | oui | OK |
| 46 | 267008 | 22×128 | 39 | S-B | 3 | 586 | 24 | 95 | oui | oui | OK |
| 47 | 267025 | 22×110 | 41 | SMB | 2 | 273 | 24 | 98 | oui | oui | OK |
| 48 | 267042 | 22×128 | 44 | S-B | 2 | 686 | 25 | 95 | oui | oui | OK |
| 49 | 267059 | 22×128 | 39 | SM- | 3 | 622 | 26 | 94 | oui | oui | OK |
| 50 | 267076 | 23×122 | 43 | --B | 3 | 65 | 26 | 96 | oui | oui | OK |
| 51 | 267093 | 23×128 | 45 | SMB | 3 | 215 | 26 | 95 | oui | oui | OK |
| 52 | 267110 | 23×110 | 41 | -MB | 2 | 148 | 26 | 98 | oui | oui | OK |
| 53 | 267127 | 23×128 | 43 | S-B | 2 | 876 | 26 | 97 | oui | oui | OK |
| 54 | 267144 | 23×128 | 47 | --B | 3 | 70 | 26 | 96 | oui | oui | OK |
| 55 | 267161 | 23×120 | 42 | SM- | 3 | 565 | 25 | 95 | oui | oui | OK |
| 56 | 267178 | 23×128 | 45 | -MB | 3 | 216 | 24 | 94 | oui | oui | OK |
| 57 | 267195 | 23×128 | 47 | -MB | 2 | 218 | 26 | 96 | oui | oui | OK |
| 58 | 267212 | 23×128 | 50 | -M- | 2 | 297 | 25 | 96 | oui | oui | OK |
| 59 | 267229 | 23×128 | 46 | SMB | 3 | 396 | 26 | 96 | oui | oui | OK |
| 60 | 267246 | 24×122 | 50 | S-B | 3 | 641 | 25 | 96 | oui | oui | OK |
| 61 | 267263 | 24×128 | 52 | S-B | 3 | 586 | 26 | 94 | oui | oui | OK |
| 62 | 267280 | 24×128 | 50 | SM- | 2 | 504 | 25 | 96 | oui | oui | OK |
| 63 | 267297 | 24×128 | 52 | SM- | 2 | 635 | 26 | 96 | oui | oui | OK |
| 64 | 267314 | 24×128 | 48 | --- | 2 | 0 | 28 | 97 | oui | oui | OK* |
| 65 | 267331 | 24×128 | 50 | -MB | 3 | 167 | 29 | 95 | oui | oui | OK |
| 66 | 267348 | 24×120 | 53 | S-B | 3 | 611 | 30 | 96 | oui | oui | OK |
| 67 | 267365 | 24×128 | 55 | --B | 2 | 87 | 29 | 95 | oui | oui | OK |
| 68 | 267382 | 24×128 | 51 | --- | 2 | 0 | 28 | 96 | oui | oui | OK* |
| 69 | 267399 | 24×128 | 53 | SM- | 2 | 887 | 30 | 96 | oui | oui | OK |
| 70 | 267416 | 25×128 | 58 | SM- | 3 | 652 | 29 | 95 | oui | oui | OK |
| 71 | 267433 | 25×118 | 53 | -MB | 3 | 255 | 29 | 95 | oui | oui | OK |
| 72 | 267450 | 25×128 | 56 | --B | 2 | 93 | 29 | 96 | oui | oui | OK |
| 73 | 267467 | 25×128 | 58 | SMB | 2 | 259 | 29 | 96 | oui | oui | OK |
| 74 | 267484 | 25×128 | 54 | S-B | 3 | 441 | 29 | 96 | oui | oui | OK |
| 75 | 267501 | 25×128 | 56 | SM- | 3 | 956 | 30 | 95 | oui | oui | OK |
| 76 | 267518 | 25×118 | 59 | S-- | 3 | 1546 | 29 | 96 | oui | oui | OK |
| 77 | 267535 | 25×128 | 61 | SMB | 3 | 459 | 29 | 97 | oui | oui | OK |
| 78 | 267552 | 25×128 | 59 | -M- | 2 | 397 | 29 | 98 | oui | oui | OK |
| 79 | 267569 | 25×128 | 61 | SM- | 2 | 1225 | 30 | 96 | oui | oui | OK |
| 80 | 267586 | 26×128 | 59 | S-B | 3 | 891 | 31 | 95 | oui | oui | OK |
| 81 | 267603 | 26×128 | 61 | S-B | 3 | 836 | 31 | 96 | oui | oui | OK |
| 82 | 267620 | 26×118 | 64 | SMB | 2 | 436 | 31 | 96 | oui | oui | OK |
| 83 | 267637 | 26×128 | 59 | SM- | 2 | 1137 | 31 | 96 | oui | oui | OK |
| 84 | 267654 | 26×128 | 62 | SM- | 2 | 860 | 31 | 96 | oui | oui | OK |
| 85 | 267671 | 26×128 | 64 | -M- | 3 | 433 | 31 | 96 | oui | oui | OK |
| 86 | 267688 | 26×128 | 61 | S-- | 3 | 1746 | 31 | 96 | oui | oui | OK |
| 87 | 267705 | 26×116 | 63 | SM- | 2 | 1001 | 30 | 95 | oui | oui | OK |
| 88 | 267722 | 26×128 | 66 | S-B | 2 | 1051 | 30 | 97 | oui | oui | OK |
| 89 | 267739 | 26×128 | 68 | SM- | 2 | 1230 | 31 | 95 | oui | oui | OK |
| 90 | 267756 | 26×128 | 65 | -M- | 3 | 458 | 32 | 96 | oui | oui | OK |
| 91 | 267773 | 26×128 | 67 | SM- | 3 | 1180 | 31 | 96 | oui | oui | OK |
| 92 | 267790 | 26×116 | 70 | -MB | 3 | 282 | 31 | 96 | oui | oui | OK |
| 93 | 267807 | 26×128 | 65 | --B | 2 | 119 | 30 | 98 | oui | oui | OK |
| 94 | 267824 | 26×128 | 70 | -MB | 2 | 256 | 31 | 95 | oui | oui | OK |
| 95 | 267841 | 26×128 | 72 | --B | 3 | 122 | 30 | 94 | oui | oui | OK |
| 96 | 267858 | 26×126 | 68 | SMB | 3 | 290 | 33 | 94 | oui | oui | OK |
| 97 | 267875 | 26×128 | 70 | S-B | 3 | 1561 | 32 | 97 | oui | oui | OK |
| 98 | 267892 | 26×114 | 73 | SM- | 2 | 1143 | 32 | 96 | oui | oui | OK |
| 99 | 267909 | 26×128 | 68 | -M- | 2 | 503 | 33 | 95 | oui | oui | OK |
| 100 | 267926 | 26×128 | 72 | SMB | 3 | 937 | 33 | 96 | oui | oui | OK |
| 101 | 267943 | 26×126 | 74 | SM- | 3 | 1164 | 32 | 96 | oui | oui | OK |
| 102 | 267960 | 26×128 | 71 | SM- | 3 | 1091 | 33 | 96 | oui | oui | OK |
| 103 | 267977 | 26×112 | 73 | S-- | 2 | 2086 | 32 | 97 | oui | oui | OK |
| 104 | 267994 | 26×128 | 76 | -M- | 2 | 528 | 32 | 96 | oui | oui | OK |
| 105 | 268011 | 26×128 | 78 | -MB | 3 | 421 | 33 | 95 | oui | oui | OK |
| 106 | 268028 | 26×124 | 74 | SM- | 3 | 997 | 33 | 95 | oui | oui | OK |
| 107 | 268045 | 26×128 | 76 | -M- | 2 | 542 | 33 | 96 | oui | oui | OK |
| 108 | 268062 | 26×112 | 79 | S-B | 2 | 911 | 33 | 97 | oui | oui | OK |
| 109 | 268079 | 26×128 | 74 | -MB | 2 | 244 | 33 | 96 | oui | oui | OK |
| 110 | 268096 | 26×128 | 81 | S-B | 2 | 1716 | 32 | 95 | oui | oui | OK |
| 111 | 268113 | 26×128 | 76 | SM- | 3 | 1412 | 33 | 97 | oui | oui | OK |
| 112 | 268130 | 26×124 | 79 | --B | 3 | 143 | 33 | 96 | oui | oui | OK |
| 113 | 268147 | 26×128 | 81 | S-- | 2 | 2286 | 33 | 97 | oui | oui | OK |
| 114 | 268164 | 26×112 | 84 | -MB | 2 | 479 | 32 | 95 | oui | oui | OK |
| 115 | 268181 | 26×128 | 79 | SM- | 3 | 1711 | 32 | 95 | oui | oui | OK |
| 116 | 268198 | 26×128 | 82 | -MB | 3 | 264 | 33 | 96 | oui | oui | OK |
| 117 | 268215 | 26×124 | 84 | S-- | 3 | 2366 | 33 | 95 | oui | oui | OK |
| 118 | 268232 | 26×128 | 80 | -MB | 2 | 460 | 32 | 96 | oui | oui | OK |
| 119 | 268249 | 26×110 | 83 | -MB | 2 | 507 | 33 | 97 | oui | oui | OK |
| 120 | 268266 | 26×128 | 87 | -MB | 3 | 494 | 33 | 96 | oui | oui | OK |
| 121 | 268283 | 26×128 | 82 | --B | 3 | 155 | 33 | 95 | oui | oui | OK |
| 122 | 268300 | 26×122 | 85 | SMB | 3 | 900 | 32 | 97 | oui | oui | OK |
| 123 | 268317 | 26×128 | 87 | S-B | 2 | 2066 | 32 | 96 | oui | oui | OK |
| 124 | 268334 | 26×110 | 90 | S-B | 2 | 1441 | 33 | 97 | oui | oui | OK |
| 125 | 268351 | 26×128 | 85 | SM- | 2 | 1281 | 32 | 95 | oui | oui | OK |
| 126 | 268368 | 26×128 | 88 | SMB | 3 | 1010 | 33 | 96 | oui | oui | OK |
| 127 | 268385 | 26×128 | 85 | -M- | 3 | 643 | 32 | 95 | oui | oui | OK |

`*` Niveau sans ennemi de vague standard ; la base et les espions restent
présents. Cette configuration provient des données/RNG du niveau, pas d'une
suppression de la reconstruction.

## Détail des contrôles

- chargement par `LevelManager` et `GameController` ;
- dimensions, seed et récompense positifs ;
- zones de départ et du cœur ouvertes ;
- corridor relié de bout en bout par recherche en largeur ;
- configuration ennemie, vagues et base construites ;
- ressources générées ;
- activation et destruction du cœur, phase `WON` ;
- récompense de niveau conservée dans l'état de victoire.

Les timings de combat, la difficulté réelle et les trajectoires ne sont pas
prouvés par cette grille ; ils restent documentés comme non vérifiables sans
vidéo ou appareil original.
