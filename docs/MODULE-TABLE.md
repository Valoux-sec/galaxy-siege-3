# Statistiques de modules par niveau (calculées)

Algorithme original : `Player.initModilesTable()` + `ParametersSet.getValues()` + `ParameterRange` ; RNG `Random.g()` amorcé par `type * 12567`.

**Statut : valeurs calculées, à vérifier contre l'affichage du jeu original** (le hangar affiche prix/PV/dégâts/portée/rechargement). La sémantique exacte du débordement `uint` d'AS3 doit être confirmée sur appareil.

La table ci-dessous est la **variante B** (débordement converti en `Number` puis `ToInt32`, conforme à la spécification AS3). La variante A (repli modulo 2³²) est conservée dans `docs/module_stats.json` (clés `A` / `B`) pour comparaison.

Le **prix** ne subit aucun pas aléatoire : `ParametersSet.setPrice()` n'ajoute pas `price` à `all`, il ne croît que par `priceStep()` (addition de `start * max(2, niveau) / 3`).

Les modules standards et les nouvelles armes 60/61/62 sont calculés jusqu'au niveau 20 ; le module fabriqué 50 va jusqu'au niveau 38 ; les types 55, 56 et 57 s'arrêtent à leur plafond propre (3, 1 et 3).

## RIFFLE (type `10`)

| niveau | price | HP | delay | bulletsCount | damage | range |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | 3 | 12 | 90 | 2 | 1 | 135 |
| 2 | 5 | 12 | 59 | 2 | 1 | 135 |
| 3 | 7 | 16 | 39 | 2 | 1 | 135 |
| 4 | 10 | 16 | 25 | 3 | 1 | 135 |
| 5 | 14 | 23 | 25 | 3 | 1 | 165 |
| 6 | 19 | 23 | 17 | 3 | 1 | 165 |
| 7 | 25 | 23 | 11 | 4 | 1 | 165 |
| 8 | 32 | 33 | 8 | 4 | 1 | 165 |
| 9 | 40 | 47 | 8 | 4 | 2 | 165 |
| 10 | 49 | 47 | 8 | 5 | 3 | 165 |
| 11 | 59 | 66 | 8 | 6 | 3 | 165 |
| 12 | 70 | 93 | 8 | 6 | 5 | 165 |
| 13 | 82 | 132 | 8 | 6 | 7 | 165 |
| 14 | 95 | 186 | 8 | 6 | 11 | 165 |
| 15 | 109 | 262 | 8 | 7 | 11 | 165 |
| 16 | 124 | 262 | 8 | 7 | 15 | 195 |
| 17 | 140 | 521 | 8 | 7 | 15 | 195 |
| 18 | 157 | 734 | 8 | 8 | 15 | 195 |
| 19 | 175 | 1035 | 8 | 8 | 15 | 225 |
| 20 | 194 | 1458 | 8 | 8 | 21 | 225 |

## LASER (type `15`)

| niveau | price | range | damage | delay | HP |
| --- | --- | --- | --- | --- | --- |
| 1 | 5 | 210 | 1 | 90 | 5 |
| 2 | 8 | 240 | 1 | 90 | 5 |
| 3 | 11 | 270 | 1 | 90 | 5 |
| 4 | 16 | 300 | 1 | 59 | 5 |
| 5 | 23 | 330 | 1 | 39 | 5 |
| 6 | 31 | 330 | 2 | 39 | 7 |
| 7 | 41 | 330 | 2 | 25 | 9 |
| 8 | 53 | 330 | 5 | 25 | 9 |
| 9 | 66 | 360 | 5 | 17 | 9 |
| 10 | 81 | 390 | 5 | 17 | 13 |
| 11 | 98 | 390 | 7 | 11 | 13 |
| 12 | 116 | 420 | 7 | 8 | 13 |
| 13 | 136 | 450 | 7 | 8 | 19 |
| 14 | 158 | 480 | 11 | 8 | 19 |
| 15 | 181 | 510 | 11 | 8 | 27 |
| 16 | 206 | 540 | 15 | 8 | 27 |
| 17 | 233 | 570 | 21 | 8 | 27 |
| 18 | 261 | 570 | 30 | 8 | 39 |
| 19 | 291 | 600 | 43 | 8 | 39 |
| 20 | 323 | 630 | 43 | 8 | 55 |

