# Matrice d'équilibrage — Galaxy Siege: Reborn

Générée le 2026-12-23 par `python tools/balance_matrix.py`. Empreinte des sources : `2b2153a91b53515b`. Sources réelles lues : `docs/audit/levels.json` (128 niveaux audités), `docs/balance-simulations.json` (simulation analytique 128 niveaux × 4 stratégies), `Data/levels.json` (économie, formules et corrections ciblées `balance.overrides`), `Data/modules.json`, `Data/ship_modules.json` (variante B, statistiques du jeu), `scripts/audit/balance_simulation.gd` (moteur de simulation), `scripts/progression/progress_rules.gd`, `scripts/ship/ship_stats.gd` (formules de combat et synergies reproduites), `scripts/game/level_manager.gd`, `scripts/game/enemy_level_config.gd` (assignation déterministe des rôles et échelles), `scripts/game/enemy_system.gd` et `scripts/game/boss_controller.gd` (application runtime des échelles) et `scripts/game/enemy_alien.gd` (télégraphes, statistiques et effets des rôles).

## 1. Méthode et limites

- **Score de charge** : `ennemis prévus × 0,35 + vagues × 1,5 + espions × 2 + présence petite/moyenne/grande × 1/2/5 + pièces du boss × 1,5 + pièces latérales × 0,8 + faisceaux × 0,6 + rayons × 0,8 + bonus boss 6 + rôle rapide × 0,15 + rôle résistant × 0,70 + rôle à distance × 0,25 + rôle soutien × 0,35`. Les aliens à rôle remplacent un alien de leur taille : les 0,35 par ennemi prévu s'appliquent déjà à eux, le poids de rôle est un supplément.
- **Portée** : indice de contenu, pas une simulation de combat complète. Les profils sont des constructions théoriques évaluées avec les formules exactes de `ShipStats` sur les statistiques réellement chargées (`Data/ship_modules.json`, variante B, plancher de PV du catalogue compris) et la cadence réelle (recharge minimale 10 images, balles d'une salve espacées de 10 images) ; la viabilité réelle en jeu reste à confirmer manuellement.
- **Simulation multi-stratégies (phase 4)** : `scripts/audit/balance_simulation.gd` rejoue chaque niveau avec les vagues, PV, dégâts, rôles, boss et environnements réels de `LevelManager` / `EnemyLevelConfig` / `LevelEnvironment`, et quatre archétypes évalués avec le catalogue réel (`ShipStats.evaluate`). Hypothèses de modélisation explicites : 25 crédits d'amorçage (le budget réel de départ est 0), plafond de module `1 + niveau/3` (les déblocages réels passent par les récompenses), budget cumulé des récompenses, arrondi `ceil()` par ennemi (PV et dégâts avant rôle) et par partie du boss comme au runtime ; espions et cœur non mis à l'échelle. Un plafond de 130 unités par vague (`ENEMY_CAP`) ramène les échelles de menace (`threat`, `baseThreat`) au prorata `130 / effectif` quand la vague le dépasse ; les PV ne sont pas plafonnés. Modèle analytique déterministe (pas image par image) : il sert à repérer les écarts relatifs, pas à garantir une victoire en main.
- **Repères** : charge médiane **251.80**, minimum **17.40**, maximum **1020.35** ; 128 niveaux, 0 erreur(s) d'audit, 0 récompense(s) hors plage attendue.
- **Économie** : `Data/levels.json` documente la formule d'origine `10 + rand(7) + niveau/2 + niveau/10`, mais le code applique `16 + rng.g() % 8 + level + level / 10 + max(0, (level - 63) / 4)` (boost volontaire ×~1,6 et supplément tardif). La matrice vérifie la plage réelle `16 + niveau + niveau/10` à `23 + niveau + niveau/10`, plus `max(0, (niveau - 63) // 4)`, et somme les récompenses effectives auditées (récompense de base + bonus de boss garanti `bossRewardBonus`), à partir de `startCrystals = 0`. Les 0 à 2 cristaux des paliers franchis s'ajoutent en jeu et ne sont pas comptés dans ces budgets minimaux ; le ratio récompense/charge utilise la récompense effective garantie.

## 2. Niveaux repérés

- **Sous la charge d'alerte basse (176.26)** : 45 niveaux — 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 29, 30, 31, 32, 34, 35, 38, 42, 46, 51, 52, 62, 63, 68, 73, 96, 108, 122.
- **Au-dessus de la charge d'alerte haute (365.11)** : 33 niveaux — 54, 69, 72, 75, 77, 82, 84, 87, 88, 90, 98, 101, 103, 104, 106, 107, 109, 110, 112, 113, 114, 115, 116, 118, 119, 120, 121, 123, 124, 125, 126, 127, 128.
- **Boss complet (`bossParts > 0`)** : 126 niveaux ; sans boss : 1, 2. Pièces latérales présentes sur 128 niveaux.
- **Récompenses hors plage attendue** : aucune.

### 12 niveaux les plus légers

| Niveau | Vagues | Ennemis prévus | Espions | Pièces boss | Charge | Récompense |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1 | 3 | 26 | 0 | 0 | 17.40 | 21 |
| 2 | 2 | 46 | 0 | 0 | 24.10 | 24 |
| 3 | 2 | 33 | 1 | 2 | 34.50 | 19 |
| 4 | 3 | 44 | 0 | 2 | 38.40 | 22 |
| 5 | 3 | 46 | 1 | 4 | 46.90 | 25 |
| 10 | 3 | 14 | 1 | 9 | 48.60 | 31 |
| 6 | 3 | 69 | 1 | 4 | 52.80 | 28 |
| 7 | 2 | 62 | 1 | 6 | 57.10 | 22 |
| 8 | 2 | 61 | 1 | 6 | 59.75 | 25 |
| 17 | 2 | 37 | 1 | 15 | 66.30 | 34 |
| 9 | 3 | 66 | 1 | 9 | 67.80 | 28 |
| 15 | 3 | 48 | 1 | 11 | 70.80 | 36 |

### 12 niveaux les plus chargés

| Niveau | Vagues | Ennemis prévus | Espions | Pièces boss | Charge | Récompense |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 118 | 3 | 2366 | 2 | 32 | 1020.35 | 164 |
| 114 | 2 | 2286 | 2 | 33 | 988.30 | 159 |
| 87 | 3 | 1746 | 2 | 31 | 769.20 | 122 |
| 113 | 3 | 1606 | 2 | 32 | 729.65 | 156 |
| 77 | 3 | 1546 | 2 | 29 | 686.30 | 108 |
| 126 | 2 | 1281 | 2 | 32 | 628.50 | 174 |
| 69 | 2 | 1386 | 2 | 29 | 622.30 | 98 |
| 90 | 2 | 1230 | 2 | 31 | 586.10 | 124 |
| 104 | 2 | 1201 | 2 | 32 | 568.10 | 144 |
| 121 | 3 | 1004 | 2 | 33 | 510.70 | 166 |
| 115 | 2 | 986 | 1 | 33 | 508.25 | 154 |
| 127 | 3 | 1010 | 2 | 32 | 507.15 | 169 |

### Récompenses par rapport à la charge

- Plus faibles ratios récompense/charge : niveau 77 (108 cristaux, ratio 0.18), niveau 87 (122 cristaux, ratio 0.18), niveau 118 (164 cristaux, ratio 0.18), niveau 69 (98 cristaux, ratio 0.18), niveau 114 (159 cristaux, ratio 0.18), niveau 33 (57 cristaux, ratio 0.21), niveau 54 (78 cristaux, ratio 0.22), niveau 45 (69 cristaux, ratio 0.23), niveau 90 (124 cristaux, ratio 0.24), niveau 113 (156 cristaux, ratio 0.24).
- Plus forts ratios : niveau 1 (21 cristaux, ratio 1.44), niveau 2 (24 cristaux, ratio 1.16), niveau 122 (169 cristaux, ratio 1.13), niveau 96 (134 cristaux, ratio 1.02), niveau 108 (149 cristaux, ratio 0.99), niveau 73 (103 cristaux, ratio 0.94), niveau 51 (77 cristaux, ratio 0.86), niveau 117 (161 cristaux, ratio 0.81), niveau 10 (31 cristaux, ratio 0.76), niveau 63 (87 cristaux, ratio 0.72).
- Lecture : un faible ratio signale un niveau plus exigeant que sa récompense ; il ne faut pas y concentrer les pics de difficulté sans contrepartie.

## 3. Budget cumulé réel (cristaux audités)

| Jusqu'au niveau | Récompenses cumulées (base + boss) | Récompenses de niveau cumulées (hors boss, supplément inclus) | Charge du niveau | Récompense du niveau | Bonus boss |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 1 | 25 | 21 | 17.40 | 21 | 4 |
| 16 | 529 | 446 | 78.25 | 39 | 6 |
| 32 | 1360 | 1158 | 175.20 | 54 | 7 |
| 48 | 2511 | 2158 | 185.65 | 67 | 10 |
| 64 | 3974 | 3437 | 339.80 | 90 | 13 |
| 80 | 5778 | 5027 | 251.60 | 107 | 14 |
| 96 | 7972 | 6973 | 146.30 | 134 | 16 |
| 112 | 10526 | 9249 | 420.55 | 153 | 18 |
| 128 | 13468 | 11881 | 394.15 | 178 | 19 |

## 3 bis. Économie : coûts, récompenses et déblocages

- **Budget de campagne effectif** : 13468 cristaux (base 11385, supplément tardif 496, bonus de boss 1587 ; total des récompenses de niveau 11881).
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

- Présence dans les 128 niveaux : petits 106 niveaux, moyens 106 niveaux, grands 99 niveaux, espions 202 apparitions initiales.
- Boss complet : 126 niveaux ; pièces latérales : 128 niveaux ; 109 avec faisceaux, 24 avec rayons.
- Boss les plus chargés (volume de pièces + faisceaux + rayons) : 118, 114, 87, 113, 77, 126, 69, 90, 104, 121.
- Niveaux sans pièce de boss centrale : 1, 2 ; ils conservent des pièces latérales et doivent être rejoués pour confirmer qu'ils restent lisibles comme niveaux d'introduction.

### Rôles d'ennemis (extension déterministe)

Chaque vague remplace une partie de ses petits, moyens et grands aliens par un rôle de même taille, sans tirage RNG supplémentaire ; le niveau 0 reste sans rôle. Toutes les attaques de rôle sont précédées d'un télégraphe visuel.

| Rôle | Profil | Premier niveau | Télégraphe | Ennemis prévus | Niveaux concernés | Poids de charge |
| --- | --- | ---: | --- | ---: | ---: | ---: |
| Rapide | `alien_fast` | 2 | 32 images (ruée) | 15231 | 105 / 128 | 0.15 |
| Résistant | `alien_tank` | 5 | 42 images (coup lourd) | 1446 | 99 / 128 | 0.70 |
| À distance | `alien_ranged` | 3 | 42 images (visée) | 3332 | 104 / 128 | 0.25 |
| Soutien | `alien_support` | 6 | 48 images (soin) | 3305 | 102 / 128 | 0.35 |

- Charge cumulée des rôles sur les 128 niveaux : **5286.60** ; 127 niveaux avec au moins un rôle, 75 avec les quatre rôles.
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

- Audit comportemental des 128 niveaux : rôles assignés 128/128, paliers franchis 128/128, télégraphes → impacts 128/128, vulnérabilité avec armes figées 128/128, récompenses de boss créditées 128/128. Bonus de base cumulé : **1587 cristaux** (maximum 21 par niveau, hors paliers franchis) ; récompenses effectives garanties cumulées : **13468 cristaux** sur les 128 niveaux, auxquelles s'ajoutent 0 à 2 cristaux par niveau selon les paliers réellement franchis.

### Niveaux à charge de rôles la plus élevée

| Niveau | Rapide | Résistant | À distance | Soutien | Charge rôles | Charge totale |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 118 | 789 | 0 | 0 | 0 | 118.35 | 1020.35 |
| 114 | 762 | 0 | 0 | 0 | 114.30 | 988.30 |
| 126 | 289 | 0 | 104 | 104 | 105.75 | 628.50 |
| 128 | 0 | 0 | 161 | 161 | 96.60 | 394.15 |
| 113 | 521 | 15 | 0 | 0 | 88.65 | 729.65 |
| 87 | 582 | 0 | 0 | 0 | 87.30 | 769.20 |
| 115 | 225 | 11 | 70 | 70 | 83.45 | 508.25 |
| 90 | 346 | 0 | 48 | 48 | 80.70 | 586.10 |
| 124 | 130 | 17 | 82 | 82 | 80.60 | 430.05 |
| 121 | 253 | 19 | 48 | 47 | 79.70 | 510.70 |

## 7. Recommandations d'équilibrage (à valider en jeu)

1. Les niveaux signalés « légers » peuvent accueillir un objectif secondaire ou une vague renforcée plutôt qu'une hausse globale des PV.
2. Les niveaux signalés « chargés » doivent garder des télégraphes lisibles et une récompense au moins dans la moyenne.
3. Les récompenses par charge les plus faibles sont à surveiller en priorité ; les corrections de la phase 4 passent uniquement par `Data/levels.json` (`balance.overrides`), sans modifier les formules ni les récompenses.
4. Valider en jeu le LASER chargé prolongé (niveaux 11-20), l'ALIENGUN rendu disponible à partir du niveau 20 et les boss sans pièce centrale.
5. Conserver la diversité des constructions : le placement adjacent, les boucliers en réseau et le carburant ont chacun un coût et un bénéfice distincts ; aucune arme n'est universellement supérieure (ROCKET domine le mono-cible lourd mais cible le plus gros et perd en surpuissance sur les petits, RAILGUN dépend de l'alignement, SCATTER de la distance, TESLA du groupement).
6. Télégraphes des quatre rôles vérifiés sur captures 20:9 et 21:9 le 19 décembre 2026 ; confirmer en main aux premiers niveaux concernés (rapide au niveau 2, distance au niveau 3, résistant au niveau 5, soutien au niveau 6) ; le soutien prolonge les combats et le résistant réduit l'efficacité des armes à petits dégâts.
7. Phase 3 : vérifier en main la lisibilité des zones télégraphiées des trois paliers du boss et le tempo attaque → vulnérabilité ; le bonus de récompense de boss (base + paliers franchis) est déjà couvert par l'audit des 128 niveaux et les simulations headless.
8. Économie : le supplément tardif (+496 cristaux) et la baisse des paliers cosmétiques (3 800 au lieu de 5 250) libèrent du budget pour les modules ; vérifier en main que les niveaux 64 à 128 ne deviennent pas trop généreux et que HEAL, CALL et NUKE restent des récompenses rares (tirables, non garanties).
9. Phase 4 : les 47 niveaux trop difficiles (D > 5.5), les 47 niveaux tardifs trop faciles (D < 0.20 après le niveau 60) et les 12 répétitions des archétypes triples reçoivent des échelles ciblées ; vérifier en main les niveaux 8 à 73 corrigés (plancher ×0,3, surtout 22, 17, 38) et les niveaux 114, 118, 128 renforcés.

