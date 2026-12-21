# Galaxy Siege: Reborn — Feuille de route des fonctionnalités

Date : 21 décembre 2026. Cette feuille de route distingue strictement :

- **Livré** : présent dans le code et couvert par les tests actuels.
- **Proposé — non implémenté** : piste argumentée, qui attend une validation
  avant toute écriture de code.
- **À trancher** : question de conception existante à confirmer avec le
  propriétaire du projet.

Les propositions sont classées par **valeur ajoutée** décroissante. Aucune ne
modifie l'économie, l'équilibrage ou l'identité sans validation explicite.

## 1. Déjà livré (rappel)

128 niveaux, Faille, défi quotidien, rôles télégraphiés, boss à trois paliers,
environnements (astéroïdes, turbulence, gravité), 20 modules dont 60/61/62 et
kit lance-roquettes, 3 configurations de vaisseau, atelier, historique
économique, records, 5 trophées, winroom, tutoriel, écran de fin de mission,
EN/FR/RU, refonte mobile et identité « Galaxy Siege: Reborn ».

## 2. Synthèse des propositions

| Rang | Proposition | Valeur | Complexité | Risque équilibrage | Dépendances |
| ---: | --- | --- | --- | --- | --- |
| P1 | Diagnostics de synergie et de rôle dans le hangar (lecture seule) | Très haute | Faible | Aucun | `ShipStats`, `hangar_overlay` |
| P2 | Écran de choix de langue et retours tactiles au socle safe area | Haute | Faible | Aucun | `android_safe_area.gd`, `--verify-screens` |
| P3 | Bibliothèque de vaisseaux : import/export local par code, partage hors ligne | Haute | Moyenne | Aucun | `ship_configs`, export profil |
| P4 | Objectifs secondaires dynamiques en Faille (contrats de vague) | Haute | Moyenne | Moyen (à simuler) | `FarmRun`, `DailyChallenge` |
| P5 | Nouvelles variantes d'ennemis élites (télégraphes existants) | Haute | Moyenne | Moyen | `EnemyLevelConfig`, rôles |
| P6 | Troisième palier de rejouabilité : boss de secteur alternatif | Haute | Élevée | Élevé | `EnemyBoss`, audit 128 niveaux |
| P7 | Progression cosmétique de la Faille (déblocages visuels sans statistique) | Moyenne | Moyenne | Faible | `ShipState`, Faille |
| P8 | Commandes tactiles : remappage et profils de disposition | Moyenne | Moyenne | Aucun | `touch_settings`, réglages |
| P9 | Recherche technologique / atelier étendu | Moyenne | Élevée | Élevé (économie) | Économie, catalogue |
| P10 | Instrumentation de performance et tableau de bord local | Moyenne | Faible | Aucun | `perf_monitor`, journal local |

## 3. Fiches détaillées

Chaque fiche suit les sept critères demandés : utilité, intérêt gameplay,
impact sur les systèmes existants, complexité, risques d'équilibrage,
dépendances, intégration proposée.

### P1 — Diagnostics de synergie et de rôle dans le hangar (lecture seule)

1. **Utilité** : rendre immédiatement compréhensibles les synergies déjà
   calculées (Feu concentré, Liaison réacteur, Bouclier en réseau, CABIN_2) et
   le rôle dominant du vaisseau (défensif, tir soutenu, portée, grappin).
2. **Intérêt gameplay** : meilleure lisibilité des choix de construction sans
   ajouter de statistique cachée ; favorise la diversité des configurations.
3. **Impact** : affichage seulement ; `ShipStats` reste la seule source de
   vérité ; aucun changement de sauvegarde (la fiche est recalculée).
4. **Complexité** : faible — panneau/fiche dans `hangar_overlay.gd` à partir des
   méthodes existantes de `ShipStats` et `ShipController.recalc_stats`.
5. **Risques d'équilibrage** : nuls, aucune valeur n'est modifiée.
6. **Dépendances** : `scripts/ship/ship_stats.gd`, `scripts/hangar/*`,
   `docs/BALANCE-MATRIX.md`.
7. **Intégration** : onglet ou encart repliable dans la fiche de vaisseau,
   tests de cohérence entre l'affichage et `ShipStats.evaluate`, captures
   golden inchangées par défaut (encart fermé).

### P2 — Écran de choix de langue et retours tactiles au socle safe area

