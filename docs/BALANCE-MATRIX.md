# Matrice d'équilibrage — Galaxy Siege 3

Générée le 2026-12-19 par `python tools/balance_matrix.py`. Empreinte des sources : `ea7b30dfc212f9a5`. Sources réelles lues : `docs/audit/levels.json` (128 niveaux audités), `Data/levels.json` (économie et formules), `Data/modules.json`, `docs/module_stats.json` (variante A), `scripts/progression/progress_rules.gd` et `scripts/ship/ship_stats.gd` (formules de combat et synergies reproduites).

## 1. Méthode et limites

- **Score de charge** : `ennemis prévus × 0,35 + vagues × 1,5 + espions × 2 + présence petite/moyenne/grande × 1/2/5 + pièces du boss × 1,5 + pièces latérales × 0,8 + faisceaux × 0,6 + rayons × 0,8 + bonus boss 6`.
- **Portée** : indice de contenu, pas une simulation de combat complète. Les profils sont des constructions théoriques évaluées avec les formules exactes de `ShipStats` (variante A, car la variante B du RNG AS3 n'est pas validée) ; la viabilité réelle en jeu reste à confirmer manuellement.
- **Repères** : charge médiane **210.40**, minimum **17.40**, maximum **902.00** ; 128 niveaux, 0 erreur(s) d'audit, 0 récompense(s) hors plage attendue.
- **Économie** : `Data/levels.json` documente la formule d'origine `10 + rand(7) + niveau/2 + niveau/10`, mais le code applique `16 + rng.g() % 8 + level + level / 10` (boost volontaire ×~1,6). La matrice vérifie la plage réelle `16 + niveau + niveau/10` à `23 + niveau + niveau/10` et somme les récompenses auditées à partir de `startCrystals = 0`.

## 2. Niveaux repérés

- **Sous la charge d'alerte basse (147.28)** : 43 niveaux — 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 29, 30, 31, 35, 38, 42, 46, 51, 52, 62, 63, 68, 73, 96, 108, 122.
- **Au-dessus de la charge d'alerte haute (305.08)** : 31 niveaux — 54, 69, 72, 75, 77, 82, 84, 87, 88, 90, 95, 98, 101, 103, 104, 106, 107, 109, 110, 112, 113, 114, 115, 118, 119, 120, 121, 123, 124, 126, 127.
- **Boss complet (`bossParts > 0`)** : 126 niveaux ; sans boss : 1, 2. Pièces latérales présentes sur 128 niveaux.
- **Récompenses hors plage attendue** : aucune.

### 12 niveaux les plus légers

| Niveau | Vagues | Ennemis prévus | Espions | Pièces boss | Charge | Récompense |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1 | 3 | 26 | 0 | 0 | 17.40 | 21 |
| 2 | 2 | 46 | 0 | 0 | 21.70 | 24 |
| 3 | 2 | 33 | 1 | 2 | 32.55 | 19 |
| 4 | 3 | 44 | 0 | 2 | 35.90 | 22 |
| 5 | 3 | 46 | 1 | 4 | 43.40 | 25 |
| 10 | 3 | 14 | 1 | 9 | 45.10 | 31 |
| 6 | 3 | 69 | 1 | 4 | 47.25 | 28 |
| 7 | 2 | 62 | 1 | 6 | 51.30 | 22 |
| 8 | 2 | 61 | 1 | 6 | 54.95 | 25 |
| 17 | 2 | 37 | 1 | 15 | 60.05 | 34 |
| 15 | 3 | 48 | 1 | 11 | 62.00 | 36 |
| 9 | 3 | 66 | 1 | 9 | 62.70 | 28 |

### 12 niveaux les plus chargés

| Niveau | Vagues | Ennemis prévus | Espions | Pièces boss | Charge | Récompense |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 118 | 3 | 2366 | 2 | 32 | 902.00 | 151 |
| 114 | 2 | 2286 | 2 | 33 | 874.00 | 147 |
| 87 | 3 | 1746 | 2 | 31 | 681.90 | 117 |
| 113 | 3 | 1606 | 2 | 32 | 641.00 | 144 |
| 77 | 3 | 1546 | 2 | 29 | 608.90 | 105 |
| 69 | 2 | 1386 | 2 | 29 | 553.00 | 97 |
| 126 | 2 | 1281 | 2 | 32 | 522.75 | 159 |
| 90 | 2 | 1230 | 2 | 31 | 505.40 | 118 |
| 104 | 2 | 1201 | 2 | 32 | 496.95 | 134 |
| 127 | 3 | 1010 | 2 | 32 | 433.20 | 154 |
| 121 | 3 | 1004 | 2 | 33 | 431.00 | 152 |
| 107 | 3 | 988 | 2 | 32 | 426.70 | 135 |

### Récompenses par rapport à la charge

- Plus faibles ratios récompense/charge : niveau 118 (151 cristaux, ratio 0.17), niveau 114 (147 cristaux, ratio 0.17), niveau 77 (105 cristaux, ratio 0.17), niveau 87 (117 cristaux, ratio 0.17), niveau 69 (97 cristaux, ratio 0.17), niveau 33 (57 cristaux, ratio 0.20), niveau 54 (78 cristaux, ratio 0.22), niveau 113 (144 cristaux, ratio 0.23), niveau 45 (69 cristaux, ratio 0.23), niveau 90 (118 cristaux, ratio 0.23).
- Plus forts ratios : niveau 1 (21 cristaux, ratio 1.21), niveau 122 (155 cristaux, ratio 1.20), niveau 2 (24 cristaux, ratio 1.11), niveau 96 (126 cristaux, ratio 1.07), niveau 108 (138 cristaux, ratio 1.03), niveau 73 (101 cristaux, ratio 0.99), niveau 51 (77 cristaux, ratio 0.89), niveau 117 (148 cristaux, ratio 0.86), niveau 63 (87 cristaux, ratio 0.77), niveau 68 (94 cristaux, ratio 0.73).
- Lecture : un faible ratio signale un niveau plus exigeant que sa récompense ; il ne faut pas y concentrer les pics de difficulté sans contrepartie.

## 3. Budget cumulé réel (cristaux audités)

| Jusqu'au niveau | Récompenses cumulées | Charge du niveau | Récompense du niveau |
| ---: | ---: | ---: | ---: |
| 1 | 21 | 17.40 | 21 |
| 16 | 446 | 65.65 | 39 |
| 32 | 1158 | 153.60 | 54 |
| 48 | 2158 | 159.75 | 67 |
| 64 | 3437 | 286.15 | 90 |
| 80 | 4999 | 207.15 | 103 |
| 96 | 6853 | 117.60 | 126 |
| 112 | 8973 | 352.50 | 141 |
| 128 | 11385 | 297.55 | 162 |

## 4. Profils de vaisseaux simulés (formules ShipStats)

| Profil | Construction | DPS de base | DPS avec synergies | DPS / 100 cristaux | Coque | Bouclier | Résistance | Carburant | Coût | Niveau d'accessibilité |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Défensif équilibré | 2 RIFFLE niv. 3 adjacents, 1 LASER niv. 3, 2 SHIELD niv. 3 adjacents, 1 FUEL niv. 3, 1 CABIN_2 niv. 3 | 7.17 | 8.56 | 13.17 | 201 | 106 | 307 | 17.9 s | 65 | 4 |
| Offensif verre-canon | 3 LASER niv. 6 adjacents, 1 ROCKET niv. 6, 1 SHIELD niv. 2, 1 FUEL niv. 2 | 15.96 | 16.22 | 10.81 | 93 | 34 | 127 | 12.8 s | 150 | 7 |
| Feu concentré + réseau | 4 RIFFLE niv. 4 en ligne (Feu concentré), 2 SHIELD niv. 4 adjacents (Bouclier en réseau), 1 FUEL niv. 4 adjacent au dernier RIFFLE | 28.80 | 36.00 | 43.90 | 255 | 148 | 403 | 23.1 s | 82 | 4 |

Synergies actives et lecture :

- **Défensif équilibré** : synergies focused_fire, reactor_link, shield_net ; réduction des dégâts 25 %, vitesse 100 %, autonomie 17.9 s, résistance par 100 cristaux 472.31.
- **Offensif verre-canon** : synergies focused_fire, reactor_link ; réduction des dégâts 0 %, vitesse 100 %, autonomie 12.8 s, résistance par 100 cristaux 84.67.
- **Feu concentré + réseau** : synergies focused_fire, reactor_link, shield_net ; réduction des dégâts 0 %, vitesse 100 %, autonomie 23.1 s, résistance par 100 cristaux 491.46.

Ces chiffres mesurent le rendement théorique, pas la victoire : le profil offensif concentre les dégâts mais son autonomie et son bouclier limitent les longs niveaux ; le défensif absorbe davantage mais frappe moins fort ; la synergie Feu concentré (+10 % dégâts et ×0,9 délai) récompense le placement adjacent sans rendre les autres armes inutiles. Une validation en partie réelle reste nécessaire.

## 5. Modules, armes et rôles

| Type | Nom | Catégorie | DPS niv. 1 | DPS niv. 10 | DPS/prix niv. 10 | PV niv. 1 | PV niv. 10 | Portée niv. 10 | Prix niv. 1 | Prix niv. 10 |
| ---: | --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 10 | RIFFLE | arme | 1.33 | 45.00 | 0.92 | 12 | 132 | 165 | 3 | 49 |
| 15 | LASER | arme | 0.67 | 4.72 | 0.06 | 5 | 27 | 360 | 5 | 81 |
| 30 | ROCKET | arme | 1.44 | 26.05 | 0.23 | 5 | 39 | 240 | 7 | 114 |
| 35 | ALIENGUN | arme | 2.67 | 157.50 | 0.69 | 10 | 55 | 240 | 14 | 228 |
| 36 | PLASMA | arme | 17.14 | 440.00 | 1.93 | 20 | 28 | 460 | 14 | 228 |
| 50 | CRAFTED | arme | — | — | — | 0 | 0 | 0 | 0 | 0 |
| 60 | RAILGUN | arme | 3.00 | 62.86 | 0.21 | 14 | 55 | 380 | 18 | 294 |
| 61 | SCATTER | arme | 4.50 | 111.89 | 0.43 | 10 | 55 | 200 | 16 | 261 |
| 62 | TESLA | arme | 2.18 | 69.47 | 0.21 | 12 | 132 | 170 | 20 | 326 |
| 20 | SHIELD | bouclier | 0.00 | 0.00 | 0.00 | 25 | 419 | 130 | 5 | 81 |
| 40 | SHIELD2 | bouclier | 0.00 | 0.00 | 0.00 | 600 | 5382 | 190 | 90 | 1470 |
| 5 | FUEL | carburant | 0.00 | 0.00 | 0.00 | 4 | 87 | 0 | 3 | 49 |
| 0 | CABIN | coque | 0.00 | 0.00 | 0.00 | 25 | 11976 | 0 | 45 | 735 |
| 1 | CABIN_1 | coque | 0.00 | 0.00 | 0.00 | 7 | 3353 | 0 | 5 | 81 |
| 2 | CABIN_2 | coque | 0.00 | 0.00 | 0.00 | 8 | 3832 | 0 | 5 | 81 |
| 3 | CABIN_3 | coque | 0.00 | 0.00 | 0.00 | 6 | 2874 | 0 | 5 | 81 |
| 25 | GRABBER | utilitaire | 0.00 | 0.00 | 0.00 | 5 | 5 | 720 | 8 | 130 |
| 55 | NUKE | spécial | — | — | — | 0 | 0 | 0 | 0 | 0 |
| 56 | HEAL | spécial | — | — | — | 0 | 0 | 0 | 0 | 0 |
| 57 | CALL | spécial | — | — | — | 0 | 0 | 0 | 0 | 0 |

- Meilleur rendement DPS/prix au niveau 10 : **PLASMA** (1.93).
- Rendement le plus faible : **LASER** (0.06).
- **LASER chargé** : au niveau 10, la formule exacte de `ShipStats` (charge 36 images + faisceau 42 images + délai) donne **4.72 DPS soutenu**, plus bas que sa cadence théorique ; c'est un point d'équilibrage à vérifier en jeu.
- **Bouclier** : meilleur rendement PV/prix au niveau 10 pour **SHIELD** (5.17 PV par cristal).
- Les valeurs `—` correspondent aux modules spéciaux (NUKE, HEAL, CALL, CRAFTED) sans statistiques par niveau dans `docs/module_stats.json` ; leur effet est à usage unique, hors DPS soutenu.
- Les armes à dégâts de zone (NUKE, ROCKET) et à chaîne (TESLA) ne se comparent pas au seul DPS mono-cible ; la colonne `multiDpsL10` reste disponible dans le JSON.

## 6. Ennemis et boss

- Présence dans les 128 niveaux : petits 106 niveaux, moyens 106 niveaux, grands 99 niveaux, espions 202 apparitions initiales.
- Boss complet : 126 niveaux ; pièces latérales : 128 niveaux ; 109 avec faisceaux, 24 avec rayons.
- Boss les plus chargés (volume de pièces + faisceaux + rayons) : 118, 114, 87, 113, 77, 69, 126, 90, 104, 127.
- Niveaux sans pièce de boss centrale : 1, 2 ; ils conservent des pièces latérales et doivent être rejoués pour confirmer qu'ils restent lisibles comme niveaux d'introduction.

## 7. Recommandations d'équilibrage (à valider en jeu)

1. Les niveaux signalés « légers » peuvent accueillir un objectif secondaire ou une vague renforcée plutôt qu'une hausse globale des PV.
2. Les niveaux signalés « chargés » doivent garder des télégraphes lisibles et une récompense au moins dans la moyenne.
3. Les récompenses par charge les plus faibles sont à surveiller en priorité ; aucune valeur de niveau n'a été modifiée dans cette passe.
4. Vérifier en jeu le LASER chargé, les modules défensifs et les boss sans pièce centrale avant tout rééquilibrage.
5. Conserver la diversité des constructions : le placement adjacent, les boucliers en réseau et le carburant ont chacun un coût et un bénéfice distincts.