## 8. Simulation multi-stratégies des 128 niveaux

- **Source** : `docs/balance-simulations.json` produit par `godot --headless --path . -- --balance-sim` ; 128 niveaux × 4 stratégies.
- **Stratégies** : `defensive` (Défensive) ; `offensive` (Offensive) ; `balanced` (Équilibrée) ; `long_range` (Tir à distance).
- **Hypothèses** : crédits d'amorçage **25** (budget réel de départ 0), plafond de module `1 + niveau/3` (déblocage réel par récompenses), coût cumulé des récompenses ; arrondi `ceil()` par ennemi et par partie du boss modélisé comme au runtime (espions et cœur non mis à l'échelle).
- **Indice de difficulté** : `D = P50(pression) × sqrt(P50(temps de destruction) / 120 s)`, où la pression est le rapport dégâts subis estimés / résistance du vaisseau. `D` est calculé avant (`baseline`) puis après application des échelles.
- **Avant corrections** : D min **0.06**, médiane **2.93**, max **35.21**.
- **Après corrections ciblées** : D min **0.06**, médiane **1.84**, max **5.33**.
- **Trop difficiles (D > 5.5)** : avant 47 niveaux (8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31, 32, 33, 34, 35, 36, 37, 38, 39, 40, 42, 43, 44, 47, 48, 50, 51, 52, 53, 57, 62, 63, 70, 73) ; après 0 (aucun).
- **Trop faciles en fin de campagne (niveau ≥ 61, D < 0.2)** : avant 3 niveaux (114, 118, 128) ; après 0 (aucun).