## ROCKET (type `30`)

| niveau | price | damage | HP | range | delay |
| --- | --- | --- | --- | --- | --- |
| 1 | 7 | 6 | 5 | 150 | 250 |
| 2 | 11 | 8 | 7 | 150 | 250 |
| 3 | 16 | 11 | 9 | 150 | 250 |
| 4 | 23 | 11 | 13 | 180 | 250 |
| 5 | 32 | 16 | 19 | 180 | 250 |
| 6 | 44 | 23 | 27 | 180 | 250 |
| 7 | 58 | 33 | 39 | 180 | 250 |
| 8 | 74 | 66 | 39 | 180 | 250 |
| 9 | 93 | 93 | 39 | 210 | 250 |
| 10 | 114 | 93 | 77 | 210 | 250 |
| 11 | 137 | 131 | 77 | 210 | 195 |
| 12 | 163 | 260 | 77 | 210 | 195 |
| 13 | 191 | 367 | 109 | 210 | 195 |
| 14 | 221 | 367 | 154 | 240 | 195 |
| 15 | 254 | 517 | 217 | 240 | 195 |
| 16 | 289 | 729 | 217 | 270 | 195 |
| 17 | 326 | 1027 | 306 | 270 | 195 |
| 18 | 366 | 1027 | 431 | 300 | 195 |
| 19 | 408 | 1447 | 607 | 300 | 195 |
| 20 | 452 | 2040 | 607 | 330 | 195 |

Le module garde le châssis de base et un boîtier de lancement (berceau
blindé à rails) : `roquette_base.png` au niveau 1, `roquette_base2.png` à
`roquette_base20.png` aux niveaux 2 à 20 (20 variantes, paliers orange
1-7, cyan 8-14, or 15-20). Le boîtier est réduit à 32 × 30 px (10 px de
marge de chaque côté) et sert de sur-module : il tourne avec la roquette
chargée. Chaque niveau a sa propre roquette HD
(`roquette_niveau1.png` à `roquette_niveau20.png`, 20 PNG distincts,
générés par `tools/build_rocket_launcher_kit.py`) : ogive rouge, paliers
orange/cyan/or, une à trois tuyères, ailerons, canards, boosters et
niveaux de détail croissants. Chargée, la roquette est réduite à 30 px
de long (30 × 7 à 30 × 10) dans le canal du boîtier, soit 30/32 de sa
longueur (l'original utilisait 20/24, `Module_rock` 20 px sur
`ModuleT_rocket` 24 px). En vol, la flamme plasma des niveaux 2 à 20 est
un calque HD séparé (`roquette_flamme.png`, 512 × 256), ancré sur la
tuyère réelle (3 px depuis le bord gauche recadré) ; le niveau 1 n'en a
pas. La roquette ne subit pas le recul du tir.

## CABIN (type `0`)

| niveau | price | HP |
| --- | --- | --- |
| 1 | 45 | 25 |
| 2 | 75 | 49 |
| 3 | 105 | 98 |
| 4 | 150 | 195 |
| 5 | 210 | 388 |
| 6 | 285 | 770 |
| 7 | 375 | 1530 |
| 8 | 480 | 3038 |
| 9 | 600 | 6032 |
| 10 | 735 | 11976 |
| 11 | 885 | 23777 |
| 12 | 1050 | 47204 |
| 13 | 1230 | 93713 |
| 14 | 1425 | 186048 |
| 15 | 1635 | 369358 |
| 16 | 1860 | 733279 |
| 17 | 2100 | 1455766 |
| 18 | 2355 | 2890106 |
| 19 | 2625 | 5737672 |
| 20 | 2910 | 11390892 |

## CABIN_1 (type `1`)

| niveau | price | HP |
| --- | --- | --- |
| 1 | 5 | 7 |
| 2 | 8 | 13 |
| 3 | 11 | 27 |
| 4 | 16 | 54 |
| 5 | 23 | 108 |
| 6 | 31 | 215 |
| 7 | 41 | 428 |
| 8 | 53 | 850 |
| 9 | 66 | 1689 |
| 10 | 81 | 3353 |
| 11 | 98 | 6657 |
| 12 | 116 | 13217 |
| 13 | 136 | 26239 |
| 14 | 158 | 52093 |
| 15 | 181 | 103420 |
| 16 | 206 | 205318 |
| 17 | 233 | 407614 |
| 18 | 261 | 809229 |
| 19 | 291 | 1606548 |
| 20 | 323 | 3189449 |

