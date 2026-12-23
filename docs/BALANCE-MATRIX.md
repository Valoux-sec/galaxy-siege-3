# Matrice d'équilibrage — Galaxy Siege: Reborn

Générée le 2026-12-23 par `python tools/balance_matrix.py`. Empreinte des sources : `ac3ccb13f1c70dee`. Sources réelles lues : `docs/audit/levels.json` (128 niveaux audités), `docs/balance-simulations.json` (simulation analytique 128 niveaux × 4 stratégies), `Data/levels.json` (économie, formules et corrections ciblées `balance.overrides`), `Data/modules.json`, `Data/ship_modules.json` (variante B, statistiques du jeu), `scripts/audit/balance_simulation.gd` (moteur de simulation), `scripts/progression/progress_rules.gd`, `scripts/ship/ship_stats.gd` (formules de combat et synergies reproduites), `scripts/game/level_manager.gd`, `scripts/game/enemy_level_config.gd` (assignation déterministe des rôles et échelles), `scripts/game/enemy_system.gd` et `scripts/game/boss_controller.gd` (application runtime des échelles) et `scripts/game/enemy_alien.gd` (télégraphes, statistiques et effets des rôles).

## 1. Méthode et limites

- **Coordonnées** : chaque niveau X est chargé à sa rangée réelle sur la carte (`MapModel.level_center_y`, `Data/levels.json > yBand`), jamais à y = 0 par défaut ; `y` est publié dans le JSON et le CSV. Graine = `X × 17 + y × 1825 + 266226`.
- **Score de charge** : `ennemis prévus × 0,35 + vagues × 1,5 + espions × 2 + présence petite/moyenne/grande × 1/2/5 + pièces du boss × 1,5 + pièces latérales × 0,8 + faisceaux × 0,6 + rayons × 0,8 + bonus boss 6 + rôle rapide × 0,15 + rôle résistant × 0,70 + rôle à distance × 0,25 + rôle soutien × 0,35`. Les aliens à rôle remplacent un alien de leur taille : les 0,35 par ennemi prévu s'appliquent déjà à eux, le poids de rôle est un supplément.
- **Portée** : indice de contenu, pas une simulation de combat complète. Les profils sont des constructions théoriques évaluées avec les formules exactes de `ShipStats` sur les statistiques réellement chargées (`Data/ship_modules.json`, variante B, plancher de PV du catalogue compris) et la cadence réelle (recharge minimale 10 images, balles d'une salve espacées de 10 images) ; la viabilité réelle en jeu reste à confirmer manuellement.
- **Simulation multi-stratégies (phase 4)** : `scripts/audit/balance_simulation.gd` rejoue chaque niveau avec les vagues, PV, dégâts, rôles, boss et environnements réels de `LevelManager` / `EnemyLevelConfig` / `LevelEnvironment`, et quatre archétypes évalués avec le catalogue réel (`ShipStats.evaluate`). Hypothèses de modélisation explicites : 25 crédits d'amorçage (le budget réel de départ est 0), plafond de module `1 + niveau/3` (les déblocages réels passent par les récompenses), budget cumulé des récompenses, arrondi `ceil()` par ennemi (PV et dégâts avant rôle) et par partie du boss comme au runtime ; espions et cœur non mis à l'échelle. Un plafond de 130 unités par vague (`ENEMY_CAP`) ramène les échelles de menace (`threat`, `baseThreat`) au prorata `130 / effectif` quand la vague le dépasse ; les PV ne sont pas plafonnés. Modèle analytique déterministe (pas image par image) : il sert à repérer les écarts relatifs, pas à garantir une victoire en main.
- **Repères** : charge médiane **240.35**, minimum **17.40**, maximum **1091.15** ; 128 niveaux, 0 erreur(s) d'audit, 0 récompense(s) hors plage attendue.
- **Économie** : `Data/levels.json` documente la formule d'origine `10 + rand(7) + niveau/2 + niveau/10`, mais le code applique `16 + rng.g() % 8 + level + level / 10 + max(0, (level - 63) / 4)` (boost volontaire ×~1,6 et supplément tardif). La matrice vérifie la plage réelle `16 + niveau + niveau/10` à `23 + niveau + niveau/10`, plus `max(0, (niveau - 63) // 4)`, et somme les récompenses effectives auditées (récompense de base + bonus de boss garanti `bossRewardBonus`), à partir de `startCrystals = 0`. Les 0 à 2 cristaux des paliers franchis s'ajoutent en jeu et ne sont pas comptés dans ces budgets minimaux ; le ratio récompense/charge utilise la récompense effective garantie.

## 2. Niveaux repérés

- **Sous la charge d'alerte basse (168.25)** : 43 niveaux — 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 24, 25, 26, 27, 28, 29, 30, 31, 32, 34, 35, 36, 37, 38, 43, 64, 68, 74, 90, 96, 105.
- **Au-dessus de la charge d'alerte haute (348.51)** : 32 niveaux — 56, 62, 69, 77, 83, 85, 88, 89, 93, 98, 100, 101, 103, 104, 106, 107, 109, 110, 111, 112, 113, 115, 116, 117, 120, 121, 122, 123, 124, 125, 126, 127.
- **Boss complet (`bossParts > 0`)** : 126 niveaux ; sans boss : 1, 2. Pièces latérales présentes sur 128 niveaux.
- **Récompenses hors plage attendue** : aucune.

### 12 niveaux les plus légers

| Niveau | Vagues | Ennemis prévus | Espions | Pièces boss | Charge | Récompense |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1 | 3 | 26 | 0 | 0 | 17.40 | 21 |
| 2 | 3 | 46 | 0 | 0 | 25.60 | 17 |
| 3 | 2 | 48 | 0 | 2 | 38.40 | 19 |
| 4 | 3 | 44 | 0 | 2 | 38.40 | 20 |
| 10 | 2 | 14 | 1 | 9 | 45.10 | 32 |
| 5 | 3 | 46 | 1 | 4 | 46.90 | 25 |
| 7 | 3 | 44 | 0 | 5 | 49.75 | 23 |
| 15 | 3 | 21 | 1 | 11 | 51.85 | 38 |
| 6 | 2 | 96 | 1 | 4 | 61.35 | 26 |
| 8 | 2 | 79 | 0 | 5 | 65.50 | 26 |
| 25 | 2 | 33 | 2 | 16 | 67.25 | 49 |
| 16 | 3 | 83 | 1 | 11 | 78.25 | 39 |

### 12 niveaux les plus chargés

| Niveau | Vagues | Ennemis prévus | Espions | Pièces boss | Charge | Récompense |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 127 | 2 | 2546 | 2 | 33 | 1091.15 | 176 |
| 113 | 3 | 2266 | 2 | 33 | 980.30 | 157 |
| 109 | 3 | 2186 | 2 | 32 | 950.75 | 151 |
| 77 | 3 | 1546 | 2 | 29 | 686.30 | 108 |
| 69 | 3 | 1386 | 2 | 30 | 625.70 | 97 |
| 85 | 3 | 1184 | 1 | 31 | 560.95 | 118 |
| 106 | 2 | 1103 | 1 | 33 | 538.35 | 141 |
| 121 | 3 | 1004 | 2 | 33 | 510.70 | 166 |
| 56 | 2 | 1126 | 2 | 25 | 508.40 | 83 |
| 124 | 3 | 992 | 2 | 32 | 505.80 | 166 |
| 110 | 2 | 961 | 2 | 33 | 485.30 | 147 |
| 101 | 3 | 937 | 2 | 33 | 471.85 | 135 |

### Récompenses par rapport à la charge

- Plus faibles ratios récompense/charge : niveau 69 (97 cristaux, ratio 0.18), niveau 77 (108 cristaux, ratio 0.18), niveau 109 (151 cristaux, ratio 0.18), niveau 113 (157 cristaux, ratio 0.18), niveau 127 (176 cristaux, ratio 0.18), niveau 56 (83 cristaux, ratio 0.18), niveau 85 (118 cristaux, ratio 0.23), niveau 62 (85 cristaux, ratio 0.24), niveau 39 (59 cristaux, ratio 0.25), niveau 49 (70 cristaux, ratio 0.25).
- Plus forts ratios : niveau 1 (21 cristaux, ratio 1.44), niveau 105 (147 cristaux, ratio 1.06), niveau 96 (135 cristaux, ratio 1.03), niveau 90 (125 cristaux, ratio 1.00), niveau 74 (105 cristaux, ratio 0.94), niveau 10 (32 cristaux, ratio 0.86), niveau 15 (38 cristaux, ratio 0.85), niveau 25 (49 cristaux, ratio 0.83), niveau 2 (17 cristaux, ratio 0.82), niveau 128 (172 cristaux, ratio 0.80).
- Lecture : un faible ratio signale un niveau plus exigeant que sa récompense ; il ne faut pas y concentrer les pics de difficulté sans contrepartie.

## 3. Budget cumulé réel (cristaux audités)

| Jusqu'au niveau | Récompenses cumulées (base + boss) | Récompenses de niveau cumulées (hors boss, supplément inclus) | Charge du niveau | Récompense du niveau | Bonus boss |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 1 | 25 | 21 | 17.40 | 21 | 4 |
| 16 | 524 | 439 | 78.25 | 39 | 6 |
| 32 | 1360 | 1155 | 105.35 | 54 | 8 |
| 48 | 2514 | 2160 | 213.60 | 69 | 10 |
| 64 | 3986 | 3449 | 163.00 | 91 | 12 |
| 80 | 5801 | 5049 | 284.35 | 109 | 13 |
| 96 | 7988 | 6989 | 146.20 | 135 | 16 |
| 112 | 10543 | 9263 | 420.55 | 153 | 18 |
| 128 | 13473 | 11883 | 239.80 | 172 | 20 |

## 3 bis. Économie : coûts, récompenses et déblocages

- **Budget de campagne effectif** : 13473 cristaux (base 11387, supplément tardif 496, bonus de boss 1590 ; total des récompenses de niveau 11883).
- **Améliorations cosmétiques du vaisseau** : paliers payants 2 à 10 `[80, 140, 200, 270, 360, 470, 600, 750, 930]` → total **3800 cristaux**, soit **28.2 %** du budget effectif (contre 5 250 cristaux = 40,5 % avant cette passe ; les paliers 80 et 140 sont inchangés).
- **Blocage corrigé — tirages de récompense** : l'ancien `round((g % n / n)^2 * n)` n'atteignait jamais l'index maximal et sautait plusieurs index hauts ; HEAL (56), dernier candidat trié, n'était jamais proposé, CALL (57) et NUKE (55) non plus en fin de liste. Le nouveau tirage conserve un seul `rng.g()`, étale la courbe quadratique sur n² valeurs et donne une probabilité non nulle à chaque candidat, tout en favorisant les petites fortunes.
- **Blocage corrigé — NUKE niveau 3** : `AWARDS` plafonnait le NUKE (55) au niveau 2 alors que `ModuleCatalog.MAX_LEVELS` et le prix catalogue (100/300/600) prévoient le niveau 3 : il passe à maxLevel 3 et devient récompensable puis achetable à 600 cristaux.
- **Modules premium exclus** : PLASMA (36) et cabines 1 à 3 restent hors des propositions et des achats en cristaux (IAP absent) ; aucun coût en cristaux ne les rend accessibles.

## 4. Profils de vaisseaux simulés (formules ShipStats)

| Profil | Construction | DPS de base | DPS avec synergies | DPS / 100 cristaux | Coque | Bouclier | Résistance | Carburant | Coût | Niveau minimal (budget et déblocage) |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Défensif équilibré | 1 SHIELD2 niv. 1 et 2 SHIELD niv. 4 en réseau (Bouclier en réseau), 2 RIFFLE niv. 3 adjacents (Feu concentré), 1 FUEL niv. 3 | 4.90 | 5.45 | 3.81 | 835 | 796 | 835 | 23.1 s | 143 | 40 |
| Offensif verre-canon | 3 RIFFLE niv. 6 adjacents (Feu concentré), 1 SCATTER niv. 6, 1 FUEL niv. 1 | 34.05 | 35.82 | 22.25 | 131 | 0 | 131 | 12.8 s | 161 | 80 |
| Feu concentré + réseau | 3 RIFFLE niv. 6 en ligne (Feu concentré), 2 SHIELD niv. 6 adjacents (Bouclier en réseau), 1 FUEL niv. 6 adjacent au dernier RIFFLE | 14.59 | 16.36 | 11.86 | 459 | 376 | 459 | 141.0 s | 138 | 6 |

Synergies actives et lecture :

- **Défensif équilibré** : synergies focused_fire, reactor_link, shield_net ; réduction des dégâts 0 %, vitesse 100 %, autonomie 23.1 s, résistance par 100 cristaux 583.92.
- **Offensif verre-canon** : synergies focused_fire, reactor_link ; réduction des dégâts 0 %, vitesse 100 %, autonomie 12.8 s, résistance par 100 cristaux 81.37.
- **Feu concentré + réseau** : synergies focused_fire, reactor_link, shield_net ; réduction des dégâts 0 %, vitesse 100 %, autonomie 141.0 s, résistance par 100 cristaux 332.61.

- **Niveau minimal** : maximum entre le niveau où le budget cumulé couvre le coût et le `minLimit` de `progress_rules.gd` du module le plus tardif (SHIELD2 40, ALIENGUN 20, RAILGUN 60, SCATTER 80, TESLA 100).

Ces chiffres mesurent le rendement théorique, pas la victoire : les trois profils sont comparés à budget voisin (138 à 161 cristaux) et aucun ne domine les deux autres ; le profil offensif concentre les dégâts mais son autonomie et son bouclier limitent les longs niveaux ; le défensif absorbe davantage mais frappe moins fort ; la synergie Feu concentré (+10 % dégâts, recharge −10 % appliquée après le plancher de 10 images et espacement de salve à 9 images) récompense le placement adjacent sans rendre les autres armes inutiles ; son gain réel dépend de la cadence de l'arme. Une validation en partie réelle reste nécessaire.

## 5. Modules, armes et rôles

| Type | Nom | Catégorie | Statut | DPS niv. 1 | DPS niv. 10 | DPS/prix niv. 10 | PV niv. 1 | PV niv. 10 | Portée niv. 10 | Prix niv. 1 | Prix niv. 10 |
| ---: | --- | --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 10 | RIFFLE | arme | accessible | 1.20 | 18.00 | 0.37 | 12 | 48 | 165 | 3 | 49 |
| 15 | LASER | arme | accessible | 0.67 | 13.26 | 0.16 | 5 | 14 | 390 | 5 | 81 |
| 30 | ROCKET | arme | accessible | 1.44 | 22.32 | 0.20 | 5 | 77 | 210 | 7 | 114 |
| 35 | ALIENGUN | arme | accessible | 2.40 | 64.92 | 0.28 | 10 | 39 | 180 | 14 | 228 |
| 36 | PLASMA | arme | premium (IAP absent) | 15.00 | 117.86 | 0.52 | 20 | 437 | 310 | 14 | 228 |
| 50 | CRAFTED | arme | fabriqué (R/G/B) | — | — | — | — | — | — | — | — |
| 60 | RAILGUN | arme | accessible | 3.00 | 41.80 | 0.14 | 14 | 431 | 260 | 18 | 294 |
| 61 | SCATTER | arme | accessible | 4.50 | 70.71 | 0.27 | 10 | 110 | 140 | 16 | 261 |
| 62 | TESLA | arme | accessible | 2.18 | 47.37 | 0.15 | 12 | 67 | 230 | 20 | 326 |
| 20 | SHIELD | bouclier | accessible | — | — | — | 25 | 574 | 120 | 5 | 81 |
| 40 | SHIELD2 | bouclier | accessible | — | — | — | 600 | 25796 | 140 | 90 | 1470 |
| 5 | FUEL | carburant | accessible | — | — | — | 4 | 31 | — | 3 | 49 |
| 0 | CABIN | coque | accessible | — | — | — | 25 | 11976 | — | 45 | 735 |
| 1 | CABIN_1 | coque | premium (IAP absent) | — | — | — | 7 | 3353 | — | 5 | 81 |
| 2 | CABIN_2 | coque | premium (IAP absent) | — | — | — | 8 | 3832 | — | 5 | 81 |
| 3 | CABIN_3 | coque | premium (IAP absent) | — | — | — | 6 | 2874 | — | 5 | 81 |
| 25 | GRABBER | utilitaire | accessible | — | — | — | 5 | 14 | 720 | 8 | 130 |
| 55 | NUKE | spécial | spécial (bouton unique) | — | — | — | 20 | — | — | 100 | — |
| 56 | HEAL | spécial | spécial (bouton unique) | — | — | — | 15 | — | — | 75 | — |
| 57 | CALL | spécial | spécial (bouton unique) | — | — | — | 10 | — | — | 100 | — |

- Meilleur rendement DPS/prix accessible au niveau 10 : **RIFFLE** (0.37).
- Rendement accessible le plus faible : **RAILGUN** (0.14).
- **LASER chargé** : avec la cadence réelle (charge 36 images, tick de 6 images, recharge minimale 10 images), le niveau 10 (faisceau 42 images) donne **13.26 DPS soutenu** et le niveau 20 (faisceau prolongé à 102 images) **151.62 DPS** ; ses PV très bas et sa portée (630 px au niveau 20) restent ses contre-avantages.
- **Bouclier** : meilleur rendement PV/prix au niveau 10 pour **SHIELD2** (17.55 PV par cristal).
- Les modules premium (PLASMA 36, CABIN_1/2/3) restent visibles mais ne sont pas obtenables sans achat IAP ; ils sont exclus des classements de rendement jouable.
- Les modules spéciaux 55/56/57 ont un prix et des PV réels par niveau (NUKE 100/300/600 PV 20, HEAL 75 PV 15, CALL 100/300/600 PV 10×niveau) ; sans niveau 10 ni DPS soutenu, leurs colonnes hors niveau 1 valent `—`.
- CRAFTED (type 50) est fabriqué : prix 4(R+G+B), PV 5+2(R+G+B), dégâts R+1, portée 95+25G, balles B, recharge fixe 90 images, plafond 38 ingénieurs ; exemple testé R5 G1 B4 : prix 40, PV 23, dégâts 6, portée 120, 4 balles. Ses colonnes fixes valent `—`.
- Les armes spécialisées (ROCKET mono-cible lourde, RAILGUN perforant, SCATTER en éventail, TESLA en chaîne) ne se comparent pas au seul DPS mono-cible ; la colonne `multiDpsL10` reste disponible dans le JSON.

### Identité réelle des armes (combat actuel)

| Type | Nom | Identité en jeu | Contre-avantage |
| ---: | --- | --- | --- |
| 10 | RIFFLE | Salves de 2 à 8 balles guidées, recharge 90→8 images (plancher 10), portée 135→225 px, cible la plus proche ; coût très faible, PV corrects. | Balles d'une salve espacées de 10 images : le DPS réel plafonne à 126 au niveau 20 (contre 1260 avec l'ancien calcul naïf) ; portée courte. |
| 15 | LASER | Balle guidée rapide (vitesse ×2, étirée) aux niveaux 1-5, puis faisceau chargé perforant aux niveaux 6-20 (36 images de charge + 18→102 images de faisceau, moitié des dégâts par tick de 6 images), portée 210→630 px, cible les tireurs en premier. | PV très bas (5→55), DPS/prix faible aux bas niveaux, exige une cible maintenue pendant la charge ; la recharge de 8 images est plafonnée à 10. |
| 30 | ROCKET | Roquette guidée lente (2,5→8) à très gros dégâts par tir (6→2040), recharge 250→195 images, 4 redirections, cible le plus gros ennemi, portée 150→330 px. | Mono-cible sans dégâts de zone, lent contre les rapides, surpuissance perdue sur les petits ennemis ; c'est l'arme anti-boss lourde. |
| 35 | ALIENGUN | Canon alien à balles rouges guidées, 2 à 9 projectiles par salve, dégâts par balle 2→122, portée 180→210 px, PV moyens ; récompense à partir du niveau 20 (auparavant absent de tous les déblocages). | Prix élevé (14→905), salves étalées de 10 images par balle, portée moyenne, pas de ciblage particulier. |
| 36 | PLASMA | Premium (achat IAP absent du remake) : 2 à 4 orbes par salve, dégâts très élevés par balle (10→612), portée 220→520 px, recharge 70→30 images. | Inaccessible sans IAP ; hors comparaison d'équilibrage jouable. |
| 50 | CRAFTED | Statistiques R/G/B : dégâts R+1, projectiles B, portée 95+25G, PV 5+2(R+G+B), prix 4(R+G+B), recharge fixe 90 images, plafond 40 ingénieurs (niveau 38). | Ingénieurs limités (3 au départ, +1 par caisse d'ingénieur), salves étalées si B est élevé, PV bas. |
| 60 | RAILGUN | Trait perforant rapide (vitesse 18, largeur 4) qui touche une fois chaque cible alignée jusqu'à sa portée (260→350 px), dégâts 8→972, recharge 160→50 images, récompense à partir du niveau 60. | Efficacité conditionnée à l'alignement ; DPS/prix faible avant les hauts niveaux, récompense tardive. |
| 61 | SCATTER | Éventail de 3-4 plombs non guidés (dispersion 0,18 rad) à courte portée (110→230 px), 3-4× dégâts par tir (3→65), recharge 120→8 images, récompense niveau 80. | Exige le contact ou une grande cible pour placer tous les plombs, aucune poursuite ; le DPS affiché suppose tous les plombs au but. |
| 62 | TESLA | Éclair instantané en chaîne (2 cibles, 3 dès le niveau 13, saut de 140 px), sans temps de vol, recharge 110→8 images, portée 170→290 px, dégâts 4→87, récompense niveau 100. | DPS mono-cible faible (522 au niveau 20 pour 1293 cristaux), la chaîne exige des cibles groupées ; récompense la plus tardive. |

### Synergies effectives en jeu

- **Feu concentré** (deux armes du même type adjacentes) : +10 % dégâts (arrondis à l'entier comme sur le module runtime) et −10 % de recharge appliquée après le plancher de 10 images ; l'espacement des balles d'une salve passe de 10 à 9 images. Le gain réel va d'environ 0 % (dégâts trop faibles pour changer après arrondi) à +22 % pour les armes lentes mono-tir.
- **Liaison réacteur** (arme adjacente à un réservoir) : +15 % de portée réelle sur l'arme ; le réservoir ne reçoit aucun bonus.
- **Bouclier en réseau** (deux boucliers adjacents, types 20/40 mélangeables) : +15 % PV sur les deux, retiré immédiatement si un partenaire meurt (`ShipController.recalc_stats`).
- Les trois synergies sont appliquées aux modules vivants en jeu avec les mêmes multiplicateurs que `ShipStats` ; les configurations de départ et de démonstration n'en déclenchent aucune.

## 6. Ennemis et boss

- Présence dans les 128 niveaux : petits 100 niveaux, moyens 104 niveaux, grands 100 niveaux, espions 201 apparitions initiales.
- Boss complet : 126 niveaux ; pièces latérales : 128 niveaux ; 110 avec faisceaux, 26 avec rayons.
- Boss les plus chargés (volume de pièces + faisceaux + rayons) : 127, 113, 109, 77, 69, 85, 106, 121, 56, 124.
- Niveaux sans pièce de boss centrale : 1, 2 ; ils conservent des pièces latérales et doivent être rejoués pour confirmer qu'ils restent lisibles comme niveaux d'introduction.

### Rôles d'ennemis (extension déterministe)

Chaque vague remplace une partie de ses petits, moyens et grands aliens par un rôle de même taille, sans tirage RNG supplémentaire ; le niveau 0 reste sans rôle. Toutes les attaques de rôle sont précédées d'un télégraphe visuel.

| Rôle | Profil | Premier niveau | Télégraphe | Ennemis prévus | Niveaux concernés | Poids de charge |
| --- | --- | ---: | --- | ---: | ---: | ---: |
| Rapide | `alien_fast` | 2 | 32 images (ruée) | 13677 | 99 / 128 | 0.15 |
| Résistant | `alien_tank` | 5 | 42 images (coup lourd) | 1547 | 100 / 128 | 0.70 |
| À distance | `alien_ranged` | 3 | 42 images (visée) | 3321 | 104 / 128 | 0.25 |
| Soutien | `alien_support` | 6 | 48 images (soin) | 3289 | 102 / 128 | 0.35 |

- Charge cumulée des rôles sur les 128 niveaux : **5115.85** ; 127 niveaux avec au moins un rôle, 75 avec les quatre rôles.
- Niveaux sans aucun rôle : 1.
- Le rôle rapide (ruée télégraphiée de 32 images) punit l'immobilité et devient exposé (+25 % de dégâts subis) après une ruée manquée ; le résistant (42 images, blindage 20 %) résiste aux tirs faibles et entre en fureur sous 50 % de ses PV ; le rôle à distance (visée télégraphiée de 42 images) tire à 150–280 px et préfère la cible la plus éloignée encore à portée ; le soutien (pulsation télégraphiée de 48 images) soigne 20 % des PV maximaux dans 170 px et surcharge les alliés soignés (+15 % de vitesse et de cadence pendant 90 images).

### Paliers du boss, télégraphes, vulnérabilité et récompense (phase 3)

- Trois paliers de combat par les PV du cœur : **assaut** (> 66 %), **pression** (≤ 66 %), **dernier souffle** (≤ 33 %). Chaque palier lance une vague d'attaques de zone télégraphiées (1, 2 puis 3 zones), d'une durée lisible de 54, 50 puis 46 images, avant un impact de zone.
- Après chaque impact, le boss ouvre une fenêtre de vulnérabilité (120, 96 puis 72 images) : faisceaux, parties, rayons et bras sont suspendus et le cœur subit +50 %, +75 % puis +100 % de dégâts.
- Récompense adaptée : bonus de base `4 + niveau / 8 + 1 si ≥ 4 faisceaux + 1 si rayons` (commun à tous les niveaux), auquel s'ajoute +1 cristal par palier de combat franchi (0 à 2), crédité à la victoire.

| Palier | Seuil PV | Zones | Rayon | Télégraphe | Vulnérabilité | Bonus cœur | Recharge après vulnérabilité | Dégâts (× dégâts de base) |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1 assaut | ≤ 100 % | 1 | 64 px | 54 images | 120 images | +50 % | 120 images | ×0.50 |
| 2 pression | ≤ 66 % | 2 | 68 px | 50 images | 96 images | +75 % | 100 images | ×0.60 |
| 3 dernier_souffle | ≤ 33 % | 3 | 72 px | 46 images | 72 images | +100 % | 80 images | ×0.75 |

- Audit comportemental des 128 niveaux : rôles assignés 128/128, paliers franchis 128/128, télégraphes → impacts 128/128, vulnérabilité avec armes figées 128/128, récompenses de boss créditées 128/128. Bonus de base cumulé : **1590 cristaux** (maximum 21 par niveau, hors paliers franchis) ; récompenses effectives garanties cumulées : **13473 cristaux** sur les 128 niveaux, auxquelles s'ajoutent 0 à 2 cristaux par niveau selon les paliers réellement franchis.

### Niveaux à charge de rôles la plus élevée

| Niveau | Rapide | Résistant | À distance | Soutien | Charge rôles | Charge totale |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 127 | 849 | 0 | 0 | 0 | 127.35 | 1091.15 |
| 113 | 756 | 0 | 0 | 0 | 113.40 | 980.30 |
| 109 | 729 | 0 | 0 | 0 | 109.35 | 950.75 |
| 122 | 0 | 0 | 154 | 153 | 92.05 | 377.40 |
| 126 | 122 | 13 | 98 | 98 | 86.20 | 445.35 |
| 104 | 48 | 0 | 122 | 122 | 80.40 | 373.60 |
| 121 | 253 | 19 | 48 | 47 | 79.70 | 510.70 |
| 100 | 105 | 0 | 106 | 106 | 79.35 | 411.20 |
| 124 | 258 | 24 | 37 | 37 | 77.70 | 505.80 |
| 77 | 516 | 0 | 0 | 0 | 77.40 | 686.30 |

## 7. Recommandations d'équilibrage (à valider en jeu)

1. Les niveaux signalés « légers » peuvent accueillir un objectif secondaire ou une vague renforcée plutôt qu'une hausse globale des PV.
2. Les niveaux signalés « chargés » doivent garder des télégraphes lisibles et une récompense au moins dans la moyenne.
3. Les récompenses par charge les plus faibles sont à surveiller en priorité ; les corrections de la phase 4 passent uniquement par `Data/levels.json` (`balance.overrides`), sans modifier les formules ni les récompenses.
4. Valider en jeu le LASER chargé prolongé (niveaux 11-20), l'ALIENGUN rendu disponible à partir du niveau 20 et les boss sans pièce centrale.
5. Conserver la diversité des constructions : le placement adjacent, les boucliers en réseau et le carburant ont chacun un coût et un bénéfice distincts ; aucune arme n'est universellement supérieure (ROCKET domine le mono-cible lourd mais cible le plus gros et perd en surpuissance sur les petits, RAILGUN dépend de l'alignement, SCATTER de la distance, TESLA du groupement).
6. Télégraphes des quatre rôles vérifiés sur captures 20:9 et 21:9 le 19 décembre 2026 ; confirmer en main aux premiers niveaux concernés (rapide au niveau 2, distance au niveau 3, résistant au niveau 5, soutien au niveau 6) ; le soutien prolonge les combats et le résistant réduit l'efficacité des armes à petits dégâts.
7. Phase 3 : vérifier en main la lisibilité des zones télégraphiées des trois paliers du boss et le tempo attaque → vulnérabilité ; le bonus de récompense de boss (base + paliers franchis) est déjà couvert par l'audit des 128 niveaux et les simulations headless.
8. Économie : le supplément tardif (+496 cristaux) et la baisse des paliers cosmétiques (3 800 au lieu de 5 250) libèrent du budget pour les modules ; vérifier en main que les niveaux 64 à 128 ne deviennent pas trop généreux et que HEAL, CALL et NUKE restent des récompenses rares (tirables, non garanties).
9. Phase 4 : les 45 niveaux trop difficiles (D > 5.5), les 3 niveaux tardifs trop faciles (D < 0.20 après le niveau 60) et les 18 répétitions des archétypes triples reçoivent des échelles ciblées ; vérifier en main les niveaux 6 à 70 corrigés (plancher ×0,3, surtout 36, 23, 22) et les niveaux 109, 122, 127 renforcés.

## 8. Simulation multi-stratégies des 128 niveaux

- **Source** : `docs/balance-simulations.json` produit par `godot --headless --path . -- --balance-sim` ; 128 niveaux × 4 stratégies.
- **Stratégies** : `defensive` (Défensive) ; `offensive` (Offensive) ; `balanced` (Équilibrée) ; `long_range` (Tir à distance).
- **Hypothèses** : crédits d'amorçage **25** (budget réel de départ 0), plafond de module `1 + niveau/3` (déblocage réel par récompenses), coût cumulé des récompenses ; arrondi `ceil()` par ennemi et par partie du boss modélisé comme au runtime (espions et cœur non mis à l'échelle).
- **Indice de difficulté** : `D = P50(pression) × sqrt(P50(temps de destruction) / 120 s)`, où la pression est le rapport dégâts subis estimés / résistance du vaisseau. `D` est calculé avant (`baseline`) puis après application des échelles.
- **Avant corrections** : D min **0.06**, médiane **3.01**, max **41.34**.
- **Après corrections ciblées** : D min **0.06**, médiane **1.77**, max **5.09**.
- **Trop difficiles (D > 5.5)** : avant 45 niveaux (6, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31, 32, 33, 34, 35, 36, 38, 39, 40, 41, 42, 43, 44, 45, 46, 47, 48, 50, 52, 53, 55, 70) ; après 0 (aucun).
- **Trop faciles en fin de campagne (niveau ≥ 61, D < 0.2)** : avant 3 niveaux (109, 122, 127) ; après 0 (aucun).

