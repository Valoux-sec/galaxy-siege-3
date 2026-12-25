# Analyse graphique — Système de modules (Galaxy Siege: Reborn)

Date : 24 décembre 2026. Sources : `Data/modules.json`, `Data/ship_modules.json`, `docs/module_stats.json`, `docs/MODULE-TABLE.md`, `docs/ROCKET-LAUNCHER-KIT.md`, `scripts/ship/module_catalog.gd`, `scripts/ship/ship_grid.gd`, `scripts/ship/ship_stats.gd`, `scripts/ship/ship_state.gd`, `scripts/progression/progress_rules.gd`, `scripts/viewer/module_lab_data.gd`, `scripts/hangar/*`, `scripts/craft/*`, `scripts/shop/*`, `docs/renders/modules/module-lab-report.json`.

Données structurées : `docs/analyse-graphique/agents/modules.json` (20 types, port, familles, spécial, synergies, 10 anomalies, 6 idées de graphiques).

## 1. Synthèse

- **20 types de modules** (17 d'origine + armes 60/61/62), **6 familles** : 4 cabines, 9 armes, 2 défenses, 1 réservoir, 1 utilitaire, 3 modules spéciaux à bouton.
- **Catalogue affiché par l'atelier** : **347 modules**, **1 298 couches**, 0 art manquant (`module-lab-report.json` : `ok: true`). 16 types ont 20 niveaux ; 55 NUKE et 57 CALL s'arrêtent à 3 ; 56 HEAL à 1 ; 50 CRAFTED est montré sur 20 niveaux (plafond réel 38).
- **Plafonds (`ModuleCatalog.MAX_LEVELS`)** : 20 par défaut, 50 → 38, 55 → 3, 56 → 1, 57 → 3.
- **Départ** : 4 types débloqués au niveau 1 — FUEL 5, RIFFLE 10, LASER 15, GRABBER 25. Vaisseau initial (`create_default`) : CABIN 0 (4,2), GRABBER 25 (4,3), FUEL 5 (4,4) ; stock : RIFFLE 10, GRABBER 25. 0 cristal, 3 ingénieurs, port 13/45.
- **Premium** : 4 types — CABIN_1/2/3 (type 1, 2, 3) et PLASMA (36). Paires `premiumUnlocks` : CABIN 1/2/3 niveau 5, PLASMA niveaux 1, 3, 5, 10. Prix IAP documentés : PLASMA 0,99 / 1,99 / 2,99 / 3,99 $ ; cabines 5 à 2,99 $. **Aucun IAP n'existe** : visibles, mais non achetables et absents du stock.
- **Prix** : règle additive pure, sans aléa : `Prix(L) = int(Prix(1) + Prix(1) × Σ max(2,k)/3)` (accumulation flottante, troncature à l'affichage). Tous les types à 20 niveaux passent de ×64,57 à ×64,67 entre le niveau 1 et le niveau 20 (ex. RIFFLE 3 → 194, SHIELD2 90 → 5 820, CABIN 45 → 2 910).
- **Récompenses (`ProgressRules.AWARDS`)** : première apparition à partir du niveau 0 pour FUEL, GRABBER, RIFFLE, LASER (bornes -2/0), 7 CALL, 9 NUKE, 11 HEAL, 20 ALIENGUN, 40 SHIELD2, 60 RAILGUN, 80 SCATTER, 100 TESLA. Les armes 60/61/62 sont tardives.
- **Modules spéciaux** :
  - 50 CRAFTED (arme artisanale) : niveau = `R+G+B−2` (1 à 38, total ≤ 40 ingénieurs) ; dégâts `R+1` (≤ 39), portée `95+25G` (≤ 1 045), balles `B` (≤ 38), PV `5+2(R+G+B)` (≤ 85), prix `4(R+G+B)` (≤ 160), recharge fixe 90 images.
  - 55 NUKE : 3 niveaux, prix 100/300/600, PV 20 (données) ; bouton consommable.
  - 56 HEAL : 1 niveau, prix 75, PV 15 ; bouton.
  - 57 CALL : 3 niveaux, prix 100/300/600, PV 10/20/30 ; bouton.
- **Synergies** : Feu concentré (2 armes de même type adjacentes : +10 % dégâts, −10 % délai, balles espacées de 9 images), Liaison réacteur (arme adjacente à FUEL : +15 % portée), Bouclier en réseau (2 boucliers adjacents : +15 % PV chacun).
- **Effets des cabines** : CABIN_1 → cadence +25 % par cabine ; CABIN_2 → réduction des dégâts 25 % par cabine (plafond 75 %) ; CABIN_3 → vitesse ×1,3 par cabine.
- **Port 9 × 5** : 45 cases de 50 px (450 × 250 px). `portSize` = nombre de cases ouvertes (1 à 45, départ 13, max 45). Le déblocage suit `unlockOrder` : case 1 au centre bas (col 4, rangée 4), puis montée centrale (2, 3), voisins, etc. Les 13 cases de départ forment une pyramide centrée en bas : rangée 4 cols 2-6, rangée 3 cols 2-6, rangée 2 cols 3-5. Paliers : 1-13 (13), 14-21 (8), 22-36 (15), 37-45 (9). L'ordre n'est pas une distance euclidienne (ex. 10 avant 14).
- **Variante A/B** : le catalogue utilise la variante **B** (calculée, `calculated: true`). 11 des 16 types chiffrés diffèrent entre A et B (dès le niveau 2 pour FUEL, RIFFLE, LASER, ROCKET, ALIENGUN, PLASMA, RAILGUN, TESLA ; niveau 3 pour SHIELD2 et SCATTER ; 14 niveaux différents pour SHIELD). CABIN 0-3 et GRABBER sont identiques.

## 2. Tableau des types

| Type | Clé | FR | Famille | Max | Premium | Prix L1 → max | PV L1 → max (données) | Multiplicateurs notables L1 → L20 |
| ---: | --- | --- | --- | ---: | :---: | --- | --- | --- |
| 0 | CABIN | CABINE | Cabines | 20 | non | 45 → 2 910 | 25 → 11 390 892 | prix ×64,7 ; PV ×455 636 |
| 1 | CABIN_1 | GATOR | Cabines | 20 | oui | 5 → 323 | 7 → 3 189 449 | prix ×64,6 ; PV ×455 636 ; cadence |
| 2 | CABIN_2 | BISON | Cabines | 20 | oui | 5 → 323 | 8 → 3 645 085 | prix ×64,6 ; PV ×455 636 ; dégâts −25 % |
| 3 | CABIN_3 | Guépard | Cabines | 20 | oui | 5 → 323 | 6 → 2 733 814 | prix ×64,6 ; PV ×455 636 ; vitesse ×1,3 |
| 5 | FUEL | RÉSERVOIR | Carburant | 20 | non | 3 → 194 | 4 → 685 | fuel ×2 660 ; PV ×171 |
| 10 | RIFFLE | FUSIL | Armes | 20 | non | 3 → 194 | 12 → 1 458 | dégâts ×21 ; cadence ×11,3 ; portée ×1,67 |
| 15 | LASER | LASER | Armes | 20 | non | 5 → 323 | 5 → 55 | dégâts ×43 ; cadence ×11,3 ; portée ×3 |
| 20 | SHIELD | BOUCLIER | Défenses | 20 | non | 5 → 323 | 25 → 24 690 | PV ×988 ; portée ×5 |
| 25 | GRABBER | GRAPPIN | Utilitaire | 20 | non | 8 → 517 | 5 → 5 (runtime 24) | capacité ×648 458 ; portée ×15,8 |
| 30 | ROCKET | LANCE-ROQUETTES | Armes | 20 | non | 7 → 452 | 5 → 607 | dégâts ×340 ; PV ×121 ; portée ×2,2 |
| 35 | ALIENGUN | CANON ALIEN | Armes | 20 | non | 14 → 905 | 10 → 612 | dégâts ×61 ; cadence ×11,3 ; balles ×4,5 |
| 36 | PLASMA | CANON PLASMA | Armes | 20 | oui | 14 → 905 | 20 → 1 224 | dégâts ×61,2 ; portée ×2,36 ; PV ×61,2 |
| 40 | SHIELD2 | PROTOBOUCLIER | Défenses | 20 | non | 90 → 5 820 | 600 → 810 702 | PV ×1 351 ; portée ×2,88 |
| 50 | CRAFTED | Arme artisanale | Armes | 38 | non | formule 12 → 160 | 11 → 85 | R/G/B ; voir §1 |
| 55 | NUKE | BOMBE ATOMIQUE | Spéciaux | 3 | non | 100 → 600 | 20 (runtime 20/22/24) | bouton, 3 niveaux |
| 56 | HEAL | MODULE DE RÉPARATION | Spéciaux | 1 | non | 75 | 15 | bouton, 1 niveau |
| 57 | CALL | APPEL DE SOUTIEN | Spéciaux | 3 | non | 100 → 600 | 10 → 30 | bouton, 3 niveaux |
| 60 | RAILGUN | RAILGUN | Armes | 20 | non | 18 → 1 164 | 14 → 4 760 | dégâts ×121,5 ; PV ×340 ; cadence ×3,2 |
| 61 | SCATTER | CANON À PLOMB | Armes | 20 | non | 16 → 1 034 | 10 → 862 | dégâts ×21,7 ; pellets ×1,33 ; cadence ×15 |
| 62 | TESLA | BOBINE TESLA | Armes | 20 | non | 20 → 1 293 | 12 → 1 035 | dégâts ×21,75 ; chaîne ×1,5 ; cadence ×13,75 |

Note : la cadence « ×11,3 » correspond au délai 90 → 8 images (plancher de recharge de 10 images en combat réel).

## 3. Anomalies et incohérences

1. **Premium visibles mais inaccessibles** (1, 2, 3, 36) : listés dans `premiumUnlocks` et `starting_unlocked()`, mais `buy_module` les refuse et aucun IAP n'existe. Écart documenté, pas un bug de données.
2. **CABINE (0) sans source de réapprovisionnement** : absente de `startingUnlocks`, `premiumUnlocks` et `AWARDS` ; une seule cabine, posée sur le vaisseau par `create_default`. La boutique ne liste que `unlocked_modules` : aucune cabine supplémentaire achetable ni proposée en récompense.
3. **`docs/MODULE-TABLE.md` incomplète pour 50/55/56/57** : ces sections n'affichent que « _Module spécial : prix/PV définis par Module.updateView()_ », alors que les valeurs existent dans `ModuleCatalog.stats_for` (55 : 100/300/600, PV 20 ; 56 : 75, PV 15 ; 57 : 100/300/600, PV 10×niveau) et dans la matrice d'équilibrage.
4. **Modules spéciaux hors JSON** : `Data/ship_modules.json` laisse `levels: {}` pour 50/55/56/57 et `docs/module_stats.json` a des stats vides pour ces types ; les stats sont codées en dur dans `ModuleCatalog.stats_for` (double source JSON + GDScript).
5. **Type 50 : plafond 38, atelier limité à 20** : `MAX_LEVELS[50] = 38`, `CraftRoom` accepte jusqu'à 38 (40 ingénieurs), mais `ModuleLabData` n'affiche que 20 niveaux (limite documentée) et `MODULE-TABLE` n'énumère pas les 38 niveaux.
6. **Plancher de PV runtime ≠ données publiées** : `ModuleCatalog._with_hp_progression` impose `max(HP(L), HP(L-1) + max(1, round(0,1×HP(1))))`. **87 niveaux de 12 types** diffèrent de `Data/ship_modules.json` / `MODULE-TABLE` : GRABBER niv. 20 5 → 24 (19 niveaux concernés), LASER 15 niveaux (niv. 5 : 5 → 9), SHIELD2 niv. 2 600 → 660, SHIELD niv. 2 25 → 28, PLASMA max 1 224 → 1 230, ROCKET max 607 → 608, etc. La matrice d'équilibrage applique ce plancher ; les tableaux de modules ne le signalent pas.
7. **Plancher de PV appliqué aussi à NUKE** : `Data/modules.json` annonce PV 20 fixe aux 3 niveaux ; le runtime passe par `_with_hp_progression` → PV effectifs **20 / 22 / 24** pour NUKE aux niveaux 1/2/3. HEAL et CALL ne sont pas touchés.
8. **Variante A/B non confirmée sur appareil** : 11 types chiffrés sur 16 diffèrent entre A et B dès le niveau 2/3 ; B est retenue mais marquée `calculated: true` avec avertissement (valeurs calculées, pas observées ni validées sur appareil).
9. **Paires premium dans `unlocked_modules`** : les 7 paires premium gonflent l'état « débloqué » sans module possédé ; les prix IAP ne sont que documentaires.
10. **CABIN_3 : rôle moteur peu documenté** : `ShipStats` applique vitesse ×1,3 par CABIN_3 ; `GAMEPLAY_SYSTEMS.md` ne mentionne que « Module premium, non acheté en cristaux » (le détail figure dans `COMPARAISON`, § rôles : cadence +25 %, dégâts −25 %, vitesse ×1,3).

## 4. Cinq idées de graphiques

1. **Carte du port 9 × 5** : heatmap des numéros `unlockOrder` 1 à 45, 4 paliers de couleur (1-13 départ, 14-21, 22-36, 37-45), avec la position des 5 modules de départ (CABIN 4,2 ; GRABBER 4,3 ; FUEL 4,4 ; RIFFLE et GRABBER au stock) et l'échelle 50 px/case.
2. **Prix L1 vs L20 par module** : barres appariées en échelle log (3 → 5 820 cristaux), couleur = famille, hachures = premium ; met en évidence le prix d'entrée des 4 modules de départ et le coût du PROTOBOUCLIER (90 → 5 820).
3. **Multiplicateurs de croissance L1 → L20** : barres horizontales ou small multiples par statistique (prix ×64,6 pour tous ; dégâts ×21 à ×340 ; portée ×1,17 à ×15,8 ; PV ×11 à ×1 351 ; délai ÷11 à ÷32), avec le plancher de PV runtime superposé (GRABBER 5 → 24).
4. **Nuage de points prix L20 vs dégâts L20** (log-log, taille = PV, couleur = famille) pour les 8 armes chiffrées + CRAFTED max : montre ROCKET en outlier dégâts (2 040), RAILGUN (972), PLASMA premium (612) et la zone « bas coût / bas dégâts » de RIFFLE/LASER.
5. **Frise des déblocages** : timeline 0 → 127 avec les `awardMinLevel` (0 FUEL/GRABBER/RIFFLE/LASER, 7 CALL, 9 NUKE, 11 HEAL, 20 ALIENGUN, 40 SHIELD2, 60 RAILGUN, 80 SCATTER, 100 TESLA), et en marge les 4 premium, la fabrication 50 et la cabine 0 sans source. Variante : barres empilées de couverture atelier (347 modules / 1 298 couches par famille).
