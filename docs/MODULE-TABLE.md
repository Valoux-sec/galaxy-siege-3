# Statistiques de modules par niveau (calculées)

Algorithme original : `Player.initModilesTable()` + `ParametersSet.getValues()` + `ParameterRange` ; RNG `Random.g()` amorcé par `type * 12567`.

**Statut : valeurs calculées, à vérifier contre l'affichage du jeu original** (le hangar affiche prix/PV/dégâts/portée/rechargement). La sémantique exacte du débordement `uint` d'AS3 doit être confirmée sur appareil.

La table ci-dessous est la **variante B** (débordement converti en `Number` puis `ToInt32`, conforme à la spécification AS3). La variante A (repli modulo 2³²) est conservée dans `docs/module_stats.json` (clés `A` / `B`) pour comparaison.

Le **prix** ne subit aucun pas aléatoire : `ParametersSet.setPrice()` n'ajoute pas `price` à `all`, il ne croît que par `priceStep()` (addition de `start * max(2, niveau) / 3`).

Les armes 10, 15 et 30 sont calculées jusqu'au niveau 20, plafond d'`AwardRecord.as` ; les autres types s'arrêtent à leur plafond de récompense (10, 3 ou 1).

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

Le module garde le châssis de base et un boîtier de roquette
(`assets/sprites/roquette_base.png` au niveau 1, `roquette_base2.png` à
`roquette_base10.png` aux niveaux 2 à 10, niveau 10 réutilisé aux niveaux 11
à 20), même silhouette de pince que le niveau 1 avec un liseré vert aux
niveaux 2 à 9 et or au niveau 10, sans plaques ni évents ; il sert de
sur-module et tourne avec la roquette chargée. La roquette
chargée utilise le PNG HD du niveau (`assets/sprites/roquette_niveau1.png` à
`roquette_niveau10.png`) ; les niveaux 11 à 20 réutilisent le niveau 10, comme
les dix trames d'origine. Elle est réduite à 28 px de long (28 × 7 à 28 × 9)
pour tenir entre les pinces du boîtier de 34 px, comme `Module_rock` (20 px)
sur `ModuleT_rocket` (24 px) dans l'original. En vol, la flamme des niveaux 2
à 10 est un calque HD séparé (`assets/sprites/roquette_flamme.png`) ; le
niveau 1 n'en a pas. La roquette ne subit pas le recul du tir.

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

Le niveau 1 utilise la pince fermée fournie `grabberferme.png` ; la pince
ouverte `grabberouvert.png` sert pendant la sortie. L'art 886×1152 est
conservé, recadré sur son alpha et dessiné à 50 px de haut, réduit de moitié
au niveau 1 (25 px). La pince est fermée au repos, pendant la prise et pendant
le retour, ouverte pendant la sortie. Le niveau 1 ajoute le fil
`filgrabber.png` (1152×864). Les niveaux 2-3 gardent le drone d'origine
(animation 107) ; les niveaux 4 à 10 l'aimant fourni, immobile.

Pendant le retour, la ressource tenue est dessinée au-dessus de la pince, au
niveau de ses pointes visibles (9,1 px du centre), et non à x = 15 comme l'art
d'origine : la pince fournie, réduite de moitié, laissait sinon le cristal
~5 px devant les mâchoires. `grabber-hold.png` et `detail-grabber-hold.png`
montrent la prise.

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

## CRAFTED (type `50`)

_Module spécial : prix/PV définis par `Module.updateView()`._

## NUKE (type `55`)

_Module spécial : prix/PV définis par `Module.updateView()`._

## HEAL (type `56`)

_Module spécial : prix/PV définis par `Module.updateView()`._

## CALL (type `57`)

_Module spécial : prix/PV définis par `Module.updateView()`._