### 12 pics de difficulté simulés (après corrections)

| Niveau | Environnement | PV ennemis + boss | Pression | Temps (s) | Marge | D avant → après |
| ---: | --- | ---: | ---: | ---: | ---: | --- |
| 6 | gravity | 377 | 6.06 | 84.8 | 0.17 | 8.07 → 5.09 |
| 68 | turbulence | 40906 | 4.12 | 182.0 | 0.26 | 5.07 → 5.07 |
| 63 | gravity | 31575 | 4.37 | 155.6 | 0.24 | 4.97 → 4.97 |
| 74 | turbulence | 44088 | 4.04 | 180.2 | 0.27 | 4.95 → 4.95 |
| 61 | asteroids | 30037 | 4.28 | 158.7 | 0.26 | 4.93 → 4.93 |
| 9 | gravity | 589 | 4.93 | 95.4 | 0.20 | 14.65 → 4.39 |
| 66 | gravity | 35574 | 3.64 | 170.3 | 0.31 | 4.33 → 4.33 |
| 19 | asteroids | 5262 | 2.60 | 326.9 | 0.42 | 4.29 → 4.29 |
| 65 | turbulence | 37711 | 3.44 | 185.1 | 0.32 | 3.90 → 4.27 |
| 16 | asteroids | 2280 | 3.37 | 179.9 | 0.32 | 6.59 → 4.12 |
| 51 | gravity | 26098 | 3.08 | 211.6 | 0.34 | 4.10 → 4.10 |
| 8 | turbulence | 565 | 4.55 | 92.3 | 0.22 | 7.08 → 3.99 |