## CABIN_2 (type `2`)

| niveau | price | HP |
| --- | --- | --- |
| 1 | 5 | 8 |
| 2 | 8 | 15 |
| 3 | 11 | 31 |
| 4 | 16 | 62 |
| 5 | 23 | 124 |
| 6 | 31 | 246 |
| 7 | 41 | 489 |
| 8 | 53 | 972 |
| 9 | 66 | 1930 |
| 10 | 81 | 3832 |
| 11 | 98 | 7608 |
| 12 | 116 | 15105 |
| 13 | 136 | 29988 |
| 14 | 158 | 59535 |
| 15 | 181 | 118194 |
| 16 | 206 | 234649 |
| 17 | 233 | 465845 |
| 18 | 261 | 924833 |
| 19 | 291 | 1836055 |
| 20 | 323 | 3645085 |

## CABIN_3 (type `3`)

| niveau | price | HP |
| --- | --- | --- |
| 1 | 5 | 6 |
| 2 | 8 | 11 |
| 3 | 11 | 23 |
| 4 | 16 | 46 |
| 5 | 23 | 93 |
| 6 | 31 | 185 |
| 7 | 41 | 367 |
| 8 | 53 | 729 |
| 9 | 66 | 1447 |
| 10 | 81 | 2874 |
| 11 | 98 | 5706 |
| 12 | 116 | 11329 |
| 13 | 136 | 22491 |
| 14 | 158 | 44651 |
| 15 | 181 | 88645 |
| 16 | 206 | 175987 |
| 17 | 233 | 349384 |
| 18 | 261 | 693625 |
| 19 | 291 | 1377041 |
| 20 | 323 | 2733814 |

## FUEL (type `5`)

| niveau | price | fuel | HP |
| --- | --- | --- | --- |
| 1 | 3 | 5 | 4 |
| 2 | 5 | 7 | 5 |
| 3 | 7 | 9 | 7 |
| 4 | 10 | 19 | 7 |
| 5 | 14 | 39 | 7 |
| 6 | 19 | 55 | 11 |
| 7 | 25 | 77 | 15 |
| 8 | 32 | 154 | 15 |
| 9 | 40 | 217 | 22 |
| 10 | 49 | 306 | 31 |
| 11 | 59 | 431 | 44 |
| 12 | 70 | 856 | 44 |
| 13 | 82 | 856 | 87 |
| 14 | 95 | 1206 | 123 |
| 15 | 109 | 1700 | 173 |
| 16 | 124 | 2395 | 244 |
| 17 | 140 | 4755 | 244 |
| 18 | 157 | 6700 | 345 |
| 19 | 175 | 9440 | 486 |
| 20 | 194 | 13302 | 685 |

Les dix niveaux utilisent `fuellevel1.png` à `fuellevel10.png`. L'art reste
en haute résolution ; la couche de dessin l'ajuste dans une boîte de
50 × 48 px visibles, comme les boucliers. Le fond sombre et le liquide sont
des masques de 256 px au plus, dessinés à la même taille que l'art.

Capture reproductible de l'aperçu ×3 en 1280 × 720 :
`godot --path . res://scenes/fuel_preview_capture.tscn` (sans `--headless`).

## SHIELD (type `20`)

| niveau | price | HP | range |
| --- | --- | --- | --- |
| 1 | 5 | 25 | 40 |
| 2 | 8 | 25 | 60 |
| 3 | 11 | 34 | 70 |
| 4 | 16 | 46 | 80 |
| 5 | 23 | 87 | 80 |
| 6 | 31 | 163 | 80 |
| 7 | 41 | 224 | 90 |
| 8 | 53 | 306 | 100 |
| 9 | 66 | 419 | 110 |
| 10 | 81 | 574 | 120 |
| 11 | 98 | 785 | 130 |
| 12 | 116 | 1074 | 140 |
| 13 | 136 | 1470 | 150 |
| 14 | 158 | 2011 | 160 |
| 15 | 181 | 3765 | 160 |
| 16 | 206 | 5151 | 170 |
| 17 | 233 | 7047 | 180 |
| 18 | 261 | 13191 | 180 |
| 19 | 291 | 18047 | 190 |
| 20 | 323 | 24690 | 200 |

