# Grille de validation des 128 niveaux

Générée par `tools/render_level_audit.py` depuis `docs/audit/levels.json`.
La colonne **Victoire** signifie qu'un projectile de test a suivi le même
chemin de collision qu'un tir de joueur et détruit le cœur activé ; le
vaisseau est placé à son point de départ par l'outil, donc ce n'est pas un
parcours manuel complet. **Présence** : S = petit, M = moyen, B = grand ;
`---` signifie qu'aucune taille n'est active dans `Galaxy.generate`.

- Version : **0.10.0**
- Niveaux audités : **128**
- Niveaux conformes à l'audit automatisé : **128**
- Échecs : **0**
- Les 128 niveaux planifient tous au moins un ennemi de vague en plus
  de la base.

| Niveau | Y | Seed | Taille | Récompense | Présence | Vagues | Ennemis prévus | Boss | Ressources | Corridor | Victoire | État |
| ---: | ---: | ---: | --- | ---: | :---: | ---: | ---: | ---: | ---: | :---: | :---: | :---: |
| 0 | 0 | 266226 | 18×42 | 21 | S-- | 3 | 26 | 0 | 7 | oui | oui | OK |
| 1 | 1 | 268068 | 18×52 | 17 | S-- | 3 | 46 | 0 | 17 | oui | oui | OK |
| 2 | -1 | 264435 | 18×56 | 19 | SM- | 2 | 48 | 2 | 20 | oui | oui | OK |
| 3 | -2 | 262627 | 18×58 | 20 | SM- | 3 | 44 | 2 | 19 | oui | oui | OK |
| 4 | 0 | 266294 | 18×60 | 25 | S-B | 3 | 46 | 4 | 96 | oui | oui | OK |
| 5 | -2 | 262661 | 18×68 | 26 | SM- | 2 | 96 | 4 | 96 | oui | oui | OK |
| 6 | 2 | 269978 | 18×64 | 23 | SMB | 3 | 44 | 5 | 97 | oui | oui | OK |
| 7 | 2 | 269995 | 18×70 | 26 | SMB | 2 | 79 | 5 | 95 | oui | oui | OK |
| 8 | 2 | 270012 | 18×76 | 29 | SM- | 2 | 129 | 9 | 98 | oui | oui | OK |
| 9 | 2 | 270029 | 18×70 | 32 | --B | 2 | 14 | 9 | 98 | oui | oui | OK |
| 10 | 1 | 268221 | 19×78 | 27 | SMB | 2 | 103 | 11 | 97 | oui | oui | OK |
| 11 | -1 | 264588 | 19×78 | 28 | SMB | 3 | 129 | 11 | 97 | oui | oui | OK |
| 12 | 1 | 268255 | 19×74 | 33 | SMB | 3 | 152 | 11 | 99 | oui | oui | OK |
| 13 | 0 | 266447 | 19×86 | 36 | SM- | 2 | 199 | 11 | 98 | oui | oui | OK |
| 14 | -2 | 262814 | 19×96 | 38 | --B | 3 | 21 | 11 | 97 | oui | oui | OK |
| 15 | 0 | 266481 | 19×86 | 39 | -M- | 3 | 83 | 11 | 97 | oui | oui | OK |
| 16 | 2 | 270148 | 19×86 | 35 | SMB | 3 | 79 | 15 | 96 | oui | oui | OK |
| 17 | 0 | 266515 | 19×106 | 37 | SMB | 2 | 75 | 14 | 99 | oui | oui | OK |
| 18 | 2 | 270182 | 19×98 | 41 | -M- | 2 | 98 | 14 | 97 | oui | oui | OK |
| 19 | 0 | 266549 | 19×94 | 43 | S-B | 3 | 196 | 14 | 97 | oui | oui | OK |
| 20 | -1 | 264741 | 20×100 | 39 | SMB | 3 | 162 | 15 | 98 | oui | oui | OK |
| 21 | 1 | 268408 | 20×128 | 41 | SMB | 2 | 137 | 15 | 99 | oui | oui | OK |
| 22 | -1 | 264775 | 20×110 | 46 | S-B | 3 | 346 | 15 | 98 | oui | oui | OK |
| 23 | -2 | 262967 | 20×120 | 47 | -M- | 3 | 123 | 15 | 98 | oui | oui | OK |
| 24 | -2 | 262984 | 20×128 | 49 | --B | 2 | 33 | 16 | 99 | oui | oui | OK |
| 25 | 1 | 268476 | 20×110 | 45 | SMB | 2 | 187 | 16 | 98 | oui | oui | OK |
| 26 | 0 | 266668 | 20×110 | 48 | SMB | 2 | 150 | 16 | 97 | oui | oui | OK |
| 27 | 2 | 270335 | 20×128 | 45 | SMB | 3 | 167 | 17 | 98 | oui | oui | OK |
| 28 | 0 | 266702 | 20×128 | 46 | SMB | 2 | 151 | 16 | 97 | oui | oui | OK |
| 29 | 2 | 270369 | 20×110 | 48 | SMB | 2 | 171 | 17 | 97 | oui | oui | OK |
| 30 | 1 | 268561 | 21×128 | 52 | SMB | 2 | 224 | 17 | 98 | oui | oui | OK |
| 31 | -1 | 264928 | 21×128 | 54 | SMB | 3 | 106 | 16 | 96 | oui | oui | OK |
| 32 | -1 | 264945 | 21×122 | 57 | S-B | 3 | 321 | 22 | 98 | oui | oui | OK |
| 33 | -2 | 263137 | 21×128 | 59 | --B | 3 | 45 | 21 | 100 | oui | oui | OK |
| 34 | 1 | 268629 | 21×128 | 56 | SMB | 2 | 238 | 21 | 97 | oui | oui | OK |
| 35 | -2 | 263171 | 21×128 | 57 | SMB | 2 | 84 | 22 | 97 | oui | oui | OK |
| 36 | 2 | 270488 | 21×128 | 61 | -M- | 3 | 187 | 22 | 100 | oui | oui | OK |
| 37 | 0 | 266855 | 21×128 | 56 | SMB | 2 | 235 | 22 | 98 | oui | oui | OK |
| 38 | 2 | 270522 | 21×128 | 59 | SMB | 2 | 516 | 22 | 98 | oui | oui | OK |
| 39 | 0 | 266889 | 21×124 | 61 | SMB | 3 | 305 | 22 | 101 | oui | oui | OK |
| 40 | -1 | 265081 | 22×128 | 63 | SMB | 2 | 298 | 24 | 100 | oui | oui | OK |
| 41 | -1 | 265098 | 22×128 | 66 | S-B | 3 | 321 | 24 | 98 | oui | oui | OK |
| 42 | 2 | 270590 | 22×128 | 64 | SMB | 3 | 164 | 24 | 97 | oui | oui | OK |
| 43 | 1 | 268782 | 22×116 | 66 | SMB | 3 | 421 | 23 | 98 | oui | oui | OK |
| 44 | -2 | 263324 | 22×128 | 68 | SMB | 3 | 219 | 24 | 98 | oui | oui | OK |
| 45 | 1 | 268816 | 22×128 | 71 | SM- | 2 | 452 | 24 | 97 | oui | oui | OK |
| 46 | 0 | 267008 | 22×128 | 72 | S-B | 3 | 586 | 23 | 97 | oui | oui | OK |
| 47 | 2 | 270675 | 22×128 | 69 | SMB | 3 | 345 | 24 | 97 | oui | oui | OK |
| 48 | 0 | 267042 | 22×128 | 70 | SMB | 2 | 614 | 26 | 100 | oui | oui | OK |
| 49 | -1 | 265234 | 22×128 | 74 | S-B | 2 | 376 | 26 | 99 | oui | oui | OK |
| 50 | -1 | 265251 | 23×128 | 78 | -MB | 2 | 216 | 26 | 98 | oui | oui | OK |
| 51 | 2 | 270743 | 23×128 | 74 | SMB | 3 | 272 | 25 | 97 | oui | oui | OK |
| 52 | -1 | 265285 | 23×128 | 76 | SMB | 3 | 433 | 25 | 98 | oui | oui | OK |
| 53 | -2 | 263477 | 23×128 | 77 | SMB | 3 | 312 | 26 | 100 | oui | oui | OK |
| 54 | 1 | 268969 | 23×112 | 80 | S-B | 3 | 416 | 26 | 97 | oui | oui | OK |
| 55 | -2 | 263511 | 23×128 | 83 | S-- | 2 | 1126 | 25 | 98 | oui | oui | OK |
| 56 | 2 | 270828 | 23×128 | 80 | SMB | 3 | 606 | 26 | 98 | oui | oui | OK |
| 57 | 0 | 267195 | 23×128 | 81 | SMB | 2 | 452 | 26 | 99 | oui | oui | OK |
| 58 | 0 | 267212 | 23×128 | 84 | -MB | 2 | 249 | 25 | 97 | oui | oui | OK |
| 59 | -1 | 265404 | 23×118 | 86 | -M- | 2 | 303 | 26 | 98 | oui | oui | OK |
| 60 | 2 | 270896 | 24×128 | 82 | SMB | 2 | 374 | 25 | 99 | oui | oui | OK |
| 61 | -1 | 265438 | 24×128 | 85 | SMB | 3 | 826 | 26 | 96 | oui | oui | OK |
| 62 | 2 | 270930 | 24×128 | 88 | SMB | 3 | 288 | 25 | 96 | oui | oui | OK |
| 63 | 1 | 269122 | 24×128 | 91 | -MB | 3 | 182 | 26 | 99 | oui | oui | OK |
| 64 | -2 | 263664 | 24×128 | 86 | SMB | 3 | 418 | 30 | 98 | oui | oui | OK |
| 65 | 1 | 269156 | 24×128 | 89 | SMB | 2 | 510 | 29 | 97 | oui | oui | OK |
| 66 | 0 | 267348 | 24×120 | 91 | SMB | 3 | 461 | 30 | 98 | oui | oui | OK |
| 67 | 0 | 267365 | 24×128 | 95 | -MB | 2 | 166 | 29 | 98 | oui | oui | OK |
| 68 | -2 | 263732 | 24×114 | 97 | S-- | 3 | 1386 | 30 | 98 | oui | oui | OK |
| 69 | 2 | 271049 | 24×124 | 93 | SMB | 2 | 581 | 28 | 97 | oui | oui | OK |
| 70 | -1 | 265591 | 25×128 | 97 | SMB | 2 | 433 | 30 | 99 | oui | oui | OK |
| 71 | 2 | 271083 | 25×112 | 101 | -MB | 3 | 195 | 29 | 98 | oui | oui | OK |
| 72 | -1 | 265625 | 25×128 | 102 | -MB | 3 | 359 | 29 | 99 | oui | oui | OK |
| 73 | -2 | 263817 | 25×112 | 105 | --B | 3 | 94 | 28 | 100 | oui | oui | OK |
| 74 | 1 | 269309 | 25×128 | 101 | SMB | 3 | 465 | 28 | 98 | oui | oui | OK |
| 75 | 1 | 269326 | 25×110 | 105 | SMB | 3 | 620 | 29 | 96 | oui | oui | OK |
| 76 | 0 | 267518 | 25×118 | 108 | S-- | 3 | 1546 | 29 | 98 | oui | oui | OK |
| 77 | -2 | 263885 | 25×128 | 110 | -M- | 2 | 393 | 28 | 98 | oui | oui | OK |
| 78 | 0 | 267552 | 25×128 | 111 | -M- | 2 | 397 | 29 | 98 | oui | oui | OK |
| 79 | -1 | 265744 | 25×128 | 109 | SMB | 2 | 496 | 28 | 97 | oui | oui | OK |
| 80 | 2 | 271236 | 26×124 | 113 | -MB | 2 | 242 | 31 | 99 | oui | oui | OK |
| 81 | -1 | 265778 | 26×128 | 115 | -M- | 3 | 412 | 30 | 97 | oui | oui | OK |
| 82 | 2 | 271270 | 26×112 | 111 | SMB | 3 | 769 | 30 | 99 | oui | oui | OK |
| 83 | -1 | 265812 | 26×126 | 114 | SMB | 3 | 459 | 31 | 99 | oui | oui | OK |
| 84 | 1 | 269479 | 26×128 | 118 | SM- | 3 | 1184 | 31 | 96 | oui | oui | OK |
| 85 | -1 | 265846 | 26×114 | 120 | -M- | 2 | 432 | 31 | 97 | oui | oui | OK |
| 86 | -2 | 264038 | 26×128 | 121 | -M- | 2 | 437 | 32 | 98 | oui | oui | OK |
| 87 | 0 | 267705 | 26×116 | 118 | SMB | 2 | 707 | 31 | 96 | oui | oui | OK |
| 88 | -2 | 264072 | 26×128 | 120 | SMB | 3 | 925 | 30 | 98 | oui | oui | OK |
| 89 | 2 | 271389 | 26×128 | 125 | --B | 2 | 114 | 30 | 98 | oui | oui | OK |
| 90 | 2 | 271406 | 26×122 | 121 | SMB | 2 | 548 | 31 | 96 | oui | oui | OK |
| 91 | 2 | 271423 | 26×128 | 125 | SMB | 2 | 478 | 31 | 101 | oui | oui | OK |
| 92 | 2 | 271440 | 26×128 | 125 | SMB | 3 | 726 | 31 | 99 | oui | oui | OK |
| 93 | 1 | 269632 | 26×128 | 128 | SMB | 3 | 368 | 30 | 97 | oui | oui | OK |
| 94 | -1 | 265999 | 26×124 | 131 | -MB | 2 | 232 | 31 | 96 | oui | oui | OK |
| 95 | 1 | 269666 | 26×128 | 135 | --B | 3 | 122 | 31 | 100 | oui | oui | OK |
| 96 | 0 | 267858 | 26×126 | 129 | SMB | 3 | 290 | 33 | 96 | oui | oui | OK |
| 97 | -2 | 264225 | 26×128 | 131 | SMB | 2 | 754 | 32 | 97 | oui | oui | OK |
| 98 | 0 | 267892 | 26×114 | 135 | SMB | 2 | 471 | 32 | 96 | oui | oui | OK |
| 99 | 2 | 271559 | 26×128 | 140 | SM- | 2 | 737 | 33 | 97 | oui | oui | OK |
| 100 | 0 | 267926 | 26×128 | 135 | SMB | 3 | 937 | 33 | 97 | oui | oui | OK |
| 101 | 2 | 271593 | 26×118 | 138 | SMB | 2 | 504 | 32 | 98 | oui | oui | OK |
| 102 | 0 | 267960 | 26×128 | 140 | SMB | 3 | 695 | 33 | 98 | oui | oui | OK |
| 103 | -1 | 266152 | 26×128 | 145 | SM- | 3 | 628 | 33 | 99 | oui | oui | OK |
| 104 | 1 | 269819 | 26×128 | 147 | --B | 3 | 134 | 33 | 97 | oui | oui | OK |
| 105 | -1 | 266186 | 26×122 | 141 | SMB | 2 | 1103 | 33 | 98 | oui | oui | OK |
| 106 | -2 | 264378 | 26×128 | 144 | SMB | 2 | 784 | 32 | 97 | oui | oui | OK |
| 107 | -2 | 264395 | 26×128 | 148 | SMB | 2 | 486 | 33 | 98 | oui | oui | OK |
| 108 | -2 | 264412 | 26×118 | 151 | S-- | 3 | 2186 | 32 | 100 | oui | oui | OK |
| 109 | 0 | 268079 | 26×128 | 147 | SMB | 2 | 961 | 33 | 98 | oui | oui | OK |
| 110 | 2 | 271746 | 26×128 | 150 | SMB | 2 | 882 | 33 | 98 | oui | oui | OK |
| 111 | 0 | 268113 | 26×128 | 153 | SMB | 3 | 782 | 33 | 98 | oui | oui | OK |
| 112 | 2 | 271780 | 26×118 | 157 | S-- | 3 | 2266 | 33 | 98 | oui | oui | OK |
| 113 | 1 | 269972 | 26×126 | 152 | SMB | 3 | 375 | 33 | 98 | oui | oui | OK |
| 114 | -1 | 266339 | 26×128 | 154 | SMB | 2 | 698 | 32 | 98 | oui | oui | OK |
| 115 | 1 | 270006 | 26×114 | 159 | SMB | 3 | 715 | 32 | 98 | oui | oui | OK |
| 116 | -2 | 264548 | 26×128 | 160 | SMB | 2 | 705 | 33 | 99 | oui | oui | OK |
| 117 | 1 | 270040 | 26×128 | 162 | -MB | 2 | 485 | 32 | 97 | oui | oui | OK |
| 118 | -2 | 264582 | 26×128 | 158 | SMB | 2 | 493 | 33 | 97 | oui | oui | OK |
| 119 | 2 | 271899 | 26×128 | 163 | SMB | 2 | 591 | 32 | 97 | oui | oui | OK |
| 120 | 0 | 268266 | 26×128 | 166 | SMB | 3 | 1004 | 33 | 98 | oui | oui | OK |
| 121 | 2 | 271933 | 26×128 | 170 | -M- | 2 | 613 | 34 | 97 | oui | oui | OK |
| 122 | 1 | 270125 | 26×128 | 164 | SMB | 2 | 792 | 33 | 98 | oui | oui | OK |
| 123 | -1 | 266492 | 26×128 | 166 | SMB | 3 | 992 | 32 | 98 | oui | oui | OK |
| 124 | -1 | 266509 | 26×128 | 169 | SMB | 3 | 775 | 33 | 97 | oui | oui | OK |
| 125 | -1 | 266526 | 26×128 | 172 | SMB | 2 | 795 | 33 | 98 | oui | oui | OK |
| 126 | 1 | 270193 | 26×112 | 176 | S-- | 2 | 2546 | 33 | 97 | oui | oui | OK |
| 127 | -2 | 264735 | 26×128 | 172 | SMB | 2 | 325 | 32 | 97 | oui | oui | OK |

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