### Stratégies (médianes sur 128 niveaux, après corrections)

| Stratégie | Palier moyen | DPS | Résistance | Pression | Temps (s) | Marge |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Défensive (`defensive`) | 15.0 | 160.0 | 9382 | 0.94 | 170.7 | 1.07 |
| Offensive (`offensive`) | 14.9 | 399.1 | 1176 | 2.46 | 65.3 | 0.41 |
| Équilibrée (`balanced`) | 13.9 | 195.4 | 4582 | 1.31 | 152.1 | 0.77 |
| Tir à distance (`long_range`) | 13.6 | 184.3 | 1772 | 2.71 | 119.2 | 0.37 |

## 9. Répétitivité et corrections ciblées

- **Groupes d'archétypes répétés 3 fois** : 8 groupes (même clé de vagues, présence, environnement et boss tous les 30 niveaux) ; les occurrences 2 et 3 reçoivent une légère variation (`enemyHpScale × 0,94`, `enemyDamageScale × 1,08`, `bossHpScale × 0,94`).
- **Répétitions triples non variées** : aucune.
- **Paires d'archétypes partagées (résiduelles, non comptées comme répétitions triples)** : 14 paires — 11/107, 12/54, 18/66, 31/115, 32/62, 39/117, 45/57, 48/84, 52/94, 58/88, 61/91, 77/113, 98/128, 111/123.
- **Variations appliquées** : 18 niveaux (38, 41, 53, 65, 67, 70, 71, 75, 80, 93, 97, 101, 106, 108, 112, 120, 124, 126).
- **Corrections `Data/levels.json > balance.overrides`** : 62 niveaux ; échelles appliquées au spawn (`EnemyAlien.setup_alien` avant `_apply_role`, `EnemySystem`) et aux parties du boss (`BossController.setup`), bornées à [0,25 ; 4,0].