Les dix niveaux utilisent l'art fourni `shield1.png` à `shield10.png`
(50 px visibles sur le châssis du module). Le PROTOSHIELD ci-dessous a son
propre art fourni aux niveaux 1 à 5.

## SHIELD2 (type `40`)

| niveau | price | HP | range |
| --- | --- | --- | --- |
| 1 | 90 | 600 | 80 |
| 2 | 150 | 600 | 100 |
| 3 | 210 | 820 | 110 |
| 4 | 300 | 1536 | 110 |
| 5 | 420 | 2101 | 120 |
| 6 | 570 | 3934 | 120 |
| 7 | 750 | 5382 | 130 |
| 8 | 960 | 10074 | 130 |
| 9 | 1200 | 13782 | 140 |
| 10 | 1470 | 25796 | 140 |
| 11 | 1770 | 35292 | 150 |
| 12 | 2100 | 48283 | 160 |
| 13 | 2460 | 66057 | 170 |
| 14 | 2850 | 123638 | 170 |
| 15 | 3270 | 169150 | 180 |
| 16 | 3720 | 231414 | 190 |
| 17 | 4200 | 316597 | 200 |
| 18 | 4710 | 433137 | 210 |
| 19 | 5250 | 592575 | 220 |
| 20 | 5820 | 810702 | 230 |

Les niveaux 1 à 5 utilisent `protoshield1.png` à `protoshield5.png`
(50 px visibles sur le châssis du module) ; les niveaux 6 à 10, sans PNG
fourni, gardent l'art généré.

## GRABBER (type `25`)

| niveau | price | capacity | range | HP |
| --- | --- | --- | --- | --- |
| 1 | 8 | 6 | 90 | 5 |
| 2 | 13 | 12 | 160 | 5 |
| 3 | 18 | 24 | 230 | 5 |
| 4 | 26 | 49 | 300 | 5 |
| 5 | 37 | 100 | 370 | 5 |
| 6 | 50 | 203 | 440 | 5 |
| 7 | 66 | 410 | 510 | 5 |
| 8 | 85 | 830 | 580 | 5 |
| 9 | 106 | 1679 | 650 | 5 |
| 10 | 130 | 3397 | 720 | 5 |
| 11 | 157 | 6871 | 790 | 5 |
| 12 | 186 | 13897 | 860 | 5 |
| 13 | 218 | 28106 | 930 | 5 |
| 14 | 253 | 56846 | 1000 | 5 |
| 15 | 290 | 114971 | 1070 | 5 |
| 16 | 330 | 232530 | 1140 | 5 |
| 17 | 373 | 470292 | 1210 | 5 |
| 18 | 418 | 951165 | 1280 | 5 |
| 19 | 466 | 1923733 | 1350 | 5 |
| 20 | 517 | 3890749 | 1420 | 5 |

Le niveau 1 utilise la pince fermée fournie `grabberferme.png` ; la pince
ouverte `grabberouvert.png` sert pendant la sortie. L'art 886×1152 est
conservé, recadré sur son alpha et dessiné à 50 px de haut, réduit de moitié
au niveau 1 (25 px). La pince est fermée au repos, pendant la prise et pendant
le retour, ouverte pendant la sortie. Le niveau 1 ajoute le fil
`filgrabber.png` (1152×864). Les niveaux 2-3 utilisent les drones HD
`grabber2.png` et `grabber3.png` (264×264, taille logique 33×33, échelle 1) :
un drone au niveau 2, deux au niveau 3. Leur flamme
`grabber_flamme.png` est animée par `state.time_frames` et ancrée sur la
tuyère, mais seulement en vol (`GameView._draw_grabbers`) : à l'arrêt, les
drones n'ont aucune flamme (couches statiques, hangar, boutique, atelier,
lab) ; elle remplace l'ancienne animation 107 statique. Les niveaux 4 à 20
utilisent l'aimant fourni, immobile.