1. **Utilité** : supprimer la dernière duplication de géométrie mobile et
   garantir le même comportement sur encoches et ratios 20:9/21:9.
2. **Intérêt gameplay** : confort et accessibilité ; moins de risque de bouton
   inaccessible sur téléphone.
3. **Impact** : `language_select_screen.gd`, `hangar_screen.gd`, helpers
   `android_safe_area.gd` ; aucune règle de jeu.
4. **Complexité** : faible.
5. **Risques d'équilibrage** : nuls.
6. **Dépendances** : `--verify-screens`, tests safe area existants.
7. **Intégration** : remplacer les helpers locaux par le socle partagé, ajouter
   des contrôles 20:9/21:9 ciblés ; livrable sans validation produit.

### P3 — Bibliothèque de vaisseaux : export/import local par code

1. **Utilité** : partager une construction ou la sauvegarder dans un profil,
   sans serveur ni compte.
2. **Intérêt gameplay** : encourage l'expérimentation et les défis entre
   joueurs ; complète les 3 configurations existantes.
3. **Impact** : `ShipState.ship_configs`, validation de modules/prix/catalogue,
   écran de configuration ; pas de monnaie échangée.
4. **Complexité** : moyenne (format versionné, validation stricte, compatibilité
   avec les sauvegardes).
5. **Risques d'équilibrage** : faibles si l'import vérifie les modules
   possédés/débloqués et les limites catalogue ; un code ne doit jamais offrir
   de module non débloqué.
6. **Dépendances** : validation d'import existante, empreinte SHA-256,
   `--verify-ship`.
7. **Intégration** : code lisible à copier/coller, stockage local uniquement,
   tests de rejet des charges invalides.

### P4 — Objectifs secondaires dynamiques en Faille

1. **Utilité** : casser la monotonie de la montée en proposant des contrats
   courts (ex. « ne pas perdre de cabine pendant 3 vagues », « collecter N
   ressources »).
2. **Intérêt gameplay** : choix de risque supplémentaires sans nouvelle monnaie.
3. **Impact** : `FarmRun`, `DailyChallenge`, écran de fin Faille.
4. **Complexité** : moyenne (état, télémétrie, génération déterministe).
5. **Risques d'équilibrage** : récompense à plafonner et à simuler ; ne pas
   concurrencer la courbe de campagne. Validation requise avant tout chiffre.
6. **Dépendances** : système de compteurs de Faille, tests déterministes.
7. **Intégration** : contrat tiré par graine de run, récompense en bonus de
   risque plafonné, section dédiée dans le résultat.

### P5 — Variantes d'ennemis élites (sans inflation de PV)

1. **Utilité** : enrichir la variété tactique avec des combinaisons de rôles
   existantes (ex. rapide + soutien, distance + résistant).
2. **Intérêt gameplay** : prioriser une cible ou gérer une combinaison plutôt
   que subir des PV supplémentaires.
3. **Impact** : `EnemyLevelConfig`, `EnemySystem`, télégraphes existants,
   audit `--audit-levels`.
4. **Complexité** : moyenne.
5. **Risques d'équilibrage** : moyens ; toute élite doit rester lisible et
   testée par simulation avant activation.
6. **Dépendances** : audit des 128 niveaux, `docs/BALANCE-MATRIX.md`.
7. **Intégration** : table de combinaisons déterministe par niveau, réutilisation
   des télégraphes 32/42/42/48 images, tests de déterminisme.

### P6 — Boss de secteur alternatif

1. **Utilité** : varier les fins de secteur sans multiplier les PV des boss
   actuels.
2. **Intérêt gameplay** : nouvelles lectures d'attaque/télégraphe/vulnérabilité.
3. **Impact** : `EnemyBoss`, `BossPart`, audit 128 niveaux, équilibrage,
   captures ; changement d'identité visuelle à valider.
4. **Complexité** : élevée.
5. **Risques d'équilibrage** : élevés ; nécessite une simulation complète et une
   recette humaine.
6. **Dépendances** : architecture boss actuelle, budget de récompense validé.
7. **Intégration** : proposition à écrire dans un document de conception dédié
   avant tout code ; commencer par un prototype hors campagne.

### P7 — Progression cosmétique de la Faille

1. **Utilité** : donner un objectif de long terme à la Faille sans casser la
   campagne.