### 12 pics de difficulté simulés (après corrections)

| Niveau | Environnement | PV ennemis + boss | Pression | Temps (s) | Marge | D avant → après |
| ---: | --- | ---: | ---: | ---: | ---: | --- |
| 74 | turbulence | 43430 | 4.39 | 176.5 | 0.26 | 5.33 → 5.33 |
| 45 | gravity | 23054 | 3.66 | 246.1 | 0.29 | 5.24 → 5.24 |
| 54 | gravity | 26225 | 4.38 | 169.8 | 0.23 | 5.21 → 5.21 |
| 68 | turbulence | 40906 | 4.12 | 182.0 | 0.26 | 5.07 → 5.07 |
| 66 | gravity | 40498 | 3.52 | 194.4 | 0.32 | 4.48 → 4.48 |
| 55 | asteroids | 29222 | 3.48 | 190.7 | 0.29 | 4.39 → 4.39 |
| 41 | turbulence | 18619 | 3.02 | 243.3 | 0.34 | 4.30 → 4.30 |
| 16 | asteroids | 2280 | 3.37 | 179.9 | 0.32 | 6.59 → 4.12 |
| 56 | turbulence | 27638 | 3.33 | 161.8 | 0.32 | 3.86 → 3.86 |
| 49 | asteroids | 22855 | 2.85 | 204.5 | 0.36 | 3.72 → 3.72 |
| 71 | turbulence | 39088 | 3.09 | 172.9 | 0.34 | 3.49 → 3.71 |
| 59 | turbulence | 29396 | 3.04 | 171.4 | 0.36 | 3.64 → 3.64 |