### Groupes répétitifs

| Archétype (patternKey) | Niveaux | Variations |
| --- | --- | --- |
| `SMB|4|base_interior_d||turbulence` | 17, 53, 65, 101 | 53, 65, 101 |
| `SMB|3|base_interior_c|4|asteroids` | 22, 70, 106 | 70, 106 |
| `SMB|3|base_interior_taker|3|turbulence` | 26, 38, 80 | 38, 80 |
| `SMB|4|base_interior_c|2|asteroids` | 28, 112, 124 | 112, 124 |
| `SMB|3|base_interior_d|4|turbulence` | 29, 41, 71 | 41, 71 |
| `SMB|3|base_interior_e|4|gravity` | 30, 108, 120, 126 | 108, 120, 126 |
| `SMB|4|base_interior_b|2|asteroids` | 43, 67, 97 | 67, 97 |
| `SMB|4|base_interior_a|2|gravity` | 63, 75, 93 | 75, 93 |

### Table des corrections (avant → après)

| Niveau | PV ennemis | Dégâts ennemis | PV boss | Tags | D avant | D après | Pression avant → après | Temps avant → après (s) |
| ---: | ---: | ---: | ---: | --- | ---: | ---: | --- | --- |
| 6 | 0.566 | 0.566 | 0.566 | difficile | 8.075 | 5.091 | 7.94 → 6.06 | 124.2 → 84.8 |
| 8 | 0.635 | 0.635 | 0.635 | difficile | 7.084 | 3.992 | 6.73 → 4.55 | 133.0 → 92.3 |
| 9 | 0.337 | 0.337 | 0.337 | difficile | 14.655 | 4.395 | 10.72 → 4.93 | 224.4 → 95.4 |
| 10 | 0.455 | 0.455 | 0.455 | difficile | 10.374 | 1.926 | 8.32 → 2.25 | 186.8 → 88.0 |
| 11 | 0.300 | 0.300 | 0.300 | difficile | 26.329 | 2.965 | 18.39 → 3.60 | 245.8 → 81.3 |
| 12 | 0.363 | 0.363 | 0.363 | difficile | 13.471 | 2.045 | 9.07 → 2.21 | 264.4 → 102.4 |
| 13 | 0.303 | 0.303 | 0.303 | difficile | 16.593 | 1.696 | 10.83 → 1.90 | 281.6 → 95.3 |
| 14 | 0.385 | 0.385 | 0.385 | difficile | 12.597 | 3.631 | 7.77 → 3.47 | 315.5 → 131.0 |
| 15 | 0.300 | 0.300 | 0.300 | difficile | 26.352 | 1.746 | 14.61 → 1.73 | 390.6 → 122.1 |
| 16 | 0.676 | 0.676 | 0.676 | difficile | 6.590 | 4.121 | 4.51 → 3.37 | 256.3 → 179.9 |
| 17 | 0.300 | 0.300 | 0.300 | difficile | 21.722 | 1.873 | 11.47 → 1.76 | 430.0 → 135.3 |
| 18 | 0.300 | 0.300 | 0.300 | difficile | 28.278 | 2.369 | 14.93 → 2.23 | 430.4 → 135.8 |
| 20 | 0.300 | 0.300 | 0.300 | difficile | 18.957 | 1.844 | 10.38 → 1.79 | 399.9 → 127.4 |
| 21 | 0.300 | 0.300 | 0.300 | difficile | 22.501 | 2.083 | 12.30 → 2.05 | 401.5 → 124.3 |
| 22 | 0.300 | 0.300 | 0.300 | difficile | 30.018 | 2.328 | 18.27 → 2.56 | 323.9 → 99.5 |
| 23 | 0.300 | 0.300 | 0.300 | difficile | 36.025 | 2.476 | 23.90 → 2.94 | 272.7 → 84.9 |
| 24 | 0.527 | 0.527 | 0.527 | difficile | 8.774 | 3.003 | 6.21 → 2.87 | 239.4 → 131.0 |
| 25 | 0.300 | 0.300 | 0.300 | difficile | 22.356 | 1.462 | 14.02 → 1.66 | 305.3 → 93.5 |
| 26 | 0.599 | 0.599 | 0.599 | difficile | 7.571 | 3.192 | 5.84 → 3.14 | 201.8 → 123.7 |
| 27 | 0.428 | 0.428 | 0.428 | difficile | 11.133 | 1.981 | 8.03 → 2.13 | 230.8 → 103.8 |
| 28 | 0.551 | 0.551 | 0.551 | difficile | 8.336 | 2.602 | 5.91 → 2.46 | 239.0 → 134.2 |
| 29 | 0.300 | 0.300 | 0.300 | difficile | 17.709 | 1.125 | 12.26 → 1.41 | 250.5 → 76.7 |
| 30 | 0.536 | 0.536 | 0.536 | difficile | 8.599 | 2.727 | 6.50 → 2.78 | 210.2 → 115.7 |
| 31 | 0.300 | 0.300 | 0.300 | difficile | 18.250 | 1.577 | 12.13 → 1.86 | 271.8 → 86.5 |
| 32 | 0.300 | 0.300 | 0.300 | difficile | 20.759 | 1.454 | 13.55 → 1.70 | 281.4 → 87.3 |
| 33 | 0.300 | 0.300 | 0.300 | difficile | 22.021 | 1.563 | 14.01 → 1.76 | 296.5 → 95.1 |
| 34 | 0.300 | 0.300 | 0.300 | difficile | 19.344 | 1.270 | 11.67 → 1.39 | 329.9 → 100.4 |
| 35 | 0.300 | 0.300 | 0.300 | difficile | 26.447 | 2.096 | 17.12 → 2.41 | 286.5 → 90.7 |
| 36 | 0.300 | 0.300 | 0.300 | difficile | 41.339 | 2.842 | 24.57 → 3.05 | 339.6 → 104.3 |
| 38 | 0.282 | 0.324 | 0.282 | difficile, variation | 28.989 | 1.798 | 16.69 → 1.90 | 361.9 → 107.2 |
| 39 | 0.458 | 0.458 | 0.458 | difficile | 10.307 | 2.206 | 7.08 → 2.21 | 254.4 → 119.2 |
| 40 | 0.305 | 0.305 | 0.305 | difficile | 16.444 | 1.360 | 11.80 → 1.72 | 233.1 → 75.1 |
| 41 | 0.485 | 0.557 | 0.485 | difficile, variation | 8.993 | 2.117 | 6.06 → 2.04 | 264.5 → 129.6 |
| 42 | 0.300 | 0.300 | 0.300 | difficile | 20.538 | 1.444 | 13.35 → 1.67 | 284.1 → 89.7 |
| 43 | 0.392 | 0.392 | 0.392 | difficile | 12.326 | 1.487 | 8.46 → 1.61 | 254.9 → 102.0 |
| 44 | 0.362 | 0.362 | 0.362 | difficile | 13.507 | 1.673 | 9.54 → 1.92 | 240.8 → 90.6 |
| 45 | 0.557 | 0.557 | 0.557 | difficile | 8.225 | 2.489 | 5.66 → 2.28 | 253.2 → 143.2 |
| 46 | 0.747 | 0.747 | 0.747 | difficile | 5.870 | 3.173 | 4.44 → 2.78 | 209.3 → 156.7 |
| 47 | 0.493 | 0.493 | 0.493 | difficile | 9.473 | 1.734 | 7.60 → 1.97 | 186.3 → 92.8 |
| 48 | 0.613 | 0.613 | 0.613 | difficile | 7.365 | 2.544 | 5.37 → 2.35 | 225.8 → 140.6 |
| 50 | 0.383 | 0.383 | 0.383 | difficile | 12.674 | 1.568 | 9.50 → 1.88 | 213.5 → 83.8 |
| 52 | 0.719 | 0.719 | 0.719 | difficile | 6.140 | 2.981 | 4.59 → 2.62 | 215.1 → 155.7 |
| 53 | 0.594 | 0.682 | 0.594 | difficile, variation | 7.119 | 2.685 | 5.85 → 2.83 | 177.7 → 107.9 |
| 55 | 0.619 | 0.619 | 0.619 | difficile | 7.291 | 2.615 | 5.57 → 2.52 | 205.8 → 129.3 |
| 65 | 0.940 | 1.080 | 0.940 | variation | 3.905 | 4.272 | 3.06 → 3.44 | 195.8 → 185.1 |
| 67 | 0.940 | 1.080 | 0.940 | variation | 3.010 | 3.310 | 2.42 → 2.74 | 185.6 → 175.6 |
| 70 | 0.715 | 0.821 | 0.715 | difficile, variation | 5.753 | 3.163 | 4.84 → 3.14 | 169.6 → 122.0 |
| 71 | 0.940 | 1.080 | 0.940 | variation | 2.749 | 3.127 | 2.16 → 2.53 | 194.3 → 183.7 |
| 75 | 0.940 | 1.080 | 0.940 | variation | 2.721 | 2.891 | 2.25 → 2.46 | 176.1 → 166.4 |
| 80 | 0.940 | 1.080 | 0.940 | variation | 3.500 | 3.547 | 3.10 → 3.24 | 152.5 → 144.1 |
| 93 | 0.940 | 1.080 | 0.940 | variation | 1.817 | 1.876 | 1.70 → 1.81 | 136.9 → 129.5 |
| 97 | 0.940 | 1.080 | 0.940 | variation | 1.415 | 1.469 | 1.29 → 1.38 | 143.4 → 135.4 |
| 101 | 0.940 | 1.080 | 0.940 | variation | 0.847 | 0.894 | 0.75 → 0.81 | 153.5 → 145.1 |
| 106 | 0.940 | 1.080 | 0.940 | variation | 0.340 | 0.364 | 0.32 → 0.35 | 135.0 → 127.7 |
| 108 | 0.940 | 1.080 | 0.940 | variation | 0.848 | 0.877 | 0.81 → 0.86 | 132.9 → 125.5 |
| 109 | 1.150 | 1.910 | 1.150 | facile | 0.191 | 0.449 | 0.20 → 0.45 | 104.3 → 120.2 |
| 112 | 0.940 | 1.080 | 0.940 | variation | 0.500 | 0.518 | 0.51 → 0.55 | 113.4 → 107.2 |
| 120 | 0.940 | 1.080 | 0.940 | variation | 0.400 | 0.418 | 0.42 → 0.46 | 107.2 → 101.4 |
| 122 | 1.150 | 3.068 | 1.150 | facile | 0.119 | 0.447 | 0.12 → 0.43 | 109.6 → 126.7 |
| 124 | 0.940 | 1.080 | 0.940 | variation | 0.477 | 0.487 | 0.49 → 0.51 | 114.9 → 108.7 |
| 126 | 0.940 | 1.080 | 0.940 | variation | 0.380 | 0.398 | 0.38 → 0.41 | 122.3 → 115.8 |
| 127 | 1.150 | 3.047 | 1.150 | facile | 0.120 | 0.418 | 0.12 → 0.40 | 114.7 → 132.2 |

### Limites de la simulation

- Modèle analytique déterministe : pas de collisions, de projectiles ni de positionnement réels ; les dégâts subis sont une estimation agrégée par vague, rôle, boss et environnement.
- Hypothèses de progression : 25 crédits d'amorçage, plafond de module `1 + niveau/3` et déblocages abstraits ; le budget réel de départ est 0 et les déblocages réels passent par les récompenses (`ProgressRules`). Les échelles d'overrides sont appliquées comme au runtime (`ceil()` par ennemi et par partie du boss ; espions et cœur non mis à l'échelle).
- Plafond de population : `ENEMY_CAP = 130` unités par vague ; au-delà, les scores de menace `threat` et `baseThreat` sont multipliés par `130 / effectif` (les PV restent ceux de la vague complète) et `enemyCap` est exporté dans `docs/balance-simulations.json`.
- Les corrections sont des échelles de PV et de dégâts, pas des changements de composition ; la validation finale reste un test en main des niveaux corrigés et des stratégies défensive, offensive, équilibrée et longue portée.