Pendant le retour, la ressource tenue est dessinée au-dessus de la pince, au
niveau de ses pointes visibles au niveau 1 (9,1 px du centre), et à x = 15
pour les drones 2-3. `grabber-hold.png` et `detail-grabber-hold.png`
montrent la prise du niveau 1 ; les captures de contrôle des drones 2-3 sont
décrites dans `docs/audit/VISUAL.md`.

## ALIENGUN (type `35`)

| niveau | price | HP | delay | bulletsCount | damage | range |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | 14 | 10 | 90 | 2 | 2 | 180 |
| 2 | 23 | 10 | 59 | 3 | 2 | 180 |
| 3 | 32 | 14 | 39 | 3 | 2 | 180 |
| 4 | 46 | 19 | 39 | 4 | 2 | 180 |
| 5 | 65 | 19 | 25 | 4 | 2 | 180 |
| 6 | 88 | 19 | 17 | 4 | 3 | 180 |
| 7 | 116 | 19 | 17 | 5 | 5 | 180 |
| 8 | 149 | 27 | 11 | 5 | 5 | 180 |
| 9 | 186 | 27 | 11 | 5 | 11 | 180 |
| 10 | 228 | 39 | 11 | 6 | 11 | 180 |
| 11 | 275 | 39 | 8 | 6 | 15 | 180 |
| 12 | 326 | 78 | 8 | 6 | 15 | 180 |
| 13 | 382 | 110 | 8 | 6 | 22 | 180 |
| 14 | 443 | 155 | 8 | 6 | 22 | 210 |
| 15 | 508 | 155 | 8 | 7 | 31 | 210 |
| 16 | 578 | 218 | 8 | 8 | 31 | 210 |
| 17 | 653 | 308 | 8 | 8 | 43 | 210 |
| 18 | 732 | 434 | 8 | 8 | 61 | 210 |
| 19 | 816 | 434 | 8 | 9 | 86 | 210 |
| 20 | 905 | 612 | 8 | 9 | 122 | 210 |

## PLASMA (type `36`)

| niveau | price | damage | range | HP | delay | bulletsCount |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | 14 | 10 | 220 | 20 | 70 | 2 |
| 2 | 23 | 14 | 220 | 28 | 70 | 2 |
| 3 | 32 | 14 | 220 | 39 | 46 | 2 |
| 4 | 46 | 14 | 220 | 78 | 46 | 2 |
| 5 | 65 | 19 | 220 | 111 | 46 | 2 |
| 6 | 88 | 27 | 220 | 156 | 46 | 2 |
| 7 | 116 | 27 | 250 | 220 | 46 | 2 |
| 8 | 149 | 39 | 280 | 220 | 46 | 2 |
| 9 | 186 | 55 | 280 | 310 | 46 | 2 |
| 10 | 228 | 55 | 310 | 437 | 46 | 2 |
| 11 | 275 | 55 | 340 | 616 | 46 | 2 |
| 12 | 326 | 78 | 370 | 616 | 46 | 2 |
| 13 | 382 | 110 | 370 | 869 | 46 | 2 |
| 14 | 443 | 155 | 370 | 869 | 46 | 3 |
| 15 | 508 | 218 | 400 | 869 | 46 | 3 |
| 16 | 578 | 308 | 430 | 869 | 46 | 3 |
| 17 | 653 | 308 | 460 | 1224 | 46 | 3 |
| 18 | 732 | 308 | 490 | 1224 | 46 | 4 |
| 19 | 816 | 308 | 520 | 1224 | 30 | 4 |
| 20 | 905 | 612 | 520 | 1224 | 30 | 4 |

## CRAFTED (type `50`)

_Module spécial : prix/PV définis par `Module.updateView()`._

## RAILGUN (type `60`)