### Stratégies (médianes sur 128 niveaux, après corrections)

| Stratégie | Palier moyen | DPS | Résistance | Pression | Temps (s) | Marge |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Défensive (`defensive`) | 14.9 | 160.0 | 9357 | 0.92 | 176.6 | 1.09 |
| Offensive (`offensive`) | 15.0 | 399.1 | 1176 | 2.40 | 64.2 | 0.42 |
| Équilibrée (`balanced`) | 13.8 | 195.4 | 4271 | 1.26 | 149.5 | 0.79 |
| Tir à distance (`long_range`) | 13.6 | 184.3 | 1772 | 2.76 | 115.8 | 0.36 |

## 9. Répétitivité et corrections ciblées

- **Groupes d'archétypes répétés 3 fois** : 6 groupes (même clé de vagues, présence, environnement et boss tous les 30 niveaux) ; les occurrences 2 et 3 reçoivent une légère variation (`enemyHpScale × 0,94`, `enemyDamageScale × 1,08`, `bossHpScale × 0,94`).
- **Répétitions triples non variées** : aucune.
- **Paires d'archétypes partagées (résiduelles, non comptées comme répétitions triples)** : 19 paires — 13/43, 16/46, 18/48, 21/81, 26/116, 30/60, 34/124, 36/66, 39/99, 44/74, 52/112, 54/84, 58/88, 72/102, 76/106, 80/110, 85/115, 93/123, 95/125.
- **Variations appliquées** : 12 niveaux (53, 61, 62, 71, 83, 89, 92, 97, 101, 119, 121, 127).
- **Corrections `Data/levels.json > balance.overrides`** : 60 niveaux ; échelles appliquées au spawn (`EnemyAlien.setup_alien` avant `_apply_role`, `EnemySystem`) et aux parties du boss (`BossController.setup`), bornées à [0,25 ; 4,0].