2. **Intérêt gameplay** : récompense la régularité (vagues, défi quotidien).
3. **Impact** : `ShipState` (nouveau champ versionné), portail Faille, rendu du
   vaisseau/HUD ; aucune statistique de combat.
4. **Complexité** : moyenne.
5. **Risques d'équilibrage** : faibles si purement cosmétique ; ne jamais
   convertir en cristaux de campagne.
6. **Dépendances** : migration de sauvegarde, `UxState`/records.
7. **Intégration** : paliers de vagues validés en local, suivi dans records,
   migration douce v6 → v7.

### P8 — Remappage et profils de commandes tactiles

1. **Utilité** : accessibilité et confort sur écrans variés.
2. **Intérêt gameplay** : aucune modification de règles, meilleure prise en main.
3. **Impact** : `touch_settings`, réglages, HUD.
4. **Complexité** : moyenne.
5. **Risques d'équilibrage** : nuls.
6. **Dépendances** : `--verify-screens`, `--verify-user-path`, `ui_geometry`.
7. **Intégration** : éditeur simple accessible depuis les réglages, profil
   sauvegardé dans `ShipState` avec valeurs par défaut inchangées.

### P9 — Recherche technologique / atelier étendu

1. **Utilité** : donner une progression longue à l'atelier (déblocages de
   variantes, pas seulement des niveaux).
2. **Intérêt gameplay** : spécialisation du vaisseau.
3. **Impact** : économie, catalogue, récompenses, sauvegarde — **identité
   modifiée**.
4. **Complexité** : élevée.
5. **Risques d'équilibrage** : très élevés ; nécessite une refonte chiffrée de
   l'économie.
6. **Dépendances** : `ProgressRules`, `ModuleCatalog`, matrice d'équilibrage.
7. **Intégration** : **ne pas implémenter sans validation** ; proposition
   détaillée à chiffrer dans un document séparé.

### P10 — Instrumentation de performance et tableau de bord local

1. **Utilité** : objectiver les perfs avant toute optimisation (phase
   performance de la mission).
2. **Intérêt gameplay** : aucune règle ; confort si les mesures évitent des
   régressions.
3. **Impact** : `perf_monitor`, journal local opt-in, aucun envoi réseau.
4. **Complexité** : faible.
5. **Risques d'équilibrage** : nuls.
6. **Dépendances** : builds Windows et Android réels.
7. **Intégration** : mesure FPS/temps de frame/pic mémoire dans un overlay
   debug et un export JSON local ; aucune télémétrie distante.

## 4. Axes complémentaires demandés (proposés, non implémentés)

Ces cinq axes figuraient dans la demande d'évolution mais n'ont pas reçu de
fiche chiffrée P1–P10. Ils restent **strictement proposés** : ils touchent
l'économie, l'équilibrage ou l'identité et attendent une validation produit.

### A1 — Équipements rares et spécialisés

1. **Utilité** : donner des objets à identité forte, distincts des 20 modules
   actuels et des modules premium non achetables.
2. **Intérêt gameplay** : choix de construction plus expressif (par exemple
   module à usage limité ou à condition de synergie), sans inflation de PV.
3. **Impact** : catalogue, boutique, atelier, sauvegarde, `ShipStats`.
4. **Complexité** : élevée (données, acquisition, validation, équilibrage).
5. **Risques** : élevés ; aucun ajout sans simulation et décision sur les
   modules premium (DD-003).
6. **Dépendances** : `ModuleCatalog`, `ProgressRules`, `tools/balance_matrix.py`.
7. **Intégration** : commencer par un document de conception chiffré, des
   variantes sans nouvelle monnaie, puis une simulation avant implémentation.

### A2 — Capacités spéciales actives

1. **Utilité** : ajouter une décision ponctuelle au combat au-delà du tir
   automatique.
2. **Intérêt gameplay** : temps fort lisible et tactile (déclenchement unique,
   recharge), dans l'esprit des modules 55/56/57 déjà présents.
3. **Impact** : HUD tactile, `GameController`, entrées, équilibrage.
4. **Complexité** : moyenne à élevée (entrées tactiles, cooldown, annulation).
5. **Risques** : moyens ; à simuler et à tester sur écran tactile réel.
6. **Dépendances** : `game_hud`, `touch_settings`, `--verify-game`,
   `--verify-ui-geometry`.
