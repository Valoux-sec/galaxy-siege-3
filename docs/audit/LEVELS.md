# Grille de validation des 128 niveaux

Générée par `tools/render_level_audit.py` depuis `docs/audit/levels.json`.
La colonne **Victoire** signifie qu'un projectile de test a suivi le même
chemin de collision qu'un tir de joueur et détruit le cœur activé ; le
vaisseau est placé à son point de départ par l'outil, donc ce n'est pas un
parcours manuel complet. **Présence** : S = petit, M = moyen, B = grand ;
`---` signifie qu'aucune taille n'est active dans `Galaxy.generate`.

- Version : **0.10.0-step10**
- Niveaux audités : **128**
- Niveaux conformes à l'audit automatisé : **128**
- Échecs : **0**
- Les 128 niveaux planifient tous au moins un ennemi de vague en plus
  de la base.

| Niveau | Seed | Taille | Récompense | Présence | Vagues | Ennemis prévus | Boss | Ressources | Corridor | Victoire | État |
| ---: | ---: | --- | ---: | :---: | ---: | ---: | ---: | ---: | :---: | :---: | :---: |
| 0 | 266226 | 18×42 | 21 | S-- | 3 | 26 | 0 | 7 | oui | oui | OK |
| 1 | 266243 | 18×52 | 24 | S-- | 2 | 46 | 0 | 17 | oui | oui | OK |
| 2 | 266260 | 18×56 | 19 | SM- | 2 | 33 | 2 | 21 | oui | oui | OK |
| 3 | 266277 | 18×60 | 22 | SM- | 3 | 44 | 2 | 20 | oui | oui | OK |
| 4 | 266294 | 18×60 | 25 | S-B | 3 | 46 | 4 | 96 | oui | oui | OK |
| 5 | 266311 | 18×64 | 28 | SM- | 3 | 69 | 4 | 96 | oui | oui | OK |
| 6 | 266328 | 18×70 | 22 | SMB | 2 | 62 | 6 | 98 | oui | oui | OK |
| 7 | 266345 | 18×76 | 25 | SMB | 2 | 61 | 6 | 97 | oui | oui | OK |
| 8 | 266362 | 18×74 | 28 | SMB | 3 | 66 | 9 | 97 | oui | oui | OK |
| 9 | 266379 | 18×76 | 31 | --B | 3 | 14 | 9 | 98 | oui | oui | OK |
| 10 | 266396 | 19×82 | 27 | SMB | 3 | 88 | 11 | 98 | oui | oui | OK |
| 11 | 266413 | 19×76 | 30 | SMB | 2 | 99 | 11 | 97 | oui | oui | OK |
| 12 | 266430 | 19×82 | 33 | SMB | 2 | 98 | 10 | 98 | oui | oui | OK |
| 13 | 266447 | 19×86 | 36 | SM- | 2 | 199 | 11 | 98 | oui | oui | OK |
| 14 | 266464 | 19×80 | 36 | -MB | 3 | 48 | 11 | 97 | oui | oui | OK |
| 15 | 266481 | 19×86 | 39 | -M- | 3 | 83 | 11 | 97 | oui | oui | OK |
| 16 | 266498 | 19×84 | 34 | SMB | 2 | 37 | 15 | 98 | oui | oui | OK |
| 17 | 266515 | 19×106 | 37 | SMB | 2 | 75 | 14 | 99 | oui | oui | OK |
| 18 | 266532 | 19×104 | 40 | -MB | 2 | 74 | 15 | 98 | oui | oui | OK |
| 19 | 266549 | 19×94 | 43 | S-B | 3 | 196 | 14 | 97 | oui | oui | OK |
| 20 | 266566 | 20×116 | 39 | SMB | 3 | 90 | 14 | 97 | oui | oui | OK |
| 21 | 266583 | 20×122 | 42 | SMB | 2 | 134 | 15 | 96 | oui | oui | OK |
| 22 | 266600 | 20×102 | 44 | SMB | 2 | 181 | 15 | 99 | oui | oui | OK |
| 23 | 266617 | 20×114 | 47 | SM- | 2 | 294 | 15 | 99 | oui | oui | OK |
| 24 | 266634 | 20×114 | 42 | SMB | 3 | 98 | 17 | 96 | oui | oui | OK |
| 25 | 266651 | 20×128 | 45 | SMB | 3 | 157 | 17 | 98 | oui | oui | OK |
| 26 | 266668 | 20×110 | 48 | SMB | 2 | 150 | 16 | 97 | oui | oui | OK |
| 27 | 266685 | 20×128 | 51 | SM- | 2 | 437 | 17 | 96 | oui | oui | OK |
| 28 | 266702 | 20×128 | 46 | SMB | 2 | 151 | 16 | 97 | oui | oui | OK |
| 29 | 266719 | 20×116 | 49 | SMB | 3 | 171 | 17 | 96 | oui | oui | OK |
| 30 | 266736 | 21×128 | 51 | SMB | 3 | 65 | 17 | 98 | oui | oui | OK |
| 31 | 266753 | 21×114 | 54 | SMB | 3 | 298 | 16 | 99 | oui | oui | OK |
| 32 | 266770 | 21×128 | 57 | S-- | 2 | 666 | 22 | 97 | oui | oui | OK |
| 33 | 266787 | 21×128 | 52 | SMB | 2 | 260 | 22 | 99 | oui | oui | OK |
| 34 | 266804 | 21×126 | 55 | SMB | 3 | 142 | 22 | 96 | oui | oui | OK |
| 35 | 266821 | 21×128 | 58 | SMB | 3 | 327 | 22 | 98 | oui | oui | OK |
| 36 | 266838 | 21×114 | 61 | SM- | 4 | 434 | 22 | 98 | oui | oui | OK |
| 37 | 266855 | 21×128 | 56 | SMB | 2 | 235 | 22 | 98 | oui | oui | OK |
| 38 | 266872 | 21×128 | 58 | SMB | 2 | 270 | 21 | 99 | oui | oui | OK |
| 39 | 266889 | 21×124 | 61 | SMB | 3 | 305 | 22 | 101 | oui | oui | OK |
| 40 | 266906 | 22×128 | 65 | SM- | 3 | 382 | 23 | 95 | oui | oui | OK |
| 41 | 266923 | 22×112 | 68 | -MB | 2 | 152 | 24 | 99 | oui | oui | OK |
| 42 | 266940 | 22×128 | 63 | SMB | 2 | 488 | 24 | 97 | oui | oui | OK |
| 43 | 266957 | 22×128 | 66 | SMB | 2 | 400 | 24 | 99 | oui | oui | OK |
| 44 | 266974 | 22×124 | 69 | S-B | 2 | 666 | 23 | 98 | oui | oui | OK |
| 45 | 266991 | 22×128 | 72 | -M- | 3 | 233 | 23 | 99 | oui | oui | OK |
| 46 | 267008 | 22×128 | 72 | S-B | 3 | 586 | 23 | 97 | oui | oui | OK |
| 47 | 267025 | 22×110 | 67 | SMB | 2 | 273 | 24 | 96 | oui | oui | OK |
| 48 | 267042 | 22×128 | 70 | SMB | 2 | 614 | 26 | 100 | oui | oui | OK |
| 49 | 267059 | 22×128 | 73 | SMB | 3 | 325 | 26 | 97 | oui | oui | OK |
| 50 | 267076 | 23×122 | 77 | --B | 3 | 65 | 26 | 98 | oui | oui | OK |
| 51 | 267093 | 23×128 | 72 | SMB | 3 | 215 | 26 | 97 | oui | oui | OK |
| 52 | 267110 | 23×110 | 75 | SMB | 2 | 268 | 26 | 99 | oui | oui | OK |
| 53 | 267127 | 23×128 | 78 | SMB | 2 | 828 | 26 | 98 | oui | oui | OK |
| 54 | 267144 | 23×128 | 80 | S-B | 3 | 551 | 25 | 99 | oui | oui | OK |
| 55 | 267161 | 23×120 | 83 | SM- | 3 | 565 | 25 | 97 | oui | oui | OK |
| 56 | 267178 | 23×128 | 78 | SMB | 3 | 483 | 25 | 96 | oui | oui | OK |
| 57 | 267195 | 23×128 | 81 | SMB | 2 | 452 | 26 | 99 | oui | oui | OK |
| 58 | 267212 | 23×128 | 84 | -MB | 2 | 249 | 25 | 97 | oui | oui | OK |
| 59 | 267229 | 23×128 | 80 | SMB | 3 | 396 | 26 | 98 | oui | oui | OK |
| 60 | 267246 | 24×122 | 84 | SMB | 3 | 503 | 25 | 97 | oui | oui | OK |
| 61 | 267263 | 24×128 | 87 | SMB | 3 | 172 | 25 | 97 | oui | oui | OK |
| 62 | 267280 | 24×128 | 87 | SMB | 2 | 129 | 25 | 98 | oui | oui | OK |
| 63 | 267297 | 24×128 | 90 | SM- | 2 | 635 | 25 | 100 | oui | oui | OK |
| 64 | 267314 | 24×128 | 93 | -M- | 2 | 328 | 29 | 101 | oui | oui | OK |
| 65 | 267331 | 24×128 | 88 | SMB | 3 | 246 | 29 | 97 | oui | oui | OK |
| 66 | 267348 | 24×120 | 91 | SMB | 3 | 461 | 30 | 98 | oui | oui | OK |
| 67 | 267365 | 24×128 | 95 | -MB | 2 | 166 | 29 | 98 | oui | oui | OK |
| 68 | 267382 | 24×128 | 98 | S-- | 2 | 1386 | 29 | 99 | oui | oui | OK |
| 69 | 267399 | 24×128 | 93 | SMB | 2 | 395 | 29 | 100 | oui | oui | OK |
| 70 | 267416 | 25×128 | 96 | SMB | 3 | 349 | 29 | 100 | oui | oui | OK |
| 71 | 267433 | 25×118 | 100 | SMB | 3 | 855 | 29 | 98 | oui | oui | OK |
| 72 | 267450 | 25×128 | 103 | --B | 2 | 93 | 29 | 98 | oui | oui | OK |
| 73 | 267467 | 25×128 | 98 | SMB | 2 | 259 | 29 | 95 | oui | oui | OK |
| 74 | 267484 | 25×128 | 101 | SMB | 3 | 927 | 29 | 98 | oui | oui | OK |
| 75 | 267501 | 25×128 | 105 | SMB | 3 | 632 | 30 | 98 | oui | oui | OK |
| 76 | 267518 | 25×118 | 108 | S-- | 3 | 1546 | 29 | 98 | oui | oui | OK |
| 77 | 267535 | 25×128 | 103 | SMB | 3 | 459 | 29 | 98 | oui | oui | OK |
| 78 | 267552 | 25×128 | 111 | -M- | 2 | 397 | 29 | 98 | oui | oui | OK |
| 79 | 267569 | 25×128 | 107 | SMB | 2 | 379 | 29 | 98 | oui | oui | OK |
| 80 | 267586 | 26×128 | 112 | SMB | 3 | 654 | 31 | 98 | oui | oui | OK |
| 81 | 267603 | 26×128 | 115 | S-B | 3 | 836 | 31 | 98 | oui | oui | OK |
| 82 | 267620 | 26×118 | 110 | SMB | 2 | 436 | 31 | 98 | oui | oui | OK |
| 83 | 267637 | 26×128 | 114 | SMB | 2 | 747 | 31 | 96 | oui | oui | OK |
| 84 | 267654 | 26×128 | 117 | SMB | 2 | 614 | 31 | 99 | oui | oui | OK |
| 85 | 267671 | 26×128 | 120 | -M- | 3 | 433 | 31 | 97 | oui | oui | OK |
| 86 | 267688 | 26×128 | 122 | S-- | 3 | 1746 | 31 | 98 | oui | oui | OK |
| 87 | 267705 | 26×116 | 118 | SMB | 2 | 707 | 31 | 96 | oui | oui | OK |
| 88 | 267722 | 26×128 | 121 | SMB | 2 | 568 | 30 | 96 | oui | oui | OK |
| 89 | 267739 | 26×128 | 124 | SM- | 2 | 1230 | 31 | 98 | oui | oui | OK |
| 90 | 267756 | 26×128 | 128 | -M- | 3 | 458 | 32 | 98 | oui | oui | OK |
| 91 | 267773 | 26×128 | 124 | SMB | 3 | 625 | 31 | 98 | oui | oui | OK |
| 92 | 267790 | 26×116 | 127 | SMB | 3 | 519 | 31 | 98 | oui | oui | OK |
| 93 | 267807 | 26×128 | 130 | -MB | 2 | 439 | 31 | 98 | oui | oui | OK |
| 94 | 267824 | 26×128 | 130 | SMB | 2 | 649 | 30 | 97 | oui | oui | OK |
| 95 | 267841 | 26×128 | 134 | --B | 3 | 122 | 30 | 96 | oui | oui | OK |
| 96 | 267858 | 26×126 | 129 | SMB | 3 | 290 | 33 | 96 | oui | oui | OK |
| 97 | 267875 | 26×128 | 132 | SMB | 3 | 859 | 32 | 98 | oui | oui | OK |
| 98 | 267892 | 26×114 | 135 | SMB | 2 | 471 | 32 | 96 | oui | oui | OK |
| 99 | 267909 | 26×128 | 139 | -M- | 2 | 503 | 33 | 98 | oui | oui | OK |
| 100 | 267926 | 26×128 | 135 | SMB | 3 | 937 | 33 | 97 | oui | oui | OK |
| 101 | 267943 | 26×126 | 138 | SMB | 3 | 576 | 31 | 97 | oui | oui | OK |
| 102 | 267960 | 26×128 | 140 | SMB | 3 | 695 | 33 | 98 | oui | oui | OK |
| 103 | 267977 | 26×112 | 144 | S-B | 2 | 1201 | 32 | 97 | oui | oui | OK |
| 104 | 267994 | 26×128 | 147 | -M- | 2 | 528 | 33 | 98 | oui | oui | OK |
| 105 | 268011 | 26×128 | 142 | SMB | 3 | 734 | 32 | 97 | oui | oui | OK |
| 106 | 268028 | 26×124 | 145 | SMB | 3 | 988 | 32 | 97 | oui | oui | OK |
| 107 | 268045 | 26×128 | 149 | -MB | 2 | 164 | 33 | 97 | oui | oui | OK |
| 108 | 268062 | 26×112 | 152 | S-B | 2 | 911 | 33 | 99 | oui | oui | OK |
| 109 | 268079 | 26×128 | 147 | SMB | 2 | 961 | 33 | 98 | oui | oui | OK |
| 110 | 268096 | 26×128 | 149 | SMB | 2 | 573 | 32 | 98 | oui | oui | OK |
| 111 | 268113 | 26×128 | 153 | SMB | 3 | 782 | 33 | 98 | oui | oui | OK |
| 112 | 268130 | 26×124 | 156 | S-B | 3 | 1606 | 32 | 98 | oui | oui | OK |
| 113 | 268147 | 26×128 | 159 | S-- | 2 | 2286 | 33 | 98 | oui | oui | OK |
| 114 | 268164 | 26×112 | 154 | SMB | 2 | 986 | 33 | 97 | oui | oui | OK |
| 115 | 268181 | 26×128 | 158 | SMB | 3 | 625 | 32 | 97 | oui | oui | OK |
| 116 | 268198 | 26×128 | 161 | -MB | 3 | 264 | 33 | 98 | oui | oui | OK |
| 117 | 268215 | 26×124 | 164 | S-- | 3 | 2366 | 32 | 96 | oui | oui | OK |
| 118 | 268232 | 26×128 | 159 | SMB | 2 | 907 | 32 | 97 | oui | oui | OK |
| 119 | 268249 | 26×110 | 162 | SMB | 2 | 837 | 33 | 97 | oui | oui | OK |
| 120 | 268266 | 26×128 | 166 | SMB | 3 | 1004 | 33 | 98 | oui | oui | OK |
| 121 | 268283 | 26×128 | 169 | --B | 3 | 155 | 33 | 96 | oui | oui | OK |
| 122 | 268300 | 26×122 | 164 | SMB | 3 | 900 | 32 | 99 | oui | oui | OK |
| 123 | 268317 | 26×128 | 168 | SMB | 2 | 767 | 32 | 96 | oui | oui | OK |
| 124 | 268334 | 26×110 | 171 | SMB | 2 | 613 | 33 | 98 | oui | oui | OK |
| 125 | 268351 | 26×128 | 174 | SM- | 2 | 1281 | 32 | 97 | oui | oui | OK |
| 126 | 268368 | 26×128 | 169 | SMB | 3 | 1010 | 32 | 98 | oui | oui | OK |
| 127 | 268385 | 26×128 | 178 | -M- | 3 | 643 | 32 | 96 | oui | oui | OK |

## Détail des contrôles

- chargement par `LevelManager` et `GameController` ;
- dimensions, seed et récompense positifs ;
- zones de départ et du cœur ouvertes ;
- corridor relié de bout en bout par recherche en largeur ;
- configuration ennemie, vagues et base construites ;
- rôles (rapide, résistant, distance, soutien) recomptés depuis les vagues et profils vérifiés ;
- trois paliers de boss (seuils 100 %, 66 %, 33 %), télégraphes lisibles, fenêtres de vulnérabilité ;
- récompense adaptée au boss (base de la variante + paliers) créditée à la victoire ;
- ressources générées ;
- activation et destruction du cœur, phase `WON` ;
- récompense de niveau conservée dans l'état de victoire.

Les timings de combat, la difficulté réelle et les trajectoires ne sont pas
prouvés par cette grille ; ils restent documentés comme non vérifiables sans
vidéo ou appareil original.