| niveau | price | HP | delay | damage | range |
| --- | --- | --- | --- | --- | --- |
| 1 | 18 | 14 | 160 | 8 | 260 |
| 2 | 30 | 27 | 160 | 8 | 260 |
| 3 | 42 | 39 | 160 | 11 | 260 |
| 4 | 60 | 55 | 160 | 15 | 260 |
| 5 | 84 | 55 | 119 | 22 | 260 |
| 6 | 114 | 109 | 119 | 22 | 260 |
| 7 | 150 | 109 | 119 | 44 | 260 |
| 8 | 192 | 154 | 119 | 62 | 260 |
| 9 | 240 | 306 | 119 | 62 | 260 |
| 10 | 294 | 431 | 89 | 62 | 260 |
| 11 | 354 | 608 | 89 | 88 | 260 |
| 12 | 420 | 857 | 89 | 124 | 260 |
| 13 | 492 | 1207 | 89 | 175 | 260 |
| 14 | 570 | 1207 | 89 | 347 | 260 |
| 15 | 654 | 1701 | 89 | 347 | 290 |
| 16 | 744 | 2397 | 89 | 489 | 290 |
| 17 | 840 | 3378 | 67 | 489 | 290 |
| 18 | 942 | 3378 | 50 | 489 | 320 |
| 19 | 1050 | 3378 | 50 | 972 | 320 |
| 20 | 1164 | 4760 | 50 | 972 | 350 |

## SCATTER (type `61`)

| niveau | price | HP | delay | damage | range | pellets |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | 16 | 10 | 120 | 3 | 110 | 3 |
| 2 | 26 | 14 | 89 | 3 | 110 | 3 |
| 3 | 37 | 19 | 67 | 3 | 110 | 3 |
| 4 | 53 | 27 | 50 | 3 | 110 | 3 |
| 5 | 74 | 39 | 50 | 4 | 110 | 3 |
| 6 | 101 | 55 | 37 | 4 | 110 | 3 |
| 7 | 133 | 55 | 37 | 5 | 110 | 3 |
| 8 | 170 | 78 | 37 | 8 | 110 | 3 |
| 9 | 213 | 78 | 37 | 11 | 140 | 3 |
| 10 | 261 | 110 | 28 | 11 | 140 | 3 |
| 11 | 314 | 110 | 21 | 16 | 140 | 3 |
| 12 | 373 | 110 | 15 | 16 | 140 | 4 |
| 13 | 437 | 155 | 11 | 16 | 140 | 4 |
| 14 | 506 | 218 | 8 | 16 | 140 | 4 |
| 15 | 581 | 308 | 8 | 16 | 140 | 4 |
| 16 | 661 | 308 | 8 | 23 | 170 | 4 |
| 17 | 746 | 434 | 8 | 33 | 170 | 4 |
| 18 | 837 | 612 | 8 | 33 | 200 | 4 |
| 19 | 933 | 612 | 8 | 46 | 230 | 4 |
| 20 | 1034 | 862 | 8 | 65 | 230 | 4 |

## TESLA (type `62`)

| niveau | price | HP | delay | damage | range | chain |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | 20 | 12 | 110 | 4 | 170 | 2 |
| 2 | 33 | 16 | 110 | 4 | 200 | 2 |
| 3 | 46 | 23 | 82 | 4 | 200 | 2 |
| 4 | 66 | 33 | 61 | 4 | 200 | 2 |
| 5 | 93 | 33 | 46 | 4 | 200 | 2 |
| 6 | 126 | 33 | 34 | 5 | 200 | 2 |
| 7 | 166 | 47 | 34 | 7 | 200 | 2 |
| 8 | 213 | 47 | 26 | 7 | 230 | 2 |
| 9 | 266 | 66 | 26 | 11 | 230 | 2 |
| 10 | 326 | 66 | 19 | 15 | 230 | 2 |
| 11 | 393 | 93 | 19 | 22 | 230 | 2 |
| 12 | 466 | 132 | 14 | 22 | 230 | 2 |
| 13 | 546 | 132 | 14 | 22 | 260 | 3 |
| 14 | 633 | 132 | 10 | 31 | 260 | 3 |
| 15 | 726 | 186 | 10 | 31 | 290 | 3 |
| 16 | 826 | 370 | 10 | 31 | 290 | 3 |
| 17 | 933 | 521 | 8 | 31 | 290 | 3 |
| 18 | 1046 | 521 | 8 | 44 | 290 | 3 |
| 19 | 1166 | 734 | 8 | 62 | 290 | 3 |
| 20 | 1293 | 1035 | 8 | 87 | 290 | 3 |

## NUKE (type `55`)

_Module spécial : prix/PV définis par `Module.updateView()`._

## HEAL (type `56`)

_Module spécial : prix/PV définis par `Module.updateView()`._

## CALL (type `57`)

_Module spécial : prix/PV définis par `Module.updateView()`._