7. **Intégration** : bouton unique à côté des commandes existantes, jamais
   obligatoire pour finir un niveau, aucune monnaie réelle.

### A3 — Missions particulières

1. **Utilité** : sortir du flux linéaire des 128 niveaux par des objectifs
   scénarisés (escorte, survie, sabotage) hors campagne principale.
2. **Intérêt gameplay** : renouveler les situations sans refaire les 128
   niveaux ni modifier leur difficulté.
3. **Impact** : `LevelManager`, `GameState`, `MapModel`, récompenses,
   sauvegarde des déblocages.
4. **Complexité** : élevée (conditions de victoire et de défaite nouvelles).
5. **Risques** : élevés sur l'économie si des cristaux supplémentaires sont
   offerts ; plafonner ou rendre cosmétique.
6. **Dépendances** : `ProgressRules`, audit des niveaux, garde-fous de boucle.
7. **Intégration** : mode séparé accessible depuis la carte, après validation
   de la récompense et des conditions d'échec ; tests dédiés.

### A4 — Récompenses alternatives

1. **Utilité** : offrir un choix autre que les cristaux ou une amélioration
   (cosmétique, clé de configuration, bonus de risque en Faille).
2. **Intérêt gameplay** : décisions de butin plus variées, sans obligation de
   choisir une carte de module.
3. **Impact** : `ProgressRules.award_choices`, panneau de fin, `pending_reward`,
   sauvegarde et ventilation des cristaux.
4. **Complexité** : moyenne.
5. **Risques** : élevés pour l'économie ; toute valeur nouvelle doit être
   simulée et plafonnée, sans concurrencer le budget effectif 13 468.
6. **Dépendances** : `win_panel_model.gd`, `--verify-game`,
   `--verify-reward-recovery`, `--verify-progress`.
7. **Intégration** : option purement cosmétique d'abord, sans cristaux
   supplémentaires, puis validation d'une variante chiffrée.

### A5 — Événements dynamiques

1. **Utilité** : rendre certaines vagues ou la Faille moins prévisibles sans
   hasard système (graine fixe).
2. **Intérêt gameplay** : événements annoncés et télégraphiés (tempête,
   convoi, pluie de météores), réutilisant les environnements existants.
3. **Impact** : `LevelEnvironment`, `FarmRun`, `DailyChallenge`, HUD, audio.
4. **Complexité** : moyenne à élevée (télégraphes, déterminisme, annulation).
5. **Risques** : moyens ; ne pas modifier la difficulté de campagne sans
   simulation, récompenses plafonnées.
6. **Dépendances** : environnements actuels, `AS3Random`, tests déterministes.
7. **Intégration** : d'abord en Faille et défi quotidien, avec annonce
   EN/FR/RU, puis étude séparée pour la campagne.

## 5. Questions à trancher avant de nouvelles fonctionnalités

| Question | État actuel | Décision attendue |
| --- | --- | --- |
| Le soutien doit-il pouvoir s'auto-soigner ? | `enemy_alien.gd` le permet, l'AS3 est muette sur l'intention Reborn | Confirmer ou corriger avec test |
| Le soutien ALIENGUN doit-il tirer des salves ? | `support_wing.gd` ne produit pas de salve | Confirmer l'intention |
| Les tirs du soutien comptent-ils comme tirs du joueur ? | oui dans `ProjectileSystem` | Définir la sémantique de statistiques |
| Les surtirs doivent-ils entrer dans `damage_dealt` ? | oui actuellement | Définir « dégâts infligés » |
| Faut-il recalculer `maxCompleted` d'anciennes sauvegardes ? | valeur sauvegardée conservée | Choisir compatibilité vs intégrité |
| Faut-il une récompense cosmétique au défi quotidien ? | récompense en cristaux seulement | Valider une éventuelle évolution |

## 6. Ordre de passage conseillé

1. **P1, P2, P10** : faible risque, forte lisibilité, aucune validation
   d'équilibrage nécessaire (P10 à faire avant toute optimisation).
2. **P3, P4, P5** : après décisions sur les questions ci-dessus et une première
   session de recette humaine.
3. **P6, P7, P8** : après validation de la direction et migration de sauvegarde.
4. **Axes A1–A5** : après cadrage écrit, validation économique et simulation ;
   **P9** seulement après validation économique et produit explicite.
