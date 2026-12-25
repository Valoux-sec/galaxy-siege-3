# Analyse graphique — Cartes et 128 niveaux

Date : 24 décembre 2026. Sources : `scripts/progression/map_*.gd`, `scripts/generators/as3_random.gd`, `Data/levels.json`, `docs/audit/levels.json`, `docs/balance-matrix.json`/`.csv`, `docs/GAMEPLAY_SYSTEMS.md`, `docs/TECHNICAL.md`.

## Constats clés

- **Grille** : 128 colonnes × 5 lignes (y −2..+2) = **640 cellules**. `MapModel.build` (état par défaut) produit **246 nœuds** = 128 planètes centrales (`isMid`, une par colonne) + **118 leurres**, **102 décorations** et **292 cellules vides**. Répartition des nœuds par niveau : 1 nœud (38 niveaux), 2 nœuds (62), 3 nœuds (28).
- **Liens** : **245** liens = **127** liens entre planètes centrales adjacentes + **118** liens intra-niveau (rangées voisines). Le port Python de `AS3Random` (variante B) retrouve exactement les `y` des 128 niveaux de `docs/audit/levels.json` (0 écart).
- **Surface** : largeur **26 880 px** (128 × 210), pas x 210 px / y 120 px, centre (410, 240), fenêtre 9 × 5. Positions des nœuds : x 457..27 147, y −92..580 ; décorations y −101..594 ; échelle visuelle 0,50..1,00 (0,56..0,99 pour les planètes centrales). Défilement continu, bornes de vue x ∈ [−26 880, 410], y ∈ [−400, 400].
- **Répartition yBand** (planètes centrales) : −2 = 23, −1 = 26, 0 = 26, +1 = 23, +2 = 30. Fenêtre de données 9 × 5 = 1 890 × 600 px (≈ 3,9 colonnes d'un écran 820 px visible à la fois).
- **Boss** : **126 niveaux avec boss** (3 paliers atteints sur 128) ; seuls les niveaux **1 et 2** (numéros 1-based) n'ont pas de boss (`bossParts = 0`, parties latérales 2). `bossParts` 0..34, `bossSideParts` 2..10.
- **Vagues** : exactement 64 niveaux à 2 vagues et 64 à 3 vagues. **Environnements** : astéroïdes 42, turbulence 42, gravité 41, aucun 3 (niveaux 1 à 3).
- **Difficulté simulée** (après overrides) : min 0,06, médiane 1,775, moyenne 1,975, max 5,09 (niveau 6). Avant overrides : médiane 3,01, max 41,34 ; 45 niveaux > 5,5 corrigés à 0, et 3 niveaux tardifs < 0,20 (109, 122, 127) corrigés à 0. Moyennes par tranche : 1–32 = 2,456 ; 33–64 = 2,574 ; 65–96 = 2,236 ; 97–128 = 0,635.
- **Charge** (`loadScore`) : médiane 240,35, min 17,4 (niveau 1), max 1 091,15 ; 43 niveaux sous le seuil bas (168,25) et 32 au-dessus du seuil haut (348,51). Étiquettes : 45 `difficile` (dont 4 aussi `variation`), 18 `variation`, 3 `facile`.
- **Ennemis** : 58 625 ennemis prévus au total (min 14, max 2 546 au niveau 127, médiane 374,5) ; rôles cumulés : rapide 13 677, résistant 1 547, distance 3 321, soutien 3 289. Espions : 0 sur 8 niveaux, 1 sur 39, 2 sur 81.
- **Récompenses** : total des récompenses de niveau **11 883** (17..176), bonus de boss **1 590**, récompense effective **13 473** (21..196). `effectiveReward = reward + bossRewardBonus` pour les 128 niveaux ; `bossRewardGranted = bossRewardBonus + 2` (somme 1 846).
- **Terrain** : largeur 18..26 cases, hauteur 42..128, cellules solides 296..1 859 ; tailles présentes : 75 niveaux en petit + moyen + grand, 11 moyen seul, 9 petit + moyen, 9 moyen + grand, 8 petit seul, 8 grand seul, 8 petit + grand.

## Anomalies et points à vérifier

1. **Niveaux 1 et 2 sans boss mais avec bonus** : `hasBoss = false` et `bossParts = 0`, mais `bossRewardBonus = 4` est compté dans `effectiveReward` (25 et 21) et `bossRewardGranted = 6`. Les paliers restent configurés/atteints (`bossStagesReached = 3` partout). À confirmer que ce bonus est voulu.
2. **Écart documentaire sur le budget** : `docs/GAMEPLAY_SYSTEMS.md` §5 indique 13 468 cristaux (11 385 base + 496 tardif + 1 587 boss), alors que `docs/BALANCE-MATRIX.md`, `docs/TECHNICAL.md`, `balance-matrix.json` et le CSV donnent **13 473** (11 387 + 496 + 1 590). Le CSV fait foi ici.
3. **Formule de récompense** : `Data/levels.json` documente encore `10 + rand(7) + niveau/2 + niveau/10`, alors que `ProgressRules.level_reward` applique le boost volontaire ×~1,6 et le supplément tardif (écart connu et documenté).
4. **Plafond de difficulté** : aucun niveau ne dépasse 5,5 après correction (max 5,09), mais 45 gardent l'étiquette `difficile` et 32 restent au-dessus du seuil de charge haute : la difficulté simulée et la charge ne mesurent pas la même chose.
5. **Étiquettes `difficile`/`variation`** : 4 niveaux cumulent les deux (38, 41, 53, 65 dans `balance.overrides`), à représenter par catégories non exclusives dans les graphiques.
6. **Tests** : `docs/renders/progress/verify-report.json` valide `map-model` (26 contrôles) et `map-navigation-report.json` 123 contrôles, 0 échec. Le modèle est mis en cache (~30 ms mesurés par commentaire de code) et reconstruit si la langue change.

## 5 idées de graphiques

1. **Carte galaxie linéaire** : nuage de points des 246 nœuds (x, y) avec 245 liens ; planètes centrales colorées par `yBand` ou par difficulté, leurres en gris, décorations en points discrets, fenêtre 9 × 5 encadrée.
2. **Courbe de difficulté sur 128 niveaux** : aire pour `simDifficulty` après overrides, ligne pointillée pour `baselineDifficulty` (échelle log), bandes de seuils 5,5 et 0,20, marqueurs des 45 `difficile` et 3 `facile`.
3. **Charge vs récompense** : nuage `loadScore` (x) vs `rewardPerLoad` / `effectiveReward` (y), taille = `plannedEnemies`, couleur = étiquette ; met en évidence les 43 niveaux légers et 32 chargés.
4. **Répartition des rangs** : histogramme des `yBand` (−2..+2) avec barres empilées par tranche de campagne (1–32, 33–64, 65–96, 97–128) et taux de boss.
5. **Tableau de bord des niveaux** : petites courbes sparkline par tranche (ennemis prévus, vagues, bossParts, environnement dominant) + carte de chaleur 128 colonnes × étiquettes/overrides.

## Notes de méthode

- Le port Python reproduit `AS3Random` variante B (défaut) et `MapModel.build` pour l'état par défaut ; les compteurs nœuds/liens/décorations sont donc **exacts** pour cet état (les leurres et décorations ne dépendent pas de l'état ; seuls les drapeaux `completed/available/...` en dépendent).
- Les séries par niveau sont dans `cartes.json` : `levels[]` (128 entrées) et `mapLayout` (`nodes`, `links`, `decorations`, `defaultState`).