### Groupes répétitifs

| Archétype (patternKey) | Niveaux | Variations |
| --- | --- | --- |
| `SMB|4|lair_i_p4||turbulence` | 11, 71, 101 | 71, 101 |
| `SMB|3|lair_i_p4|3|turbulence` | 23, 53, 83 | 53, 83 |
| `SMB|3|lair_i_p4|4|turbulence` | 29, 89, 119 | 89, 119 |
| `SMB|4|lair_i_p2||asteroids` | 31, 61, 121 | 61, 121 |
| `SMB|4|lair_i_t|2|turbulence` | 32, 62, 92 | 62, 92 |
| `SMB|4|lair_i_p2|2|asteroids` | 67, 97, 127 | 97, 127 |

### Table des corrections (avant → après)

| Niveau | PV ennemis | Dégâts ennemis | PV boss | Tags | D avant | D après | Pression avant → après | Temps avant → après (s) |
| ---: | ---: | ---: | ---: | --- | ---: | ---: | --- | --- |
| 8 | 0.401 | 0.401 | 0.401 | difficile | 12.002 | 2.379 | 10.32 → 3.02 | 162.3 → 74.3 |
| 9 | 0.496 | 0.496 | 0.496 | difficile | 9.399 | 2.501 | 6.69 → 2.43 | 237.1 → 127.5 |
| 10 | 0.602 | 0.602 | 0.602 | difficile | 7.528 | 2.669 | 6.03 → 2.72 | 186.8 → 115.4 |
| 11 | 0.300 | 0.300 | 0.300 | difficile | 19.782 | 2.132 | 13.24 → 2.50 | 268.1 → 87.4 |
| 12 | 0.300 | 0.300 | 0.300 | difficile | 20.789 | 2.238 | 13.38 → 2.52 | 289.7 → 94.5 |
| 13 | 0.300 | 0.300 | 0.300 | difficile | 24.377 | 2.720 | 15.92 → 3.11 | 281.3 → 92.0 |
| 14 | 0.385 | 0.385 | 0.385 | difficile | 12.597 | 3.631 | 7.77 → 3.47 | 315.5 → 131.0 |
| 15 | 0.394 | 0.394 | 0.394 | difficile | 12.256 | 1.858 | 7.51 → 1.76 | 319.8 → 132.9 |
| 16 | 0.676 | 0.676 | 0.676 | difficile | 6.590 | 4.121 | 4.51 → 3.37 | 256.3 → 179.9 |
| 17 | 0.300 | 0.300 | 0.300 | difficile | 35.198 | 2.407 | 19.41 → 2.37 | 394.7 → 123.5 |
| 18 | 0.300 | 0.300 | 0.300 | difficile | 28.278 | 2.369 | 14.93 → 2.23 | 430.4 → 135.8 |
| 19 | 0.490 | 0.490 | 0.490 | difficile | 9.533 | 2.426 | 5.79 → 2.08 | 325.3 → 162.4 |
| 20 | 0.300 | 0.300 | 0.300 | difficile | 18.957 | 1.844 | 10.38 → 1.79 | 399.9 → 127.4 |
| 21 | 0.300 | 0.300 | 0.300 | difficile | 27.767 | 2.457 | 13.80 → 2.21 | 485.5 → 149.0 |
| 22 | 0.300 | 0.300 | 0.300 | difficile | 35.211 | 2.928 | 21.96 → 3.29 | 308.5 → 95.2 |
| 23 | 0.300 | 0.300 | 0.300 | difficile | 28.614 | 2.330 | 18.46 → 2.71 | 288.4 → 88.9 |
| 24 | 0.340 | 0.340 | 0.340 | difficile | 14.490 | 2.414 | 9.96 → 2.67 | 254.0 → 98.5 |
| 25 | 0.324 | 0.324 | 0.324 | difficile | 15.364 | 1.402 | 9.80 → 1.55 | 295.0 → 97.8 |
| 26 | 0.527 | 0.527 | 0.527 | difficile | 8.777 | 2.596 | 5.84 → 2.35 | 270.9 → 146.2 |
| 27 | 0.428 | 0.428 | 0.428 | difficile | 11.133 | 1.981 | 8.03 → 2.13 | 230.8 → 103.8 |
| 28 | 0.440 | 0.440 | 0.440 | difficile | 10.785 | 2.720 | 7.98 → 2.91 | 218.9 → 105.1 |
| 29 | 0.300 | 0.300 | 0.300 | difficile | 17.709 | 1.125 | 12.26 → 1.41 | 250.5 → 76.7 |
| 30 | 0.435 | 0.435 | 0.435 | difficile | 10.948 | 1.917 | 7.72 → 2.01 | 241.2 → 108.9 |
| 31 | 0.300 | 0.300 | 0.300 | difficile | 23.025 | 1.606 | 14.66 → 1.85 | 295.9 → 90.8 |
| 32 | 0.404 | 0.404 | 0.404 | difficile | 11.920 | 1.975 | 8.52 → 2.18 | 234.6 → 98.4 |
| 33 | 0.352 | 0.352 | 0.352 | difficile | 13.954 | 2.432 | 9.74 → 2.72 | 246.5 → 95.8 |
| 34 | 0.300 | 0.300 | 0.300 | difficile | 21.153 | 1.760 | 13.38 → 1.98 | 299.7 → 94.4 |
| 35 | 0.300 | 0.300 | 0.300 | difficile | 21.885 | 1.532 | 12.95 → 1.63 | 343.0 → 105.6 |
| 36 | 0.300 | 0.300 | 0.300 | difficile | 21.088 | 1.640 | 13.19 → 1.82 | 306.7 → 97.8 |
| 37 | 0.379 | 0.379 | 0.379 | difficile | 12.792 | 2.061 | 8.65 → 2.19 | 262.5 → 106.0 |
| 38 | 0.300 | 0.300 | 0.300 | difficile | 28.989 | 1.922 | 16.69 → 1.98 | 361.9 → 113.0 |
| 39 | 0.339 | 0.339 | 0.339 | difficile | 14.552 | 1.842 | 9.78 → 2.08 | 265.6 → 94.1 |
| 40 | 0.305 | 0.305 | 0.305 | difficile | 16.444 | 1.360 | 11.80 → 1.72 | 233.1 → 75.1 |
| 42 | 0.485 | 0.485 | 0.485 | difficile | 9.647 | 1.848 | 6.57 → 1.80 | 258.8 → 127.0 |
| 43 | 0.485 | 0.485 | 0.485 | difficile | 9.650 | 1.850 | 7.01 → 1.92 | 227.2 → 111.6 |
| 44 | 0.583 | 0.583 | 0.583 | difficile | 7.806 | 3.205 | 5.44 → 2.89 | 246.7 → 147.8 |
| 47 | 0.493 | 0.493 | 0.493 | difficile | 9.473 | 1.734 | 7.60 → 1.97 | 186.3 → 92.8 |
| 48 | 0.460 | 0.460 | 0.460 | difficile | 10.254 | 1.714 | 7.59 → 1.86 | 219.0 → 102.1 |
| 50 | 0.772 | 0.772 | 0.772 | difficile | 5.654 | 3.421 | 4.36 → 2.98 | 202.0 → 158.4 |
| 51 | 0.417 | 0.417 | 0.417 | difficile | 11.489 | 1.442 | 8.05 → 1.56 | 244.6 → 102.9 |
| 52 | 0.771 | 0.771 | 0.771 | difficile | 5.663 | 3.348 | 4.24 → 2.84 | 213.8 → 166.5 |
| 53 | 0.616 | 0.708 | 0.616 | difficile, variation | 6.829 | 2.712 | 5.52 → 2.78 | 183.5 → 114.2 |
| 57 | 0.680 | 0.680 | 0.680 | difficile | 6.543 | 2.888 | 5.36 → 2.85 | 178.8 → 122.9 |
| 61 | 0.940 | 1.080 | 0.940 | variation | 2.822 | 3.109 | 2.44 → 2.76 | 161.2 → 152.7 |
| 62 | 0.743 | 0.854 | 0.743 | difficile, variation | 5.503 | 3.163 | 4.41 → 2.93 | 187.1 → 139.6 |
| 63 | 0.523 | 0.523 | 0.523 | difficile | 8.843 | 1.851 | 7.42 → 2.14 | 170.2 → 89.8 |
| 70 | 0.554 | 0.554 | 0.554 | difficile | 8.279 | 2.157 | 6.57 → 2.28 | 190.4 → 107.0 |
| 71 | 0.940 | 1.080 | 0.940 | variation | 3.488 | 3.712 | 2.83 → 3.09 | 182.9 → 172.9 |
| 73 | 0.738 | 0.738 | 0.738 | difficile | 5.957 | 2.863 | 4.64 → 2.59 | 197.8 → 146.4 |
| 83 | 0.940 | 1.080 | 0.940 | variation | 1.848 | 1.938 | 1.60 → 1.72 | 160.8 → 151.9 |
| 89 | 0.940 | 1.080 | 0.940 | variation | 1.514 | 1.604 | 1.37 → 1.49 | 146.2 → 138.4 |
| 92 | 0.940 | 1.080 | 0.940 | variation | 0.772 | 0.834 | 0.72 → 0.80 | 139.2 → 131.8 |
| 97 | 0.940 | 1.080 | 0.940 | variation | 1.425 | 1.480 | 1.30 → 1.39 | 143.4 → 135.4 |
| 101 | 0.940 | 1.080 | 0.940 | variation | 0.847 | 0.894 | 0.75 → 0.81 | 153.5 → 145.1 |
| 114 | 1.150 | 2.601 | 1.150 | facile | 0.140 | 0.430 | 0.15 → 0.44 | 98.3 → 113.4 |
| 118 | 1.150 | 2.507 | 1.150 | facile | 0.146 | 0.444 | 0.16 → 0.45 | 101.9 → 117.5 |
| 119 | 0.940 | 1.080 | 0.940 | variation | 0.676 | 0.696 | 0.70 → 0.74 | 112.2 → 106.0 |
| 121 | 0.940 | 1.080 | 0.940 | variation | 0.251 | 0.266 | 0.26 → 0.28 | 114.0 → 107.9 |
| 127 | 0.940 | 1.080 | 0.940 | variation | 0.930 | 0.937 | 0.93 → 0.97 | 118.8 → 112.2 |
| 128 | 1.150 | 4.000 | 1.150 | facile | 0.088 | 0.400 | 0.09 → 0.39 | 107.4 → 124.3 |

### Limites de la simulation

- Modèle analytique déterministe : pas de collisions, de projectiles ni de positionnement réels ; les dégâts subis sont une estimation agrégée par vague, rôle, boss et environnement.
- Hypothèses de progression : 25 crédits d'amorçage, plafond de module `1 + niveau/3` et déblocages abstraits ; le budget réel de départ est 0 et les déblocages réels passent par les récompenses (`ProgressRules`). Les échelles d'overrides sont appliquées comme au runtime (`ceil()` par ennemi et par partie du boss ; espions et cœur non mis à l'échelle).
- Plafond de population : `ENEMY_CAP = 130` unités par vague ; au-delà, les scores de menace `threat` et `baseThreat` sont multipliés par `130 / effectif` (les PV restent ceux de la vague complète) et `enemyCap` est exporté dans `docs/balance-simulations.json`.
- Les corrections sont des échelles de PV et de dégâts, pas des changements de composition ; la validation finale reste un test en main des niveaux corrigés et des stratégies défensive, offensive, équilibrée et longue portée.
