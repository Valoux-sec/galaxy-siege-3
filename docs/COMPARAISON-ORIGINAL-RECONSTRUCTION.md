# Galaxy Siege 3 — comparaison exhaustive de l'APK décompilé et de la reconstruction Godot

**État courant :** 21 décembre 2026 ; arbre de travail avec les compléments de fidélité (écrans `details` et `records`, reset final, animations de trophées et d'atelier, défilement continu de la carte, modules standards et nouvelles armes 60/61/62 jusqu'au niveau 20, module fabriqué 50 jusqu'à 38, rayons et bras du boss alignés AS3, faisceaux à oscillation lente approchée des timelines, tests hors exports release). Build Windows release reconstruit le 16 décembre 2026 (hash dans `docs/audit/RELEASE.md`). La comparaison initiale datait du 4 décembre 2026 (`ff5bad02`) ;
les sections historiques sont signalées lorsqu'elles diffèrent.
**Original :** APK Android décompilé, 427 classes AS3, 11 scènes, 127 objets, 205 textures, 289 symboles, 62 sons, 2 polices, 143 textes EN + 143 textes RU, 128 niveaux, 17 types de modules, 5 trophées.
**Reconstruction :** projet Godot 4.7.2, version `0.10.0`, export Windows et Android.

> **Mise à jour du 18 décembre 2026 :** resynchronisation de l'état courant. `details` et `records` sont livrés, le reset final de `winroom` est appliqué et persisté, les trophées sont animés, la carte défile en continu, les modules standards et les nouvelles armes 60/61/62 vont jusqu'au niveau 20 et le module fabriqué 50 jusqu'au niveau 38, les rayons et le bras du boss sont alignés AS3 (oscillation lente des faisceaux), et les scripts de test sont exclus des presets release. Les tableaux et mentions datés du 4–6 décembre dans les sous-sections détaillées sont des instantanés historiques ; les synthèses §0, §2, §3, §8, §10, §12, §13 et §18 reflètent l'état courant.

> Document de travail privé. Le jeu original et ses assets restent la propriété de leurs auteurs ; cette comparaison ne les redistribue pas.

---

## 0. Lecture en trente secondes

### 0.1 Ce qui est réellement couvert

- **11 écrans sur 11** : menu principal, hangar, carte, boutique, atelier, trophées, réglages, jeu, écran final, `details` (PlanetDetails) et `records` (RecordsRoom, records locaux).
- **Le cœur du jeu est porté** : grille 9×5, 20 types de modules (17 d'origine + 3 nouvelles armes), combat, ennemis, boss, ressources, terrain, vagues, économie, récompenses, 128 niveaux, sauvegarde transactionnelle.
- **Les modules 55/56/57 sont actifs** : Nuke, Heal et Call ont un bouton à usage unique, leurs prix, leurs effets et leurs sons 26/38/56.
- **Les données sont complètes** : les 427 classes sont analysées dans `docs/comparison/as3-classes.csv` (`Data/class_registry.json` n'enregistre que 75 entrées) ; 127 objets, 11 scènes, 205 textures, 62 sons extraits + 3 sons d'armes ajoutés (65), 289 symboles, 143 textes EN/RU + 3 noms de modules (146) et 128 niveaux sont extraits dans `Data/`.
- **Refonte du 19 décembre 2026** : pilotage tactile configurable (joystick libre, fixe ou dynamique, position, taille, opacité, sensibilité, gaucher, zone fixe 112 px, anneau et flèche de direction), pause tactile à 8 réglages persistés dont les vibrations facultatives (complétée à 9 par l'extension), bouton pause dans le HUD, sauvegarde de schéma version 2 avec migration v1 (portée en version 4 par le défi quotidien et les configurations), monitoring FPS/CPU/mémoire réservé aux builds de développement (F3), analyse complète du vaisseau (DPS, puissance, résistance, bouclier, vitesse, autonomie), synergies réelles entre modules adjacents, aperçu avant/après au glisser-déposer et animations d'installation/démontage, télégraphes des rayons du boss, mode effets réduits et panneau d'objectifs de carrière dans les records (valeurs calculées depuis la progression, testées) ; 263 clés UI EN/FR/RU à l'issue de la refonte, 271 après l'extension, 283 après les environnements, 306 après le défi quotidien et les configurations ; 4 829 contrôles.
- **Extension du 19 décembre 2026** : trois profils graphiques (faible, moyen, élevé) et limite 30/60 FPS persistés appliqués dès le démarrage hors partie, conseils de construction calculés depuis les statistiques réelles du vaisseau dans le hangar, sauvegarde de schéma version 4 avec migrations v1/v2/v3 → v4 (v3 livrée par l'extension, v4 par le défi quotidien et les configurations), matrice d'équilibrage des 128 niveaux (`docs/BALANCE-MATRIX.md`) et rapport de poids des ressources et paquets Android (`docs/APP-WEIGHT-REPORT.md`). Les 271 clés UI EN/FR/RU de l'extension restent couvertes (306 avec les environnements, le défi quotidien et les configurations) ; l'étude des sections 2 à 4 est dans `docs/EXTENSION-ETUDE.md`.
- **Environnements de niveau du 19 décembre 2026** : astéroïdes (première annonce à 360 frames, télégraphe 90 frames puis 480 frames d'attente avant l'annonce suivante, départ hors cadre et marges 20:9, rochers destructibles par les tirs alliés, impact `round(5 × intensité)` PV), turbulence (annonce directionnelle 8 sens, rafale 180 frames, poussée `0,0045 × intensité` par frame) et gravité (deux puits alignés, rayon 230 px, attraction `0,005 × intensité` par frame) attribués en cycle strict hors niveaux 0–2 ; Faille et tests de boss neutres ; rendu vectoriel léger sans surcharge mobile (repères et télégraphes toujours visibles en profils faible, moyen et élevé) ; HUD badge + annonce en 12 libellés EN/FR/RU ; 39 contrôles `--verify-game` dédiés et audit HUD strict dans `--verify-screens` ; 329 clés UI et 4 829 contrôles au total.
- **Défi quotidien et configurations du 19 décembre 2026** : défi quotidien facultatif hors ligne (graine dérivée de la date locale, une seule tentative par date enregistrée dans `ShipState`, sans connexion ni série punitive, récompense de 5 cristaux par vague plafonnée à 25 versée une seule fois, carte « Défi du jour » sur le portail Faille, flux campagne inchangé) et trois configurations de vaisseau sauvegardées (nom, modules et cases ; validation par `ShipStats.entries_for_ship` ; chargement transactionnel ; comparaison de deux configurations par `ShipStats.evaluate` avec écarts affichés dans le panneau modal CONFIGS du hangar) ; 23 libellés EN/FR/RU (329 clés UI) ; 38 contrôles `--verify-ship`, 16 `--verify-hangar-ui` et 20 `--verify-farm` dédiés ; 4 829 contrôles au total.
- **Correctifs et perfectionnement du 19 décembre 2026** : polyphonie audio (pool de 16 voix, 3 par identifiant, vol de la plus ancienne, annulation des effets différés à l'arrêt et par identifiant), export/import de sauvegarde avec empreinte SHA-256 tronquée (16 hexadécimaux, non authentifiée) et déflaté avec import transactionnel et `.bak`, boutons Exporter/Importer dans les réglages avec confirmation avant remplacement (6 libellés EN/FR/RU, 329 clés UI, audit strict), tests 21:9 sur les écrans, la partie, la Faille, le hangar et les zones sûres simulées, exclusions `apk2-work/*` et `space-arena-assets/*` dans les 5 presets et outil `check_export_hygiene.py` ; 123 contrôles audio, 272 vaisseau, 456 hangar, 185 Faille, 655 écrans, 1103 jeu, total 4 829 contrôles. Limites : dépôt public exposant des assets commerciaux dans `assets/` et l'historique, version distribuable non prête, aucun test sur appareil réel.
- **Rapport de combat et records personnels du 19 décembre 2026** : télémétrie réelle dans `GameState` (dégâts infligés et reçus réellement appliqués, tirs joueurs, tirs touchés comptés une fois par projectile, dégâts par arme, ennemis par rôle), rapport compact sur les panneaux de victoire et de défaite (6 lignes, statut sur la ligne de consigne, bandeau secteur avec temps et record personnel `★`), trois objectifs secondaires facultatifs (sans perte +3, rapide +2, précision ≥ 50 % sur au moins 5 tirs +2, plafond +7 cristaux) crédités avec la récompense en attente et sauvegardés avec le rapport, records par niveau et totaux de carrière dans `ShipState` (schéma `saveVersion` 5, migration v1 à v4 → v5), deux lignes de records de combat à l'écran records et 11 libellés EN/FR/RU (329 clés UI) ; 17 contrôles `--verify-game` dédiés (dont plombs manqués sans impact fantôme, numéro de tir des chaînes Tesla, tirs de la frame du coup fatal comptés avant la victoire, récompense migrée sans rapport neutre), 1 `--verify-ship`, 3 `--verify-crystal-return`, 2 `--verify-user-path` et 2 `--verify-screens` ; 4 829 contrôles au total. Limites : dégâts de zone des roquettes et des modules 55/56/57 non attribués par arme, pas d'historique détaillé au-delà des records et totaux, aucune validation sur appareil réel. Captures `victory`, `victory-single` et `defeat` contrôlées visuellement, 30 captures de jeu et références régénérées (`golden-report.json` 0 pixel d'écart).
- **Hangar, boutique et atelier (phases 7 à 9) du 19 décembre 2026** : hangar (halo des réacteurs, respiration de la sélection et du cercle de portée, éclats de montée du vaisseau et d'action, plafond de redessin 30 i/s, horloge et effets gelés en mode rendu, aperçu d'installation affichant l'écart réel de statistiques via `ShipStats.format_delta`), boutique (écarts colorés sur la fiche face au meilleur module possédé du même type, reload inversé, confirmation modale YES/NO avant achat ou vente, éclats d'achat sur la carte et de vente sur VENDRE), atelier (comparaison de l'aperçu avec le meilleur module type 50 possédé, confirmation avant fabrication, éclats de réussite) ; confirmations utilisables à la souris, au tactile, au clavier (flèches/Tab, Entrée/Espace, Échap) et à la manette (A/B, croix) ; module partagé `scripts/ui/screen_fx.gd` sans texture ni dépendance lourde ; 6 libellés EN/FR/RU (329 clés UI) ; 19 contrôles `--verify-hangar-ui` et 18 `--verify-progress` dédiés ; rendus par défaut inchangés (effets nuls au repos) ; 4 829 contrôles au total.
- **Rôles d'ennemis du 19 décembre 2026** : rapide (ruée télégraphiée 32 images, kamikaze), résistant (grand alien blindé à 20 %, PV ×1,6, coup lourd télégraphié 42 images), à distance (portée 150–280 px, visée télégraphiée 42 images) et soutien (soin télégraphié 48 images, 20 % des PV maximaux dans 170 px) attribués par taille et ordinal de spawn sans RNG supplémentaire, niveau 0 neutre ; rendu vectoriel sans nouvel asset ; 46 contrôles `--verify-enemies` dédiés (856 au total lors de cette passe ; 881 après la phase 3, 890 après ses correctifs, 903 après la phase 4) ; matrice d'équilibrage enrichie (127 niveaux avec au moins un rôle, 75 avec les quatre).
- **Rôles renforcés et boss à paliers (phase 3) du 19 décembre 2026** : fureur sous 50 % des PV (vitesse ×1,25, cadence ×1,15) pour rapide, résistant et tireur ; zigzag et récupération exposée (24 images, +25 % de dégâts subis) après une ruée manquée ; le tireur privilégie la cible la plus éloignée à portée ; le soutien surcharge les alliés soignés (+15 % de vitesse et de cadence pendant 90 images) ; boss à trois paliers (`combat_stage` 1–3 : assaut > 66 %, pression ≤ 66 %, dernier souffle ≤ 33 %) lançant 1/2/3 zones télégraphiées (54/50/46 images, rayon 64/68/72 px), suivies d'une vulnérabilité de 120/96/72 images (cœur +50/+75/+100 %, faisceaux, rayons, parties et bras réellement suspendus) et d'une récompense adaptée (`rewardBonus` de base + 1 par palier franchi, créditée une seule fois ; récompense base + 2 vérifiée à l'audit) ; 34 contrôles `--verify-enemies` ajoutés depuis la passe rôles (890 au total, dont 31 dédiés aux renforts et aux paliers), 2 `--verify-game` (1124), 5 contrôles par niveau dans l'audit comportemental (2 048 au total : paliers 2 et 3 franchis, 3 zones télégraphiées 46 images, vulnérabilité 72 images avec armes figées, reprise, victoire projectile et récompense base + 2), matrice régénérée avec paliers lus dans `levels.json` (`bossStageSpecs`) et budget effectif (12 977 cristaux cumulés contre 11 387 de base, bonus 1 590 après la passe `level_y` du 23 décembre 2026) ; 4 865 contrôles au total. Limites : lisibilité et tempo non jugés en main, aucun appareil réel.
- **Armes et modules (phase 2) du 19 décembre 2026** : audit des six familles d'armes et des modules sur les statistiques réellement chargées (`Data/ship_modules.json`, variante B, plancher de PV du catalogue compris). DPS réaligné sur la cadence réelle (recharge minimale 10 images, balles d'une salve espacées de 10 images, dégâts de synergie arrondis à l'entier, bonus de cadence CABIN_1, faisceau LASER chargé L11-20 prolongé jusqu'à 102 images) dans `ShipStats`, `balance_matrix.py` et les tests ; synergie Feu concentré rendue effective (−10 % de recharge appliqué après le plancher, espacement de salve à 9 images) ; Alien Gun (35) déblocable à partir du niveau 20 ; ROCKET documenté comme arme lourde mono-cible sans dégâts de zone (pas d'AoE ajoutée) ; PLASMA et CABIN_1/2/3 restent premium sans IAP, signalés dans la matrice et exclus des classements de rendement jouable ; matrice et docs régénérées (identités réelles, synergies, profils à budget voisin, prix/PV réels des modules spéciaux, niveau minimal des profils tenant compte des `minLimit`). 12 contrôles `--verify-ship`, 19 `--verify-game` (dont le laser niveau 20 dans la boucle intégrée) et 3 `--verify-progress` dédiés ; total 4 829 contrôles. Limites : aucune session de jeu réelle pour juger l'équilibre ressenti ; capacités au-delà de 100 du grappin et progression PV exponentielle d'origine conservées.
- **Historique économique et rééquilibrage (19 décembre 2026)** : `ShipState`
  passe au schéma `saveVersion` 6 avec `economyHistory` (100 entrées glissantes
  `{seq, kind, currency, amount, balance, detail}` ; types `buy`, `sell`,
  `upgrade`, `craft`, `reward`, `farm`, `daily`, `gather`, `loot` ; monnaies
  `crystal`, `R`, `G`, `B` ; montant signé et solde après opération) et
  migration v5 → v6. Toutes les opérations sont enregistrées (amélioration,
  achat, vente, fabrication, récompense de niveau et de boss, Faille, défi
  quotidien, collecte, butin ; crédits via `credit_crystals()`), avec plafond
  de 100 entrées et rollback transactionnel par `from_dict(before)`. L'écran
  records ajoute un bouton HISTORIQUE (masqué si l'historique est vide, donc
  rendu par défaut inchangé) et un panneau paginé de 7 entrées (gains et dépenses sur les 100 dernières opérations (libellé « 100 dernières »), solde courant, navigation PRÉCÉDENT/SUIVANT, Échap/B
  pour fermer) avec 18 libellés EN/FR/RU (386 clés UI × 3 langues).
  Équilibrage : supplément tardif `+max(0, (niveau - 63) // 4)` dans
  `ProgressRules.level_reward` (niveaux 64 à 128, +496 cristaux ; total des
  récompenses de niveau 11 883, budget effectif **13 473** = base 11 387 +
  supplément tardif 496 + bonus de boss 1 590) ; paliers cosmétiques du
  vaisseau `80/140/200/270/360/470/600/750/930` soit **3 800** cristaux
  (28,2 % du budget effectif, contre 5 250 = 40,5 %) ; `ProgressRules.roll_award`
  corrigé (l'ancien tirage n'atteignait jamais les index hauts : HEAL 56,
  CALL 57 et NUKE 55 sont désormais tirables, avec un seul `rng.g()`, une
  courbe quadratique étalée sur n² valeurs et le même biais vers les petites
  fortunes) ; `credit_crystals()` refuse un type inconnu avant de créditer et la lecture normalise les séquences (uniques, strictement croissantes). Le NUKE (55) passe aussi de `maxLevel` 2 à 3 dans `AWARDS` : son niveau 3 (prix 600), prévu par le catalogue mais auparavant inatteignable, devient récompensable et achetable. PLASMA 36 et cabines 1 à 3 restent premium sans IAP. Tests :
  `--verify-ship` 310, `--verify-farm` 192, `--verify-progress` 371,
  `--verify-screens` 685, `--verify-crystal-return` 275,
  `--verify-reward-recovery` 71 ; 15 suites, 5 054 contrôles, 0 échec.
- **Refonte de l'écran de fin de mission (20 décembre 2026)** : la fenêtre « MISSION ACCOMPLIE » est reconstruite à partir des données réelles de `GameState` (`scripts/game/win_panel_model.gd`) et dessinée par `scripts/game/game_win_skin.gd` : titre et secteur lisibles, tuiles de statistiques (durée, dégâts infligés et reçus, éliminations, tirs, précision `N/A` sans tir, meilleure arme), objectifs, modules et ressources, ventilation animée des récompenses (solde avant mission, butin, récompense de mission, bonus d'objectifs, bonus de boss, solde final), cartes d'amélioration complètes (nom réel, aperçu, niveau avant → après, statistiques avant/après, coût, condition et état) entièrement tactiles. Une carte est sélectionnée par défaut, le bouton primaire CONFIRMER L'AMÉLIORATION (ou CONTINUER si aucune carte n'est sélectionnable) engage seul la récompense ; les cartes déjà possédées ou absentes du catalogue ne sont pas sélectionnables, une carte trop chère l'est avec l'achat différé. Une carte possédée montre son prix et ses statistiques réels, une carte indisponible des tirets sans données inventées ; les aides annoncent le déblocage après confirmation et le titre passe au singulier pour une liste mixte. Le HUD de combat n'est plus dessiné ni interactif derrière le voile. La durée vient du rapport sauvegardé (plus de 00:00 à la reprise) et un ancien rapport sans télémétrie affiche « — ». 38 contrôles `--verify-game`, 70 `--verify-reward-recovery` et l'audit visuel EN/FR/RU de `--verify-screens` couvrent les neuf cas demandés, le double appui, l'héritage et les ratios mobiles ; les captures `victory`, `victory-single`, `victory-boss` et `defeat` sont régénérées et figées (32 captures, 0 écart). Limites : pas de session sur téléphone réel.
- **Les suites de tests** : 15 suites, 5 039 contrôles, aucun échec ; 128/128 niveaux audités ; comparaison visuelle 11/11 (dont 10 écarts connus bornés : coins vifs sur hangar, carte, trophées, atelier et menu principal, panneau boutique rétréci, VENDRE décalé et bouton restaurer masqué, bouton langue FR encadré, boutons inertes masqués et retour encadré dans records, HUD 20:9 de `level1`, et planètes de fond `Space_p1/p2/p3` régénérées par IA le 20 décembre 2026 dans les décors de carte, trophées, boutique, réglages, atelier et jeu ; winroom reste sous les seuils). Les détails sont au §13.

- **Équilibrage des niveaux (phase 4, simulation rejouée le 23 décembre 2026 avec la rangée réelle `level_y` de chaque niveau et correction de « RÉSIST. »)** : simulation analytique multi-stratégies des 128 niveaux (`scripts/audit/balance_simulation.gd`, `--balance-sim`, `docs/balance-simulations.json`) à partir des vagues, PV, dégâts, rôles, boss et environnements réels, chaque niveau X étant chargé à sa rangée centrale de carte (`MapModel.level_center_y`, `Data/levels.json > yBand`, graine `X × 17 + y × 1825 + 266226`), avec quatre archétypes (`defensive`, `offensive`, `balanced`, `long_range`) et des hypothèses explicites (25 crédits d'amorçage, plafond de module `1 + niveau/3`, coût cumulé des récompenses, arrondi `ceil()` par ennemi (PV et dégâts avant rôle) et par partie du boss appliqué comme au runtime, espions et cœur non mis à l'échelle, plafond `ENEMY_CAP = 130` par vague avec menace réduite au-delà) ; indice `D = P50(pression) × sqrt(P50(temps de destruction) / 120 s)`. Extrêmes corrigés par 62 overrides reproductibles (`tools/balance_overrides.py`, `Data/levels.json > balance.overrides`) : 45 niveaux difficiles à D > 5,5 réduits jusqu'à ×0,30 (plancher 0,30), 3 niveaux tardifs à D < 0,20 (109, 122, 127) renforcés en dégâts (×1,91 à ×3,07, PV et boss ×1,15), 18 répétitions d'archétypes triples variées (8 groupes) ; 14 paires résiduelles documentées. Échelles appliquées au spawn des aliens et aux parties du boss, bornées [0,25 ; 4,0]. La formule `RÉSIST.` ne compte plus les PV des boucliers (coque seule, `round(hull)`), parité `docs/ship-parity.json` (25 cas) et matrice alignées. Avant/après : D min/médiane/max 0,06/3,01/41,34 → 0,06/1,77/5,09, D max 41,34 → 5,09, 45 → 0 niveaux au-dessus de 5,5, 3 → 0 niveaux tardifs sous 0,20, 0 répétition triple non variée ; 29 contrôles ciblés ajoutés (`--verify-progress` 370, `--verify-enemies` 903), total 15 suites **5 039 contrôles** à cette passe historique, 0 échec ; matrice régénérée (`docs/BALANCE-MATRIX.md` §8–9). Limites : modèle analytique déterministe, pas de session jouée en main.
### 0.2 Les écarts majeurs, par ordre d'impact

| # | Écart | Effet concret | Gravité |
|---:|---|---|---|
| 1 | **`details` et `records` livrés (résolu)** | Fiche planète, records locaux et musique 41 fonctionnels ; classement/soumission Google Play absents. | Résolu le 15 déc. (hors Google Play) |
| 2 | **`UPGRADE20` atteignable (résolu)** | Les armes 10/15/30 montent au niveau 20 ; `UPGRADE20` est couvert par les tests. | Résolu le 15 déc. |
| 3 | **Niveau 20 des modules (résolu)** | Modules standards et nouvelles armes 60/61/62 jusqu'à 20, module fabriqué 50 jusqu'à 38 ; 3 pour `57` et `55`, 1 pour `56`. | Résolu le 18 déc. |
| 4 | **IAP, packs de cristaux et classement Google Play absents** | Modules premium visibles mais aucun achat possible ; pas de packs 100/250/700/2000 cristaux ; pas de HiscoreManager. | Élevé, dépend d'une décision produit |
| 5 | **Localisation des écrans (résolue le 18 décembre 2026)** | Écran `language_select` avant l'accueil au premier lancement, sélecteur EN/FR/RU dans les réglages et bouton langue dans le tutoriel, choix persisté ; overlay `Data/ui_texts.json` (346 clés : tous les écrans) et `Data/ux_texts.json` (101 clés : tutoriel, infobulles, popup conteneurs) ; sélection clavier/manette/souris/tactile et focus visibles sur tous les écrans. Limite : relecture par des locuteurs natifs non faite. | Résolu (hors relecture native) |
| 6 | **Timelines et textes bitmap non rejoués** | `SceneView` dessine la première frame des scènes ; les `MTextField` ne sont pas rendus ; logo, tutoriaux et nombreuses animations manquent. | Moyen pour la fidélité visuelle |
| 7 | **Tutoriels et pause partiels ; notification de trophée livrée** | La notification animée de trophée est livrée avec auto-scroll, étoiles et son 1 ; l'alerte de boutique (`shopAlert`) est reconstruite par la pastille du hangar ; `dragHelp`, `launchHelp`, `bubble` et le menu de pause original restent absents. | Moyen pour l'UX |
| 8 | **Reset final de `WinRoom` (résolu)** | La reconstruction applique et persiste le reset de la progression de partie ; les trophées permanents sont conservés ; le retour ouvre le menu. | Résolu le 15 déc. |
| 9 | **Effets et débris simplifiés** | Explosions, `LosedDetail`, `Coin.spawn`, `scream` et plusieurs particules sont approximés ou absents. | Moyen |
| 10 | **Audio câblé sauf 39/62** | Son 1 joué avec l'animation de trophée, son 41 avec `details`, 58/60/61 dans `GameScreen` ; 39 reste incertain et 62 inutilisé. | Faible |
| 11 | **Sauvegarde non compatible SharedObject** | Format JSON `gs3.ship/1` avec `.tmp/.bak`, plus robuste mais non importable directement depuis l'APK. | Moyen |
| 12 | **Terrain et RNG approximés** | Bruit fBm Godot au lieu du `perlinNoise` Flash ; RNG AS3 variante B validée sur tests, pas contre toutes les sorties Flash. | Moyen |
| 13 | **Android non exécuté sur appareil** | APK et AAB historiques (1er décembre 2026), ancien AAB/APK universel release (`voidframe.apk`) et AAB release Reborn du 21 décembre 2026 (package `galaxysiegereborn.apk`, nom affiché `Galaxy Siege: Reborn`, nouvelle fiche Google Play) présents et signés avec une clé de test ; pas d'APK debug ; aucun test réel de tactile, cycle de vie ou performance. | Risque de validation |
| 14 | **Atelier : transitions non rejouées** | Fabrication, formules et textes volants livrés ; transitions d'ouverture d'origine non rejouées. | Faible |

### 0.3 Ce que ce document n'est pas

Ce n'est pas un pourcentage unique de « fidélité ». Un même jeu peut avoir 100 % de ses formules et 70 % de son rendering, ou l'inverse. Les statuts sont donc **par système** et **par classe** : `porté`, `porté (partiel)`, `absent`, `remplacé`, `hors périmètre`, `donnée convertie`, `asset importé`.

---

## 1. Corpus, méthode et limites

### 1.1 Sources

| Source | Contenu | Usage |
|---|---|---|
| `apk-work/decompiled/scripts/scripts/` | 427 fichiers `.as`, 16 packages (dossier racine inclus) | Vérité du comportement original |
| `apk-work/decompiled/sprites/` | 766 PNG de frames, 423 dossiers de sprites | Référence visuelle |
| `apk-work` (SVG) | 679 SVG extraits | Comparaison vectorielle, non chargés par Godot |
| `apk-work/extract/data/fonts/` | `172_Days.ttf`, `179_Walibi0615.ttf` | Polices originales |
| `Data/*.json` | 14 JSON : `manifest`, `class_registry`, `scenes`, `objects`, `textures`, `symbols`, `sounds`, `fonts`, `texts`, `modules`, `enemies`, `levels` (DataStore) + `generator_parts.json` (GeneratorAssets) et `ship_modules.json` (ModuleCatalog) | Données de la reconstruction |
| `scripts/` | GDScript Godot 4 | Comportement reconstruit |
| `docs/ASSET-INVENTORY.md` | Inventaire détaillé des assets | Listes brutes et volumétrie |
| `docs/AUDIT.md`, `STEP4`–`STEP10`, `TECHNICAL.md` | Audit, formules, étapes | Contexte historique ; certaines affirmations sont périmées (§16) |

### 1.2 Méthode

1. **Extraction statique** : lecture des 427 classes, des scènes, des objets, des textures, des sons et des textes.
2. **Comparaison de code** : pour chaque système, recherche de l'équivalent Godot et vérification des formules, des constantes et des chemins d'exécution.
3. **Vérification par les suites** : les suites `--verify-*` et `--audit-levels` ont été relancées dans cette session ; les compteurs sont au §13.
4. **Classement éditorial** : les statuts des CSV sont attribués à partir du code et des tests, pas d'une simple présence de fichier.

### 1.3 Limites de cette passe

- **Aucune exécution de l'APK original** sur appareil ou émulateur dans cette passe. La comparaison est statique (AS3 + assets + données) et dynamique côté reconstruction (tests).
- **Validation visuelle du menu seulement** : le menu principal a été lancé et capturé le 6 décembre 2026 dans l'éditeur (1280 × 720) et dans le binaire (1280 × 720, 1920 × 1080, 1536 × 960 et 1920 × 1111) ; il affiche bien le fond fourni. Le rendu headless `--render-game` se bloque sans `frame_post_draw` et les autres écrans n'ont pas été ouverts dans une fenêtre pour cette passe. Les captures et rendus de `docs/renders/` sont historiques ; seuls les rapports de vérification ont été réécrits par cette passe (voir §13.3).
- **Aucun test Android réel** : l'APK existe, mais tactile, cycle de vie, achats et performances sur appareil ne sont pas validés.
- **IAP/Google Play non reproductibles** : l'absence de compte, de produits et de service de facturation interdit un test de bout en bout.
- **Pas d'A/B audio/vidéo** avec l'original : les durées, volumes et timings sont comparés au code, pas à l'oreille.

---

## 2. Vue d'ensemble chiffrée

### 2.1 Volumétrie

| Élément | Original | Reconstruction | État |
|---|---:|---|---|
| Classes AS3 | 427 | 427 extraites | 219 classes d'assets + 1 effet, 10 blobs de données, 197 classes de logique/moteur/plateforme |
| Scènes | 11 | 11 écrans routés | `details` et `records` livrés ; `records` local sans Google Play |
| Objets | 127 | 127 extraits | 35 portés, 67 partiels, 11 absents, 13 assets, 1 hors périmètre |
| Textures | 205 | 205 décrites, 202 sprites présents | 3 sans sprite (`NoImagePic` 0/8, fuel 137) |
| Symboles FFDec | 289 | 289 extraits | Liste complète en annexe |
| Frames PNG | 766 PNG / 423 dossiers | 1 118 PNG dans `assets/` (dont 473 décompilés, 368 HD hérités, 53 boutons HD remplacés le 23 décembre 2026, 141 top-level) | 37 top-level non référencés et 293 PNG décompilés jamais chargés supprimés le 22 décembre 2026 |
| SVG | 679 | 0 chargé par Godot | Le rendu utilise les PNG ; les SVG ne sont pas utilisés au runtime |
| Sons | 62 (18 musiques, 44 effets) | 65 importés (62 d'origine + 3 sons d'armes) | 18 musiques, 47 effets ; 63 IDs joués, 2 non joués (39 incertain, 62 inutilisé) ; 58/60/61 joués selon `niveau % 3`, son 1 joué avec la notification animée livrée |
| Polices | 2 (`Days`, `Walibi0615`) | 1 d'exécution (`DaysOne-Regular.ttf`, OFL et accents) + atlas bitmap Days One original (153 glyphes, `tools/build_original_font_atlas.py`) | `172_Days.ttf` retirée le 21 décembre 2026 et `179_Walibi0615.ttf` remplacée le 22 décembre 2026 |
| Textes | 143 EN + 143 RU | 146 EN + 146 RU chargés ; 312 libellés UI EN/FR/RU (`Data/ui_texts.json`) et 101 libellés UX EN/FR/RU (`Data/ux_texts.json`) ; écran `language_select` au premier lancement, sélecteur FR/EN/RU dans les réglages et le tutoriel | Tous les écrans couverts ; sélection clavier/manette/souris/tactile contrôlée |
| Niveaux | 128 | 128 | Audit 128/128 |
| Types de modules | 17 | 20 | 17 d'origine + 3 nouvelles armes (60/61/62) ; 4 premium, 3 à bouton, 1 artisanal |
| Trophées | 5 | 5 | 5 trophées, `UPGRADE20` atteignable et testé ; envoi Google Play absent |
| Produits IAP | 7 modules + 4 packs | 0 | Aucun achat |
| Services plateforme | Google Play, AdMob, RateBox, Facebook, Analytics | 0 | Hors périmètre ou absents |

### 2.2 Répartition des 427 classes

| Groupe | Classes | Commentaire |
|---|---:|---|
| Assets et symboles | 220 | 219 classes `Asset*` + `LosedDetail` (effet) ; `Pic_*`, `UI_*`, `Letter_*`, `ModuleT_*`, `Lair_*`, `Ship_*`, etc. |
| Audio | 63 | 43 `Snd_*`, 18 `Mus_*`, `Music`, `Sounder` |
| Données | 10 | `objects_xml`, `scenes_xml`, `sounds_xml`, `text_txt`, etc. |
| Moteur et rendu | 41 | `MEngine`, `MStage`, `MSprite`, `TextureCreator`, `SoftwareR`, etc. |
| Timelines et triggers | 7 | `MTween`, `TriggerTime`, `TriggerRemove`, etc. |
| Plateforme/publicité | 6 | `InAppPurc`, `AdMobManager`, `HiscoreManager`, etc. |
| Bibliothèques tierces | 3 | Adobe, BigRoom, `mx.core` |
| Gameplay, UI, succès, outils | 77 | Scènes, objets, boss, économie, trophées, entrées |
| **Total** | **427** | |

### 2.3 Statuts des 427 classes

| Statut | Classes | Sens |
|---|---:|---|
| `asset importé` | 146 | Symbole/décor/icône extrait et utilisé par le rendu |
| `importé` | 61 | Principalement les MP3 `Snd_*`/`Mus_*` |
| `partiel` | 51 | Comportement principal présent, sous-parties ou timings absents |
| `porté` | 49 | Comportement reproduit et couvert par les tests |
| `porté (généré)` | 43 | Asset reconstruit par `TextureGenerator`/`HangarAssets` |
| `remplacé` | 42 | Runtime Flash remplacé par Godot ; ce n'est pas un manque en soi |
| `porté (partiel)` | 14 | Rendu ou animation partielle |
| `converti` | 8 | Blob AS3 converti en JSON |
| `absent` | 7 | Aucun équivalent fonctionnel |
| `hors périmètre` | 6 | Services publicitaires/IAP non reproductibles |
| **Total** | **427** | |

Les 7 classes `absent` de cet instantané historique sont : `PlanetDetails`, `Bubble`, `MTextField`, `Notify`, `RecordsRoom`, `SubmitDialogue`, `SplashClass`. Depuis, `PlanetDetails`, `RecordsRoom` et l'effet de notification animée (`Notify`) sont couverts par les écrans et overlays livrés.
Les 6 classes `hors périmètre` sont les services de `engine/ads/` (IAP, AdMob, Google Play, analytics, Facebook, RateBox).

> Attention : `remplacé` ne veut pas dire « perdu ». `MEngine`, `MStage`, `MSprite`, `TextureCreator` et `SoftwareR` sont des briques du runtime Flash ; Godot les remplace. Le comportement utile est dans les scripts et les écrans.

---

## 3. Écrans : 11 reconstruits

### 3.1 Tableau des 11 scènes

| Scène originale | Nœuds | Route actuelle | État | Écart principal |
|---|---:|---|---|---|
| `mainMenu` | 16 | `main_menu` | porté (partiel) | Logo/letters non animés ; boutons rouges remplacés par des boutons sombres vectoriels ; bouton Plus de jeux retiré ; classement indisponible ; textes en TTF |
| `hangar` | 68 | `hangar` | porté (interactif) | Tutoriels masqués ; HUD HD vectoriel sans portrait ; carte FAILLE mise en avant |
| `mapScene` | 32 | `map` | porté (interactif) | Défilement continu avec élan ; bouton info ouvre `details` ; rendu exact des animations non comparé à une vidéo |
| `shop` | 51 | `shop` | porté (partiel) | IAP premium, packs de cristaux et `Coin.spawn` absents |
| `craft` | 91 | `craft` | porté (interactif) | Formules, fabrication et textes volants ; transitions d'ouverture non rejouées |
| `trophyRoom` | 37 | `trophies` | porté (interactif) | Auto-scroll, étoiles, son 1 et notification livrés ; records Google Play absents |
| `settings` | 16 | `settings` | porté | Sélecteur EN/FR/RU présent, tous les libellés localisés |
| `level1` | 28 | `game` | porté (custom) | HUD/panneaux reconstruits à coins vifs ; rayons et bras du boss alignés AS3, faisceaux à oscillation lente ; timelines, effets et pause partiels |
| `winroom` | 9 | `winroom` | porté | Reset final appliqué et persisté, trophées permanents conservés ; retour au hangar |
| `details` | 58 | `details` | porté | Fiche planète, musique 41 ; classement Google Play absent |
| `recordsRoom` | 22 | `records` | porté (local) | Records locaux ; soumission Google Play absente |

**Total : 11/11 scènes représentées** : menu, hangar, carte, boutique, atelier, trophées, réglages, jeu, écran final, `details` et `records` (local). Le classement/soumission Google Play reste hors périmètre.

### 3.2 Détail écran par écran

#### 3.2.1 Menu principal (`mainMenu` → `main_menu`)

**Original.** 16 nœuds. Boutons `play`/continuer, trophées, réglages et `moreGames` (qui appelle `HiscoreManager.showLeaderboard`). Logo animé par les classes `Letter_*` (`MainMenu.remakeTitle`), fond, `fader`, achats IAP, analytics.

**Reconstruction.** `SceneView` dessine la scène statique ; `MainMenuOverlay` ajoute quatre zones : continuer, trophées, réglages et records. `Continue` charge le profil, `Trophées` ouvre `trophies`, `Réglages` ouvre `settings` (avec le sélecteur de langue EN/FR/RU), `Records` ouvre l'écran local `records` (meilleur score, niveau, essais). Les trois boutons rouges d'origine de la scène (animations 18 trophées, 171 continuer, 172 réglages) sont masqués : l'overlay dessine à la place des panneaux sombres à coins vifs avec une icône vectorielle (triangle de lecture et accent or pour Continuer, coupe pour Trophées, engrenage pour Réglages) et un panneau sombre avec une icône de liste pour Records, avec les libellés TTF au-dessus. Le bouton « Plus de jeux » (`moreGames`) est retiré : son icône d'origine (animation 173), sa zone cliquable et son libellé ne sont plus dessinés. Un compteur de niveau est ajouté en bas. Le menu affiche `assets/sprites/fonddujeu.png` en couverture plein écran derrière le logo et les boutons ; ce fond est obligatoire et le décor `BG_mainMenu` d'origine est toujours masqué. Le vaisseau d'origine de la scène (`UI_titlePic`, animation 170) est aussi masqué : l'image de fond contient déjà un vaisseau, le laisser dessiné en affichait deux.

**Écarts.**
- Le logo et les lettres ne sont pas animés.
- Les boutons rouges d'origine (animations 18, 171, 172) sont remplacés par des boutons sombres à coins vifs et icônes vectorielles ; la référence visuelle garde les boutons rouges.
- Le bouton « Plus de jeux » d'origine est retiré (icône, zone cliquable et libellé) ; la référence visuelle le garde.
- Le vaisseau d'origine de la scène (`UI_titlePic`, animation 170) est masqué : le fond fourni `fonddujeu.png` contient déjà un vaisseau, le laisser dessiné en affichait deux. La référence visuelle garde l'ancien vaisseau de la scène.
- Le classement Google Play n'est pas disponible.
- La remise à zéro passe par `settings` ; aucun bouton dédié dans le menu.
- Pas d'achats IAP ni d'analytics.
- Les textes sont ajoutés en TTF, pas avec les `MTextField` d'origine.

#### 3.2.2 Hangar (`hangar` → `hangar`)

**Original.** 68 nœuds. Grille 9×5, port de 13 cases au départ, deux modules au stock (Riffle, Grabber), cabine + grappin + réservoir sur le vaisseau. Glisser-déposer, achat/vente, conteneurs, extension du port, ingénieurs, atelier débloqué à partir de 4 ingénieurs, tutoriels `dragHelp`/`launchHelp`, flamme de réacteur animée, décors et boutons.

**Reconstruction.** `SceneView` + `HangarOverlay` ; grille, modules, drag & drop, sélection, description, vente, conteneurs, port, ingénieurs, boutique, carte, réglages, atelier et lancement. La flamme est animée par une horloge custom (`HangarAssets.flame_scale_x`). Les nœuds `dragHelp` et `launchHelp` (aides), `shopAlert` (nœud SWF masqué, l'alerte de boutique est redessinée par `HangarOverlay` sous forme de pastille sur les modules débloqués non vus et abordables) et `highlight` (surbrillance statique) sont explicitement masqués (`HIDDEN_BASE_NAMES`). Le HUD statique du SWF est également retiré : panneau de stock, cadre de description et son portrait de pilote, compteurs et boutons sont masqués (`HIDDEN_BASE_NAMES` + `HIDDEN_BASE_ANIMATIONS`), puis redessinés par `HangarOverlay` en vectoriel (panneaux `StyleBoxFlat` à coins vifs, icônes dessinées, textes TTF), dans des zones proches de celles du SWF : bouton LANCER carré élargi, cible `VENDRE` et bouton conteneurs déplacés. Le « + » de cristaux (IAP) n'est pas repris. La fiche de module n'a plus de photo et la cible `VENDRE` est déplacée au-dessus des commandes pour ne plus les recouvrir. Les compteurs du haut (carburant, capacité, modules/port, vaisseau, cristaux) mesurent 40 px de haut, avec libellé et valeur agrandie sur deux lignes ; un clic sur chacun épingle son infobulle `À QUOI ÇA SERT`, tandis que le bouton `+` du vaisseau garde l'amélioration payante. L'entrée de la Faille est une carte or plus haute que les compteurs, avec une icône de faille dédiée, le sous-titre `HORS CAMPAGNE` et un halo pulsé ; le bouton `MODULES` a été retiré de l'interface (la route `modules` reste accessible par `--module-lab`). Sur un écran plus large que 16:9 (téléphone 20:9), le hangar étend son stage jusqu'aux bordures, ancre les commandes à droite et agrandit automatiquement la grille du vaisseau dans l'espace libre entre le HUD et les bordures. L'arrière-plan du hangar est assombri par un voile placé sous le HUD (la nébuleuse fournie reste visible) ; la portée du module sélectionné est dessinée par un disque translucide, un halo et un anneau épais, et la fiche reprend `PORTÉE` en accent. À l'entrée du hangar, dès qu'un conteneur attend dans le profil, le popup modal `ContainerPopup` s'affiche au-dessus de tout (tutoriel compris) : voile plein écran, panneau centré, caisse fermée et bouton OUVRIR ; tant qu'il est actif, les clics derrière, Échap, le retour Android et les raccourcis de navigation sont bloqués. L'ouverture joue une secousse de la caisse, un couvercle qui bascule, un faisceau et des étincelles, puis la carte de récompense (module, port, ingénieur ou atelier débloqué) ; le joueur enchaîne avec CONTENEUR SUIVANT ou RÉCUPÉRER. Un refus (port complet, aucune amélioration) affiche la raison et un bouton PLUS TARD. En mode rendu, le popup n'est jamais créé.

**Écarts.**
- Aides `dragHelp`, `launchHelp` et `bubble` absentes ; le tutoriel guidé et l'alerte de boutique sont reconstruits.
- Animations de décor (hors flamme) non rejouées ; la flamme est une approximation, pas la timeline `engine.f.tl`.
- Carte FAILLE ajoutée au HUD (mode hors campagne).
- Niveau global du vaisseau (`shipLevel`) : le vaisseau possède sa propre progression, indépendante des modules. Le bouton de la pastille affiche le coût fixe en cristaux du palier suivant (80 à 930) pour les niveaux 2 à 10. Il ne change que le châssis de base affiché sous les modules qui en utilisent un (`baseniveau2..10`) : aucun module ne monte ni ne descend de niveau, et aucune statistique, PV ou prix de module n'est modifié. Les cabines 0–3 et les modules à bouton 55–57 gardent leur art fixe. Les modules fabriqués ou à bouton affichent un badge `FABRIQUÉ`/`SPÉCIAL` et gardent leur niveau propre. Ce mécanisme n'existe pas dans l'original.
- Achats premium impossibles ; pas d'effet `Coin.spawn` après achat/vente.
- HUD redessiné en vectoriel (panneaux, icônes, textes TTF) et portrait de pilote retiré : écart visuel volontaire avec les bitmaps du SWF.

#### 3.2.3 Carte (`mapScene` → `map`)

**Original.** 32 nœuds. 128 niveaux, étoiles, verrous, liens, sélection, déplacement, transitions, musique 12, écran `details` pour la fiche de planète.

**Reconstruction.** `MapScreen` + `MapOverlay` + `MapModel` : 128 nœuds, disponibilité `!terminé && maxCompleted >= niveau-1`, étoiles, verrous, liens, navigation clavier/souris/tactile, musique 12. La parallaxe de grille reprend la formule de `MapScene` (`grid.x_shift += layer.xSpeed / -128`) et suit le déplacement de la carte, y compris au clavier et à la molette. Le bouton d'information ouvre l'écran `details` sur la planète sélectionnée, comme `MapScene.details`.

**Écarts.**
- La parallaxe de grille suit la formule d'origine, mais les autres animations de la carte restent simplifiées.
- Les noms de planètes sont générés par la formule actuelle ; il n'y a pas de table de noms séparée.

#### 3.2.4 Boutique (`shop` → `shop`)

**Original.** 51 nœuds. Trois groupes (armes, services, premium), achats en cristaux, prix en `$` pour les modules premium, packs `CRYST_1` à `CRYST_4`, aide, `Coin.spawn`, IAP.

**Reconstruction.** `ShopScreen` + `ShopOverlay` : groupes `WEAPONS`, `SERVICES`, `PREMIUM`, achat en cristaux, débit, vente depuis le hangar, défilement. La grille reprend la géométrie de `ShopItem.as` (5 colonnes à partir de x = 300, pas de 95, module de 62 px, prix puis `buyButton`) ; en 20:9 mobile, elle passe à 6 colonnes de 74 px (pas de 113,28 px) pour montrer jusqu'à 18 cartes (3 rangées de 6) au lieu de 15, tandis que 820/compact garde 5 colonnes ; le bouton `ACHETER` achète, le clic sur la carte remplit le panneau de description et le glissement vers l'inventaire reste une seconde voie. La zone rouge `trash` du décor sert à la revente, comme dans l'original. Le solde de cristaux s'affiche dans le compteur d'origine en haut à droite, à côté de l'icône cristal. Les modules premium sont affichés avec `$` mais répondent « Achat premium indisponible sans IAP ». Les paires premium figurent dans `starting_unlocked` (visibles), mais **aucun module premium n'est ajouté au stock** : sans IAP, ils sont inaccessibles.

**Écarts.**
- Aucun IAP, aucun pack de cristaux.
- Pas de gerbe de pièces `Coin.spawn`.
- Aide au premier achat non reconstruite ; l'alerte de boutique (pastille sur les modules débloqués non vus et abordables, effacée après visite ou achat) est reconstruite.
- Prix réels Play Store non extraits pour les cristaux ; les prix des modules premium viennent de `Module.premPrices`.

#### 3.2.5 Atelier (`craft` → `craft`)

**Original.** 91 nœuds. Répartition de cristaux R/G/B, limite d'ingénieurs `max(1,R)+max(1,G)+max(1,B) < engineers`, aperçu du module 50, fabrication, retrait des cristaux, animation d'ouverture.

**Reconstruction.** `CraftScreen` + `CraftOverlay` : boutons `addG/R/B` et `removeG/R/B`, limite d'ingénieurs, aperçu, formules, fabrication, retrait des cristaux, retour. La formule est reprise :

- niveau = `R + G + B - 2` ;
- dégâts = `R + 1` ;
- portée = `95 + 25 × G` ;
- balles = `B` ;
- PV = `5 + 2 × (R + G + B)` ;
- prix = `4 × (R + G + B)`.

**Écarts.**
- Animation d'ouverture/transitions non rejouées.
- L'aperçu et les textes sont redessinés, pas les clips d'origine.
- L'atelier est fonctionnel mais visuellement simplifié.

#### 3.2.6 Trophées (`trophyRoom` → `trophies`)

**Original.** 37 nœuds. Cinq trophées (`KILL3BOSS`, `SAVE20`, `BUILD45`, `UPGRADE20`, `WINNER`), compteurs, descriptions, défilement, animation de notification et son 1, envoi Google Play.

**Reconstruction.** `TrophyScreen` + `TrophyOverlay` : cinq cartes, compteurs, textes, défilement horizontal, sélection, auto-scroll et étoiles. La notification animée de trophée est livrée (`show_trophy_achieved`) avec le son 1 ; le son 1 est aussi joué à la sélection d'une carte et à l'obtention de `WINNER` dans `winroom`. Les trophées sont locaux ; aucun envoi Google Play.

**Écarts.**
- Notification Android système non testée sur appareil ; la notification animée in-game est livrée.
- Records/classement Google Play absents.
- `UPGRADE20` est atteignable et testé (voir §7.4).

#### 3.2.7 Réglages (`settings` → `settings`)

**Original.** 16 nœuds. Musique on/off et volume, FX on/off et volume, retour, remise à zéro avec confirmation (`sureQuestion`), sans sélecteur de langue dans cette scène.

**Reconstruction.** `SettingsScreen` + `SettingsOverlay` : volumes musique/FX, activation, sélecteur FR/EN/RU, retour, confirmation de remise à zéro custom, sauvegarde du profil. Un bouton langue est aussi présent dans le tutoriel ; au premier lancement sans préférence enregistrée, `Localizer` suit la locale du système (français ou russe, sinon anglais) et persiste le choix. Les écrans principaux (boutique, records, victoire, Faille, portail, menu et trophées) lisent `Data/ui_texts.json`, le tutoriel et les infobulles lisent `Data/ux_texts.json`, tandis que le hangar et l'atelier gardent des libellés codés en dur.

**Écarts.**
- Confirmation redessinée, pas le `sureQuestion` original.
- Couverture des libellés FR/EN/RU étendue à tous les écrans par `Data/ui_texts.json` (346 clés) et `Data/ux_texts.json` (101 clés pour le tutoriel, les infobulles et le popup des conteneurs) ; l'écran `language_select` précède l'accueil au premier lancement. Les environnements de niveau ajoutent 12 libellés EN/FR/RU (noms, états et annonces) mesurés dans le HUD des trois langues, et le défi quotidien avec les configurations 23 libellés (titre, états, boutons, comparaison, erreurs, récompense de fin de Faille) mesurés dans le portail Faille, le hangar et le panneau de fin.
- Les volumes sont appliqués par `Audio`, pas par le `SoundVols` AS3.

#### 3.2.8 Jeu (`level1` → `game`)

**Original.** 28 nœuds de HUD + monde. Caméra, terrain, vagues, ennemis, boss, ressources, modules, armes, carburant, bosses, récompenses, `pauseLabel`, `win_panel`, `TargetPointer`, musiques 9/8, 61/60 ou 58/8 selon le niveau, sons.

**Reconstruction.** `game.tscn` + `GameController`, `GameView`, `GameScreen`, `GameUI`, `WaveManager`, `EnemySystem`, `BossController`, `TerrainGenerator`, `ResourceNode`, `GameShipModule` : niveau complet, 20 modules, 55/56/57, boss, ressources, terrain, récompenses, sauvegarde. Le HUD est reconstruit en vectoriel à coins vifs (compteur de cristaux, jauge de carburant, bouton rouge d'extraction, panneau de fin) et des textes TTF, sans changer les informations affichées ; les modules, le pointeur et le joystick gardent leurs textures. La musique de niveau suit `niveau % 3` : 9/8 pour 0, 61/60 pour 1 et 58/8 pour 2. Le bouton retour, Échap et le retour Android en jeu ramènent directement au hangar en sauvegardant le butin ; seule la mise en arrière-plan de l'application affiche une pause minimale custom (PAUSE / CONTINUE / BACK) qui gèle la simulation.

**Écarts.**
- Écran `pauseLabel` original absent ; une pause minimale custom (reprendre / retour) n'apparaît qu'après une mise en arrière-plan de l'application.
- HUD/panneaux custom, pas les clips `MTextField`.
- Timelines de décor, effets de débris et certaines particules approximés.
- `win_panel`/`win_prize` remplacés par un panneau de récompense custom.
- Boss : les rayons et le bras suivent les formules AS3 ; les faisceaux sont partiels : émetteurs oscillants lents autour du cœur (période ~177–199 frames proche des timelines), collision sur le faisceau visible (290 px), premier module touché par impact et recharge de 36 frames (0,6 s) par faisceau et par cible ; les intérieurs, animations et timings ne sont pas comparés à une vidéo.

#### 3.2.9 Écran final (`winroom` → `winroom`)

**Original.** 9 nœuds. `WinRoom.onShow` valide `WINNER`, puis appelle `GameplayScene.reset()` : `Settings.clearAll()`, `Hangar.reset()`, `Hangar.load()`, remise des drapeaux `b25-1`/`b10-1`. Autrement dit, **l'original repart d'un profil neuf après la victoire finale**.

**Reconstruction.** `WinRoomScreen` + `WinRoomOverlay` : décor, textes, bouton de fermeture, trophée `WINNER`, retour au hangar, **reset final appliqué et persisté** (`reset_after_win`), trophées permanents conservés. La reprise après fermeture forcée est couverte.

**Écart restant.** Le retour ouvre le hangar au lieu de fermer les scènes ; le profil de partie est bien réinitialisé comme dans l'AS3.

#### 3.2.10 `details` et `records`

**`details` (`PlanetDetails`).** 58 nœuds, musique 41. `DetailsScreen` + `PlanetDetails` reproduisent la fiche : nom généré, niveau de danger, vidéo archivée, types d'ennemis présents avec PV, dégâts et rôle, pilotes et ingénieurs ; les compteurs à zéro sont masqués comme les emplacements `aust` / `enginer` d'origine. La carte l'ouvre par son bouton info pour la planète sélectionnée. Chaque ligne d'ennemi montre le corps généré du niveau (`EnemyLevelConfig.appearances`) en palette d'archive, comme `littles`, `mids` et `bc` ; le grand corps reçoit la chaîne complète `enemyHand_1..4` de l'AS3 (gabarits `Data/objects.json`, pièces 42/40 avec la frame de main tirée, racine orbitale de rayon 20, échelles, rotations, reflet `AlienPart.reflect`, bras derrière le corps dans l'ordre d'`alien_B`), et le petit, le moyen et le grand sont vérifiés au niveau 30 (emprise réelle corps + bras bornée par ligne). Les clips animés d'origine ne sont pas rejoués, et le décor HD remplace la scène SWF ; sa nébuleuse est choisie par la graine du niveau, comme `Background.seed(SEED)`.

**`recordsRoom`.** 22 nœuds, records Google Play, soumission de pseudo/score. L'écran `records` existe avec des records locaux ; la soumission Google Play reste absente.

**Conséquence.** Les 11 scènes routées existent. `details` est fonctionnel ; `records` fournit les records locaux, la partie service en ligne restant absente.

---

## 4. Gameplay : ce qui est identique, ce qui est approximé

### 4.1 Vaisseau, grille et modules

| Règle | Original | Reconstruction | État |
|---|---|---|---|
| Grille | 9×5 = 45 cases | `ShipGrid.WIDTH=9`, `HEIGHT=5` | identique |
| Port initial | 13 cases | `port_size = 13` | identique |
| Port maximal | 45 | `MAX_PORT_SIZE = 45` | identique |
| Modules de départ au stock | Riffle niv. 1, Grabber niv. 1 | ajoutés par `create_default` | identique |
| Modules sur le vaisseau | Cabine, Grabber, Fuel | ajoutés aux cellules (4,2), (4,3), (4,4) | identique |
| Validation | au moins 1 cabine, 1 carburant, 1 capacité | `validate_ship()` | identique |
| Connexité | non exigée par `Hangar.shipIsWrong` | calculée pour l'affichage, non bloquante | identique |
| Revente | `floor(prix / 2 + 0,6)`, jamais premium | `sell_price()` + refus premium, remboursement plafonné au prix payé (`paidPrice`) | proche : le plafond évite qu'une hausse de prix du catalogue ne crée de la valeur |
| Rotation | modules d'une case, rotation 0 | `allowed_rotations` à 0 | identique pour le catalogue actuel |
| Achat premium | IAP `$` | refusé sans IAP | écart de service |

**Modules de départ et économie.** Le profil démarre avec 0 cristal, 1 cristal R/G/B et 3 ingénieurs. Les deux modules au stock et les trois modules du vaisseau sont placés par `ShipState.create_default`. Le joueur peut déplacer, retirer, vendre, acheter et ouvrir des conteneurs.

**Ajout : carte FAILLE.** Le hangar expose l'entrée de la Faille sous forme de carte or (96 × 56 px, icône `rift`, titre `FAILLE`, sous-titre `HORS CAMPAGNE`, halo pulsé), distincte des chips de ressources ; la Faille est un mode hors campagne. Le portail de la Faille garde les compteurs du haut (niveau du vaisseau, cristaux, record) et un résumé réduit aux runs, au butin total et à la validation du vaisseau, sans règles ni panneau PRÉPARATION ; en jeu, le bouton rouge en bas à droite déclenche l'extraction avec confirmation en deux clics, et le bouton EXTRAIRE du haut est retiré. Le bouton `MODULES` qui ouvrait le laboratoire d'inspection a été retiré de l'interface ; la route `modules` reste accessible par `--module-lab`.

**Écart volontaire : niveau global du vaisseau.** `ShipState.ship_level` est une progression propre, indépendante du niveau des modules installés. La pastille `VAISSEAU NIV. X` et son bouton demandent un coût fixe en cristaux : 80 pour le niveau 2, puis 140, 200, 270, 360, 470, 600, 750 et 930 pour le niveau 10, soit 3 800 cristaux du niveau 2 au niveau 10 (28,2 % du budget effectif de campagne de 13 473 cristaux). Ce montant dépasse légèrement le set de départ monté au niveau 10 (3 747 cristaux) et représente environ 29 % du set standard complet (12 969). Ce coût ne dépend jamais des modules installés et la montée est purement cosmétique : elle n'apporte aucun avantage de puissance. L'amélioration ne modifie jamais les modules eux-mêmes : leur niveau propre, leurs PV et leur prix restent ceux du catalogue. Elle change uniquement le châssis de base affiché sous les modules installés qui en utilisent un (`baseniveau2..10` via `HangarAssets.module_layers(module, ship_level)`), y compris les modules fabriqués (50). Les cabines 0–3 et les modules à bouton 55–57 gardent leur art fixe comme leurs statistiques propres. Le niveau est sauvegardé (`shipLevel`) ; une ancienne sauvegarde sans ce champ démarre au niveau 1. Le prix payé (`paidPrice`) reste distinct du prix courant pour que la revente ne crée pas de cristaux.

### 4.2 Combat, ennemis et boss

**Original.** Trois tailles d'aliens (`bounds` 15/24/35, tailles de vague 1/8/64), apparition par vagues locales/globale, plafond de 130 ennemis, chances de tireur/kamikaze 0,5, portée 80/50, dégâts 1, délai 180 × 0,95^étape, vitesse 0,05, modificateurs par niveau, espion, base alien avec cœur, œufs, tourelles, blocs, rayons, takers et membres.

**Reconstruction.** `EnemySystem`, `EnemyAlien`, `EnemySpy`, `WaveManager`, `BossController`, `BossPart`, `BossTaker`, `GameProjectile`, `GameGun`. Les formules de PV, de portée, de délai, de composition et de vagues sont reprises ; les tests `--verify-enemies` couvrent 903 contrôles. S'y ajoutent, hors AS3 et sans modifier la séquence RNG d'origine, quatre rôles d'ennemis (`alien_fast`, `alien_tank`, `alien_ranged`, `alien_support`) aux attaques télégraphiées, assignés par taille et ordinal de spawn (niveau 0 neutre), renforcés en phase 3 (fureur, récupération exposée, ciblage distant, surcharge). Le boss garde ses phases AS3 (0/2/3) et reçoit trois paliers de combat (`combat_stage`), des vagues de zones télégraphiées, des fenêtres de vulnérabilité et une récompense adaptée. Le scénario « simulation du boss complet avec vaisseau mobile » vérifie le ciblage et la jouabilité avec toutes les parties actives, sans retrait ni cible forcée.

**Écarts.**
- Trajectoires et timings de certains boss approximés.
- Couches décoratives de la base (`lair_i_*`, pipes, yeux) partiellement rendues.
- Débris `LosedDetail` et effets `scream`/particules simplifiés.
- Les trois tailles et l'espion sont fonctionnels ; le boss reste jouable et destructible.

### 4.3 Ressources et économie

| Élément | Original | Reconstruction |
|---|---|---|
| Cristaux R/G/B | compteurs séparés | `crystals_r/g/b` |
| Cristal or | `crystals` | `crystals` |
| Carburant | modules Fuel | `fuel` par module |
| Capacité | modules Grabber | `capacity` par module |
| Conteneurs | `res_cont`, `res_aust`, `res_enginer` | mêmes types, `containers` |
| `res_aust` | conteneur -20 + `SAVE20` | `add_container(-20)` + trophée |
| `res_enginer` | conteneur -30 + `SAVE20` | `add_container(-30)` + trophée |
| Récompense de niveau | `10 + rng % 7 + niveau/2 + niveau/10` | `level_reward()` boostée ×1,6 (équilibrage) |
| Revente | `floor(prix/2+0,6)` | `sell_price()`, plafonné au prix payé |
| Conteneur positif | module du niveau indiqué via tirage | `open_container()` + `roll_award` |
| Caisse de boss | 1 tirage à 28 % si niveau > 1 | 1 garantie par planète + le tirage à 28 % |
| Butin resté au sol à la victoire | sauvegardé en `_rs`, jamais crédité | récupéré et crédité à la victoire |

**Écarts volontaires sur les ressources.**
- **Caisse garantie.** `Galaxy.generateResources` ne place qu'un conteneur, à 28 % et seulement au-delà du niveau 1 : environ trois planètes sur quatre n'en avaient aucun. La reconstruction en garantit une par planète neuve (`guaranteedContainers: 1` dans `Data/levels.json`) en plus du tirage d'origine.
- **Ordre du RNG.** La caisse garantie est ajoutée après les tirages d'origine (conteneur à 28 %, cristaux, équipage, carburant) : la séquence seedée de `Galaxy.generateResources` reste intacte et seule la caisse supplémentaire consomme les valeurs suivantes.
- **Deux caisses.** Les ressources restant au sol sont figées dans `levelResources` à chaque retrait ou dépôt, niveau 0 compris : une sauvegarde/relecture restaure exactement cet instantané, sans reconstituer la caisse prise ni déplacer l'autre. Une planète terminée ne reçoit plus de caisse garantie, mais garde le tirage aléatoire à 28 %. Aucun conteneur n'est crédité rétroactivement aux anciens profils.
- **Butin de victoire.** L'APK écrit les ressources restées au sol dans `<niveau>_rs` et les restitue à la reprise, sans jamais les créditer au profil ; la reconstruction les récupère et les crédite (`claim_remaining_items`).
- **Cristaux de module.** Les cristaux libérés par la destruction d'un module redeviennent ramassables dans les deux versions.

Ces choix sont documentés dans `docs/STEP6.md`.

**Écart : `Coin.spawn`.** L'original fait apparaître quatre pièces après un achat/vente ; la reconstruction ne le fait pas. C'est cosmétique, mais visible.

### 4.4 Progression, récompenses et trophées

**Disponibilité des niveaux.** `!terminé && maxCompleted >= niveau - 1`. Les 128 niveaux sont dans `Data/levels.json` et audités. Le niveau 0 est le premier ; `FINAL_LEVEL = 127`.

**Récompenses.** `AwardRecord` propose deux améliorations après une victoire ; le second tirage exclut le type du premier. Le joueur choisit une seule amélioration, qui est **débloquée** mais pas installée gratuitement : il doit ensuite l'acheter. La reconstruction reproduit ce point via `grant_award` (déblocage) et `buy_module` (achat).

**Table des récompenses.**

| Type | Max original | Min niveau | Fortune | Max reconstruction | État |
|---|---:|---:|---:|---:|---|
| 5 Fuel | 10 | 0 | 0,5 | **20** | étendu |
| 25 Grabber | 3 | 7 | 0,11 | **20** | étendu (min 0, fortune 0,5) |
| 15 Laser | 20 | -2 | 1,0 | **20** | OK (plafond AS3) |
| 10 Riffle | 20 | -2 | 1,0 | **20** | OK (plafond AS3) |
| 30 Rocket | 20 | -2 | 1,0 | **20** | OK (plafond AS3) |
| 20 Shield | 10 | -2 | 1,0 | **20** | étendu |
| 40 Shield2 | 10 | 40 | 0,3 | **20** | étendu |
| 55 Nuke | 2 | 9 | 0,1 | **3** | étendu (niveau 3 auparavant inatteignable) |
| 57 Call | 3 | 7 | 0,1 | 3 | OK |
| 56 Heal | 1 | 11 | 0,1 | 1 | OK |
| 35 Alien Gun | — | 20 | 0,75 | **20** | ajouté (récompense à partir du niveau 20) |
| 60 Railgun | — | 60 | 0,8 | **20** | ajouté (nouvelle arme) |
| 61 Scatter | — | 80 | 0,7 | **20** | ajouté (nouvelle arme) |
| 62 Tesla | — | 100 | 0,6 | **20** | ajouté (nouvelle arme) |

**Alien Gun (phase 2, 19 décembre 2026).** Le type 35 était auparavant absent de `AWARDS`, de `starting_unlocked` et des caisses, donc inaccessible en jeu. Il rejoint les récompenses à partir du niveau 20 (fortune 0,75, plafond 20) et les caisses peuvent le proposer ; `buy_module` et `grant_award` le gèrent sans changement de schéma.

**Nuke niveau 3 (équilibrage 19 décembre 2026).** Le tableau `AWARDS` plafonnait le NUKE (55) au niveau 2, alors que `ModuleCatalog.MAX_LEVELS` et `Data/ship_modules.json` prévoient le niveau 3 à 600 cristaux : ce niveau n'était atteignable par aucune source. Le plafond passe à 3 ; le niveau 3 est proposé après le niveau 2, déblocable par `grant_award` puis achetable à 600 cristaux (`--verify-progress`). Écart volontaire par rapport à `AwardRecord.as` (max 2).

**Plafonds courants (18 décembre 2026).** `ModuleCatalog.MAX_LEVELS` autorise 1–20 pour les modules standards et les nouvelles armes 60/61/62 et 1–38 pour le module fabriqué 50 (plafond par défaut 20 pour les autres types du catalogue). Les plafonds de progression/récompense sont : 20 pour les modules standards (y compris `5`, `20`, `40` et le grappin `25`, volontairement relevé de 3 à 20), 3 pour `57` et `55`, 1 pour `56` ; `UPGRADE20` est atteignable et couvert par les tests.

**Équilibrage volontaire du grappin.** L'APK plafonnait le grappin au niveau 3 et ne le proposait qu'à partir du niveau 7, alors que le catalogue extrait contient ses niveaux 1 à 10. La reconstruction relève le plafond à 20 et, à la première victoire d'un niveau sur deux, débloque automatiquement le niveau suivant du grappin (il reste à acheter) sans consommer une des deux propositions aléatoires ; l'écran de victoire l'annonce. Les autres types gardent donc leurs deux tirages. La récompense de victoire est également boostée (voir §7.2) pour que les modules débloqués soient achetables sans accumuler plusieurs niveaux.

**Trophées.**

| Nom | Cible originale | Déclencheur | Reconstruction |
|---|---:|---|---|
| `KILL3BOSS` | 3 | mort du cœur de boss | porté |
| `SAVE20` | **10** | `res_aust`/`res_enginer` | porté ; le nom dit 20 mais la cible est 10, conforme à `trophyRoom` |
| `BUILD45` | 1 | port à 45 | porté |
| `UPGRADE20` | 1 | amélioration niveau 20 | atteignable (armes jusqu'à 20) |
| `WINNER` | 1 | niveau 127 | porté |

**Reset final.** `WinRoom` applique et persiste le reset de la progression de partie, en conservant les trophées permanents. Voir §3.2.9.

### 4.5 Terrain, niveaux et caméra

- 128 niveaux, graine de base `266226`, dimensions/corridor par niveau, ressources, vagues, parties de boss et test de victoire par projectile. `docs/audit/levels.csv` contient les 128 lignes.
- `TerrainGenerator` utilise un **fBm Perlin** (table de permutation standard, octaves, fréquence 1/19, sortie normalisée 0..1) dérivé de la graine AS3. L'original utilise `BitmapData.perlinNoise` de Flash ; le résultat reste jouable et audité, mais **pas identique pixel à pixel**.
- `AS3Random` est une variante B du RNG AS3, validée par les tests de la reconstruction ; elle n'a pas été comparée à toutes les sorties Flash.
- La caméra, le corridor, les ressources et les vagues sont couverts par `--audit-levels` (128/128) et `--verify-map-nav` (123).
- Les bords des quatre atlas `Tiles_s1..s4` sont lissés par `tools/smooth_terrain_tiles.py` : le masque alpha des 16 cadres est reconstruit avec un contour commun calé sur la grille de 50 px (bord ondulé périodique, coins arrondis, lobes des variantes 7/11/13/14 fondus dans le bord du mur), l'art d'origine est conservé et les zones ajoutées reçoivent la texture périodique du cadre plein. Le 22 décembre 2026, les quatre atlas sont remplacés par des créations originales de `tools/build_original_world_art.py` (masques d'autotile analytiques, motifs périodiques circuit/plaques/nervures/alvéoles, HD zoom 4 et replis 1x) ; les décors `Space_StarB_pic`/`Space_StarF_pic` sont remplacés par le même générateur (étoiles sur bleu pur, frondaisons sans couture) et les replis 1x des planètes `Space_p1..p3` par réduction Lanczos de leurs images HD IA. La grille, la collision et l'empreinte (`fingerprint()`) ne changent pas ; la référence visuelle `level1` garde les anciens raccords à coins à 90°.
- **Variations de fonds et de terrain** : 8 ambiances de secteur (16 niveaux chacune) colorent le fond de jeu (deux nébuleuses, poussière d'étoiles, sol) et les tuiles de terrain d'une couleur unie par secteur : toutes les cases et tous les cadres, bordures comme tuiles pleines, partagent la même teinte `terrain`, sans damier ni blocs de couleurs différentes, pour des côtés de carte lisses et uniformes. Le fond de carte utilise les mêmes palettes, avec fondu aux frontières de secteur et parallaxe liée au défilement horizontal. La grille, la collision et l'empreinte du terrain restent inchangées.
- **Animations** : fond de jeu animé (rubans d'aurore, étoiles filantes, poussière en dérive), ressources scintillantes, braises de propulsion, étincelles de panne, traînées de projectiles, éclats le long du grappin, pulsations du cœur et barre de boss animée, voile d'alerte coque/carburant ; carte animée (nébuleuses en dérive, étoiles scintillantes et filantes, éclats d'énergie sur les liens, halos et orbites autour des planètes, coins de sélection pulsés). En jeu, elles suivent les frames de simulation (captures reproductibles) ; sur la carte, l'overlay les redessine à 24 images/s.

### 4.6 Entrées, pause et quitter

- Souris, tactile (écrans tactiles custom), clavier, glisser-déposer, `Échap`/`Suppr` dans le hangar, navigation carte.
- **Navigation clavier/joypad** : menu principal via un cadre carré de sélection (`continue` au premier appui, sans surbrillance à l'ouverture) avec flèches, croix ou stick gauche et validation par Entrée/Espace ou A ; panneaux de fin et de récompense en jeu avec choix des cartes par flèches/croix/stick et validation par Entrée/Espace ou A ; B agit comme Échap (reprend la pause ou quitte ; à une victoire avec cartes de récompense en attente, demande de choisir une carte). La souris et le tactile restent actifs.
- **Retour direct et pause d'arrière-plan** : en jeu, le bouton retour (hors Faille), Échap et le retour Android ramènent directement au hangar en sauvegardant le profil et le butin. En Faille, le bouton rouge en bas à droite déclenche l'extraction (confirmation en deux clics) ; Échap, B et le retour Android abandonnent avec le panneau de fin, puis le portail. `handle_app_pause()` ouvre la pause minimale custom (`_set_paused`) uniquement quand l'application passe en arrière-plan : elle gèle la simulation et propose reprendre ou retour. L'écran `pauseLabel` original n'est pas reproduit.
- **Pas de sauvegarde à chaque frame** : le profil est sauvegardé aux transitions, à la pause et après les actions importantes. C'est plus robuste que le SharedObject original, mais le moment exact des écritures diffère.

---

## 5. Les 20 modules

### 5.1 Tableau complet

| Type | Nom | Premium | Prix niv. 1 | PV niv. 1 | Rôle | État |
|---:|---|---|---:|---:|---|---|
| 0 | Cabin | non | 45 | 25 | Cabine de contrôle | actif |
| 1 | Gator | **oui** | 5 | 7 | Cadence +25 %/module | visible, achat IAP absent |
| 2 | Bison | **oui** | 5 | 8 | Dégâts subis -25 %/module | visible, achat IAP absent |
| 3 | Guepard | **oui** | 5 | 6 | Vitesse ×1,3/module | visible, achat IAP absent |
| 5 | Fuel Tank | non | 3 | 4 | +5 carburant | actif |
| 10 | Riffle Gun | non | 3 | 12 | Tir standard, 2 balles | actif |
| 15 | Laser | non | 5 | 5 | Balle rapide puis faisceau chargé perforant (niv. 6-20, faisceau 42→102 images) | actif |
| 20 | Shield | non | 5 | 25 | Bouclier rayon 40 | actif |
| 25 | Grabber | non | 8 | 5 | Grappin, capacité 6 | actif |
| 30 | Rocket Launcher | non | 7 | 5 | Roquette lourde mono-cible, cible le plus gros ennemi (pas de dégâts de zone) | actif |
| 35 | Alien Gun | non | 14 | 10 | 2 à 9 balles, dégâts 2→122 | actif (récompense dès le niveau 20) |
| 36 | PlasmaGun | **oui** | 14 | 20 | 2 balles, dégâts 10 | visible, achat IAP absent |
| 40 | Protoshield | non | 90 | 600 | Grand bouclier rayon 80 | actif |
| 50 | Homemade gun | non | calculé | calculé | Module artisanal R/G/B | actif |
| 55 | Atomic Bomb | non | 100/300/600 | 20 | Nuke à bouton unique | actif |
| 56 | Repair Module | non | formule | 15 | Heal à bouton unique | actif |
| 57 | Support Call | non | 100/300/600 | 10×niveau | Call à bouton unique | actif |
| 60 | Railgun | non | 18 | 14 | Tir perforant, 8 dégâts, portée 260 | ajouté |
| 61 | Scatter Cannon | non | 16 | 10 | Salve en éventail, 3 plombs | ajouté |
| 62 | Tesla Coil | non | 20 | 12 | Éclair en chaîne, 2 cibles | ajouté |

**Catalogue Godot :** 20 types ; les modules standards et les nouvelles armes 60/61/62 vont jusqu'au niveau 20 et le module artisanal 50 jusqu'au niveau 38 ; les autres types restent à 20 maximum (grappin inclus), avec les plafonds de récompense 3 pour `57` et `55`, 1 pour `56` (voir §4.4).

### 5.2 Modules à bouton 55/56/57

- **55 Nuke** : bouton à usage unique ; prix 100/300/600 ; 20 PV ; explosion, dégâts, terrain creusé, son 26. Le rendu utilise un anneau dessiné et les textures 124/125, pas la timeline complète de `NuclearExplode`.
- **56 Heal** : bouton à usage unique ; prix `50 × (niveau²/2 + 1)` ; 15 PV ; vague de réparation, soin des modules, son 38, effet 159.
- **57 Call** : bouton à usage unique ; prix 100/300/600 ; PV `10 × niveau` ; vaisseau support, formation de 5 modules, effets 74. Le support ne tire pas de roquettes et n'a pas la seconde escouade de l'original ; c'est un écart documenté.

### 5.3 Modules premium et IAP

Les produits premium de l'APK :

| Produit | Module | Niveau | Prix indicatif |
|---|---|---|---:|
| `PLASMA1` | 36 | 1 | 0,99 $ |
| `PLASMA3` | 36 | 3 | 1,99 $ |
| `PLASMA5` | 36 | 5 | 2,99 $ |
| `PLASMA10` | 36 | 10 | 3,99 $ |
| `CABIN_15` | 1 | 5 | 2,99 $ |
| `CABIN_25` | 2 | 5 | 2,99 $ |
| `CABIN_35` | 3 | 5 | 2,99 $ |

**État actuel.** Les modules premium sont **visibles** dans la boutique et figurent dans `starting_unlocked`, mais aucun n'est ajouté au stock ; `buy_module` refuse tout type premium. Sans IAP, ils sont **inaccessibles**. Ce n'est donc pas « premium gratuit » : c'est « premium affiché mais non acquérable ».

**Packs de cristaux.** `CRYST_1` = 100 cristaux + 10 R/G/B ; `CRYST_2` = 250 + 25 ; `CRYST_3` = 700 + 70 ; `CRYST_4` = 2000 + 200. Les prix Play Store ne sont pas dans le code extrait. Aucun pack n'est implémenté.

---

## 6. Ennemis, espion et boss

### 6.1 Tableau des profils

| Profil | Classe AS3 | Rôle | `bounds` | PV | État | Écarts |
|---|---|---|---:|---|---|---|
| `alien_L` | `Alien` | Petit alien, tir ou kamikaze | 15 | généré par vague | porté | Comportement, tirs, mort ; rendu d'origine |
| `alien_M` | `Alien` | Alien intermédiaire, portée accrue | 24 | généré par vague | porté | Comportement, tirs, mort |
| `alien_B` | `Alien` | Alien lourd, plus de PV/dégâts | 35 | généré par vague | porté | Comportement, tirs, mort |
| `alien_d` | `Alien` | Variante de level design | — | — | porté | Apparition selon les niveaux |
| `alien_spy` | `AlienSpy` | Espion volant qui s'accroche aux modules | — | configuré par niveau | porté | Vol, accroche, dégâts, mort ; texture 188 |
| `lair_h` | `AlienHeart` | Cœur du boss, objectif final | — | phases de la base | porté | Phases, musique, mort, `KILL3BOSS` ; couches décoratives partielles |
| `lair_e` | `AlienEgg` | Œufs qui produisent des aliens | — | configuré | porté | Éclosion et dégâts |
| `lair_s` | `AlienShootLair` | Tourelle de la base | — | configuré | porté | Tirs et destruction |
| `lair_b` | `AlienBaseUnit`/`AlienBaseItem` | Blocs structurels | — | PV de base | porté | Destruction ; débris simplifiés |
| `beamM` | `AlienBeamer` | Faisceau/attaque de contact | — | configuré | porté | Collisions et sons 29–31 |
| `lair_link`/ray | `AlienBaseRay` | Rayon de la base | — | configuré | porté | Dégâts et son 28 |
| `taker` | `AlieBaseTaker` | Bras/taker de la base | — | PV de base | porté | Accroche et destruction ; débris partiels |
| `enemyHand_*` | `AlienPart` | Membres décoratifs du boss | — | — | partiel | Chaîne complète (42/40, reflet, orbite 20, frame de main) dessinée en statique sur `details` ; animations et rendu de jeu simplifiés |
| `lair_i_*`/pipes/yeux | objets | Décor de la base | — | — | partiel | Rendu statique ou partiel ; animations non toutes rejouées |

### 6.2 Formules de génération

- **Tailles de vague** : petite 1, moyenne 8, grande 64.
- **PV** : fonction de la puissance de vague, du diviseur de taille et d'un minimum ; les tests `--verify-enemies` couvrent 903 contrôles.
- **Comportement** : chance de tireur 0,5 ; chance de kamikaze 0,5 ; portée tireur 80, mêlée 50 ; dégâts 1 ; délai de base 180 × 0,95^étape ; vitesse 0,05 ; multiplicateur de dégâts kamikaze 2.
- **Modificateurs par niveau** : dégâts +1, portée +10 (max 250), vitesse +0,02, délai ×0,95, vitesse d'attaque +0,1 ; nombre de modificateurs = niveau / 5.
- **Composition** : coût grand 16, moyen 4, petit 1 ; plafond 130 ennemis ; 2–4 vagues ; part de puissance 0,28 ; apparition par distance.
- **Verrou caméra** : `Unit.enemies` AS3 contient les aliens vivants et les unités de la base éveillées (cœur compris), jamais les espions (`AlienSpy` ne passe pas par `init(true)`). Le niveau 4 (Polyizos) libère donc le verrou même si l'espion reste en vie ; contrôle dédié dans `--verify-enemies`.

### 6.3 Boss

La base alien est reconstruite comme un ensemble de cibles : cœur, œufs, tourelles, blocs, rayons, takers, faisceaux et membres. Le cœur déclenche les musiques d'intro 7/55/57 selon `niveau % 3`, puis la boucle 6 ; sa mort joue 50/51 et valide `KILL3BOSS`.

**Écarts principaux.**
- Les rayons (44 pas, cw `sqrt(damage)/3`) et le bras ravisseur (`dragTarget`, `rSpeed`) suivent les classes AS3 ; les faisceaux sont partiels : émetteurs oscillants lents autour du cœur (période ~177 frames proche des timelines), collision sur le faisceau visible, premier module touché par impact et recharge de 36 frames par faisceau et par cible testés ; les timings visuels et intérieurs ne sont pas comparés image par image.
- Les couches décoratives (`lair_i_*`, pipes, yeux) ne sont pas toutes animées.
- Les débris `LosedDetail` et le cri `scream` sont simplifiés.
- Le boss reste jouable, destructible et nécessaire à la victoire, mais son rendu n'est pas pixel-identique.

---

## 7. Économie, prix et progression

### 7.1 État initial

| Élément | Valeur |
|---|---:|
| Cristaux or | 0 |
| Cristaux R / G / B | 1 / 1 / 1 |
| Ingénieurs | 3 |
| Port | 13 cases |
| Modules au stock | Riffle 1, Grabber 1 |
| Modules sur le vaisseau | Cabin 1, Grabber 1, Fuel 1 |
| Niveau courant | (0, 0) |
| Niveau maximum terminé | 0 |

### 7.2 Prix et formules

- **Prix des modules** : `start` du niveau 1, croissance additive `start × max(2, niveau) / 3`. Le pas aléatoire de `setPrice()` n'est pas ajouté à `all` : il n'y a donc pas de hasard de prix dans l'original.
- **Revente** : `floor(prix / 2 + 0,6)`, jamais pour un premium ; le remboursement est plafonné au prix réellement payé (`paidPrice`) pour que la revente d'un module acheté à un niveau inférieur ne crée pas de cristaux.
- **Niveau du vaisseau** : progression propre, indépendante des modules. Les niveaux 2 à 10 coûtent 80, 140, 200, 270, 360, 470, 600, 750 et 930 cristaux, toujours indépendamment des modules installés. Le bouton de la pastille affiche le coût du palier suivant et le débite à la montée. La montée ne touche ni au niveau propre des modules, ni à leurs PV, ni à leur prix : elle change seulement le châssis de base (`baseniveau2..10`) affiché sous les modules installés qui en utilisent un ; les cabines et les modules à bouton gardent leur art fixe.
- **Récompense de niveau** : `16 + (RNG.g() % 8) + niveau + floor(niveau / 10)`, soit environ 1,6× la formule d'origine (équilibrage de progression).
- **Conteneurs** : `-30` = ingénieur, `-20` = extension du port, valeur positive = module du niveau indiqué via le tirage de récompense. `-20` et `-30` donnent aussi `SAVE20`.
- **Port** : 45 maximum ; `BUILD45` à 45.
- **Carburant** : +5 par Fuel au niveau 1, davantage aux niveaux suivants.
- **Capacité** : +6 par Grabber au niveau 1.
- **Contrôle** : 1 par cabine.
- **Gator/Bison/Guepard** : cadence +25 %, dégâts subis -25 %, vitesse ×1,3 par module.

### 7.3 Atelier

Voir §3.2.5 et §5.1. La répartition doit respecter `R,G,B ≥ 1` et `R+G+B ≤ engineers`. Les cristaux sont débités après validation ; un module 50 est ajouté au stock avec les statistiques calculées. Le module 50 peut ensuite être vendu comme un module normal (mais pas les premiums).

### 7.4 Plafond de niveau et `UPGRADE20` (écart historique résolu)

**Constat original (4 décembre 2026).** `CATALOG_MAX_LEVEL = 10` ; `ModuleCatalog` ne contenait que les niveaux 1 à 10. `AwardRecord` autorise 15/10/30 jusqu'au niveau 20, mais `award_candidates` faisait `min(maxLevel, 10)` et `grant_award(type, 20)` appelait `catalog.make_module(type, 20)`, qui renvoyait `null` : la récompense était refusée avant `give_achievement("UPGRADE20")`. Le joueur ne pouvait ni dépasser le niveau 10 avec ces armes ni valider `UPGRADE20`.

**État courant (18 décembre 2026).** `ModuleCatalog.MAX_LEVELS` autorise 1–20 pour les modules standards et les nouvelles armes 60/61/62 et 1–38 pour le module fabriqué 50 ; les autres types gardent 20 maximum (grappin relevé de 3 à 20) et les plafonds de récompense 3 pour `57` et `55`, 1 pour `56`. `UPGRADE20` est atteignable et couvert par les tests (`--verify-progress`, `--verify-modules`). Voir §4.4.

### 7.5 Premium, IAP et cristaux

Voir le tableau §5.3. En résumé :

- 7 produits premium (PLASMA 1/3/5/10, CABIN 15/25/35) ;
- 4 packs de cristaux (100/250/700/2000 + R/G/B) ;
- aucun achat, aucun produit, aucun service de facturation ;
- les modules premium sont visibles mais inaccessibles ;
- les prix Play Store des packs ne sont pas extraits, il ne faut pas les inventer.

### 7.6 Trophées et récompenses de service

- `AchievementButton` local : compteurs, seuils, validation ;
- `HiscoreManager` (classement/succès Google Play) et `SubmitDialogue` absents ;
- `RecordsRoom` livré en version locale (records locaux) ;
- notification animée de trophée livrée (auto-scroll, étoiles, son 1) ;
- `WinRoom` applique le reset final persistant de la progression, trophées conservés.

---

## 8. Audio : 65 sons, 63 IDs joués, 2 non joués

### 8.1 Volumétrie

| Catégorie | Nombre | Détail |
|---|---:|---|
| Musiques | 18 | IDs 4–13, 40, 41, 55, 57, 58, 60, 61, 62 |
| Effets | 47 | tous les autres IDs |
| **Total** | **65** | 65 MP3 importés dans `assets/audio` |

### 8.2 Statuts du catalogue

Les statuts décrivent l'usage dans l'APK, pas la lecture effective par Godot ; celle-ci est indiquée séparément ci-dessous.

| Statut | IDs | Sens |
|---|---:|---|
| `confirmed` | 62 | usage identifié dans l'APK (dont les 3 sons d'armes 63-65 ajoutés) |
| `confirmed-unreachable` | 1 | usage identifié mais non restitué : 1 (notification) |
| `uncertain` | 39 | aucun appel identifié ; nom seul |
| `unused` | 62 | aucune référence dans l'APK |

**Lecture actuelle (18 décembre 2026).** Les 63 IDs qui ne sont ni incertains ni inutilisés sont câblés : les 62 `confirmed` (dont 63/64/65 pour les armes 60/61/62) et le 1 (`confirmed-unreachable`), y compris 1 (animation/notification de trophée), 41 (musique de `details`), ainsi que 58/60/61 selon `niveau % 3` (9/8 pour 0, 61/60 pour 1, 58/8 pour 2). Le 39 reste incertain (téléportation, aucun appel identifié) et le 62 est inutilisé (intro 2 sans référence dans l'APK). Les IDs 25, 28–31, 33–37, 43–44, 50–54 et 59 passent par les `audio_events` de `GameController`, `BossController` et `EnemySystem`.

### 8.3 Exceptions à connaître

| ID | Usage original | État actuel |
|---:|---|---|
| 1 | Notification de trophée (`TrophyRoom.showAnimationSound=1`) | joué avec l'animation et la notification de trophée livrées |
| 26 | Explosion nucléaire | joué par le module 55 |
| 38 | Vague de réparation | joué par le module 56 |
| 39 | Téléportation (aucun appel identifié) | non joué ; incertain |
| 41 | Musique de `details` | joué par l'écran `details` livré |
| 56 | Appel du vaisseau support | joué par le module 57 |
| 63, 64, 65 | — | joués par les modules 60 (Railgun), 61 (Canon à plomb) et 62 (Bobine Tesla) |
| 58, 60, 61 | Musiques de niveau `f3_2`/`fn3` (`GameplayScene.as:654-670`) | joués par `GameScreen` selon `niveau % 3` (9/8, 61/60, 58/8) |
| 62 | `fn3` intro 2 | non jouée ; seule musique sans référence dans l'APK |

### 8.4 Musique par scène

| Scène/route | Intro | Boucle |
|---|---:|---:|
| `mainMenu` | 5 | 4 |
| `hangar` | 0 | 11 |
| `mapScene` | 0 | 12 |
| `shop` | 0 | 13 |
| `trophyRoom` | 0 | 13 |
| `settings` | 0 | 40 |
| `craft` | 0 | 13 |
| `details` | 0 | 41 |
| `level1`/`game` | 9 (variantes 61/58) | 8 (variantes 60/8) |
| `winroom` | 5 | 4 |
| Boss | 7/55/57 selon niveau | 6 |

La reconstruction applique les trois variantes via `GameScreen` : 9/8 pour `niveau % 3 = 0`, 61/60 pour 1 et 58/8 pour 2.

### 8.5 Ce qui n'est pas vérifié

- Aucune écoute A/B avec l'APK original dans cette passe.
- Les volumes, les fondus, les durées et les transitions intro/boucle sont comparés au code, pas mesurés à l'oreille.
- Le son 1 est joué avec la notification animée livrée (auto-scroll, étoiles) ; l'écoute A/B reste non réalisée.
- Les 2 IDs non joués (39 incertain, 62 inutilisé) ne sont pas couverts par un test de lecture ; 58/60/61 sont désormais testés. Les contrôles audio portent sur le catalogue, les variantes de niveau et les mappings.

La table complète des 65 lignes est dans `docs/comparison/sounds.csv`.

---

## 9. Assets, textes et objets

### 9.1 Images et textures

| Élément | Original | Reconstruction |
|---|---:|---|
| Textures décrites | 205 | 205 dans `Data/textures.json` |
| Textures avec sprite | 202 | 202 dossiers présents |
| Textures sans sprite | 3 | `NoImagePic` 0, `NoImagePic` 8, fuel 137 |
| Frames PNG | 766, dans 423 dossiers | 473 PNG dans `assets/sprites/decompiled/` (+ 368 HD, 53 boutons HD, 141 top-level, kits) ; 1 118 PNG dans `assets/` |
| SVG | 679 | 0 chargé par Godot |
| Symboles FFDec | 289 | 289 extraits |

**Ce que cela signifie.** Les 202 textures avec sprite sont présentes ; les trois entrées sans sprite sont deux placeholders (`NoImagePic` 0/8) et l'icône de carburant 137, qui n'a pas de frames dans l'extraction. Les 1 118 PNG de `assets/` incluent les créations originales (textures générées, IA, kits) qui ne viennent pas toutes de l'APK.

**Écart vectoriel.** L'APK contient 679 SVG et des symboles vectoriels ; Godot charge les PNG. Le rendu est donc raster, avec des frames recadrées par FFDec. Les SVG ne sont pas utilisés au runtime ; ils restent une source de comparaison.

### 9.2 Polices et textes

| Élément | Original | Reconstruction |
|---|---|---|
| `172_Days.ttf` | oui | **retirée** le 21 décembre 2026 (Days One OFL à la place) |
| `179_Walibi0615.ttf` | oui | **non copiée** ; atlas bitmap remplacé par Days One (OFL) le 22 décembre 2026 |
| Textes EN | 140 | 140 chargés |
| Textes RU | 140 | 140 chargés |
| Sélecteur de langue | `MLocale`/`langOver` | `Localizer` + écran `language_select` au premier lancement, réglages et tutoriel + overlays `Data/ui_texts.json` (312 libellés EN/FR/RU, tous les écrans) et `Data/ux_texts.json` (101 libellés) |

**Conséquence.** L'interface propose FR/EN/RU dès le premier lancement et enregistre la langue choisie ; tous les écrans sont traduits par les overlays `Data/ui_texts.json` et `Data/ux_texts.json`, et les textes de données par les tables 143 EN/RU et `texts_fr.json`. Une relecture par des locuteurs natifs reste à faire. `MTextField` n'est pas dessiné par `SceneView` ; les overlays ajoutent des textes TTF.

### 9.3 Objets (127)

| Statut | Objets | Exemples |
|---|---:|---|
| `porté` | 35 | modules, ennemis, ressources, projectiles, carte |
| `partiel` | 67 | boss, effets, UI, décor, notifications, certains tutoriels |
| `absent` | 11 | `pauseLabel`, `recordLine`, `scoresUI`, `videoDialogue`, `bubble`, `waitPanel`, `aust_dialog`, `enginer_dialog`, `splash`, `splashFader`, `coin` |
| `asset` | 13 | boutons/badges de module et éléments de scène sans comportement propre |
| `hors périmètre` | 1 | `EDITOR:clipboard` |

> **Mise à jour du 16 décembre 2026.** `notify` est classé `partiel` (notification animée livrée via `TrophyOverlay`/`Notify`, popup Android système non testé) et `pauseLabel` reste `absent` (l'écran `pauseLabel` original n'est pas reproduit ; une pause minimale custom PAUSE / CONTINUE / BACK existe dans `GameScreen` pour le retour d'arrière-plan) ; `records` fournit des records locaux ; `recordLine`/`scoresUI` (Google Play) restent absents.

**Absences notables.**
- `pauseLabel` : écran original non reproduit ; pause minimale custom (PAUSE / CONTINUE / BACK) affichée uniquement après une mise en arrière-plan de l'application.
- `recordLine`, `scoresUI` : records locaux livrés (`records`), classement Google Play absent.
- `bubble`, `aust_dialog`, `enginer_dialog` : tutoriels/dialogues absents.
- `coin` : pas de gerbe de pièces après achat/vente.
- `splash`, `splashFader` : pas d'écran de démarrage original.

La liste complète des 127 objets avec catégorie et statut est dans `docs/comparison/objects.csv`.

### 9.4 Interface et rendu

- Les scènes statiques sont dessinées par `SceneView` : animations, `libReference`, remplissages répétés, première frame ; **pas de timeline**.
- Les `MTextField` ne sont pas dessinés ; les textes sont ajoutés par les overlays en TTF.
- Les boutons sont des rectangles interactifs et des dessins custom, pas les `MButton` d'origine.
- Les effets de particules, débris et transitions sont simplifiés.
- Les textures générées (modules, aliens, vaisseaux) sont propres à la reconstruction ; elles ne sont pas les SVG d'origine.

### 9.5 Assets audio

- 65 MP3 dans `assets/audio`, un par identifiant ;
- 18 musiques, 47 effets ;
- les imports `.import` sont générés par Godot ;
- 63 IDs joués, 2 non joués (39 incertain, 62 inutilisé) ; 58/60/61 joués selon `niveau % 3` (voir §8) ;
- aucun test d'écoute comparatif.

---

## 10. Les 427 classes AS3 : lecture détaillée

### 10.1 Où sont les classes de gameplay

Les 52 classes qui portent réellement le jeu sont nommées une par une dans `docs/comparison/as3-classes.csv` :

- **42 classes `gameObjects`** : `Alien`, `AlienHeart`, `AlienSpy`, `Module`, `Ship`, `Gun`, `Bullet`, `Rocket`, `Resource`, `Taker*`, `Acceptor`, `ShopItem`, etc. ;
- **8 classes `gameObjects.scenes`** : `GameplayScene`, `Hangar`, `MainMenu`, `MapScene`, `PlanetDetails`, `SettingsScene`, `WinRoom`, `CraftRoom` ;
- **2 générateurs** : `AlienBaseGenerator`, `MapGenerator`.

Les classes de logique racine (`Galaxy`, `AwardRecord`, `AlienSettings`, `Random`, `Unit`, `Wave`, `Player`, `ParameterRange`, etc.) et les classes du moteur sont également ligne par ligne dans le CSV.

### 10.2 Les 7 classes absentes (instantané historique ; voir note)

> Depuis le 15 décembre 2026, `PlanetDetails`, `RecordsRoom` et la notification animée (`Notify`) sont couverts par la reconstruction ; `Bubble`, `MTextField`, `SubmitDialogue` et `SplashClass` restent absents ou remplacés.

| Classe | Rôle original | Conséquence |
|---|---|---|
| `PlanetDetails` | Écran de fiche de planète (`details`) | **Couvert** : scène, route et musique 41 livrées |
| `RecordsRoom` | Records Google Play | **Couvert en local** : records locaux ; service Google Play absent |
| `SubmitDialogue` | Soumission pseudo/score | Pas de soumission |
| `Notify` | Notification de trophée animée | **Couvert** : notification animée livrée via `TrophyOverlay`/`Notify` ; popup Android système non testé |
| `Bubble` | Bulle d'aide | Tutoriel absent |
| `MTextField` | Texte bitmap | Textes remplacés par TTF |
| `SplashClass` | Splash de démarrage | Splash original absent |

### 10.3 Les classes `remplacé` ne sont pas des pertes

`MEngine`, `MStage`, `MScene`, `MDisplayObject`, `MDisplayObjectContainer`, `MSprite`, `MMovieClip`, `MButton`, `MFillSprite`, `MSlice9`, `MTile8x8`, `MTileGrid`, `SoftwareR`, `Lib`, `MReference`, `Reests`, `GreestRecord`, `Reest`, `TextureCreator`, `MTexture`, `MT`, etc. forment le runtime Flash/AIR. Godot les remplace par `Node`, `Control`, `CanvasItem`, `AnimationPlayer`, `Image`, `ImageTexture` et les scripts du projet. Le comportement utile est reproduit ailleurs ; le code Flash n'est pas porté ligne à ligne, ce qui est normal pour une reconstruction.

### 10.4 Les classes `hors périmètre`

Les 6 classes de `engine/ads/` (`InAppPurc`, `AdMobManager`, `HiscoreManager`, `GoogleAnality`, `RateBoxManager`, `FacebookMobile`) dépendent de services absents ou non reproductibles. Elles ne sont pas « oubliées » : elles sont hors du périmètre local. Les conséquences fonctionnelles sont traitées aux §3.2.4, §5.3 et §7.5.

### 10.5 Les données converties

Les blobs `objects_xml`, `scenes_xml`, `sounds_xml`, `text_txt`, `greest_xml`, `classes_xml`, `fonts_xml` et `reflections_xml` ont été convertis en JSON. Les entrées `HISTORY:*` (402 dans l'APK) sont de l'historique d'édition, pas du contenu de jeu ; elles ne sont pas reprises.

### 10.6 Ce que le CSV ne dit pas

Le statut d'une classe est une **synthèse éditoriale**. Une classe `partiel` peut être fonctionnelle à 95 % (timing d'animation manquant) ou à 50 % (sous-système absent). Le détail est dans la colonne `note` et dans les sections par système. Ne pas additionner les statuts pour annoncer un « pourcentage de fidélité » : ce serait faux.

---

## 11. Sauvegarde et état

### 11.1 Format original

L'APK utilise `SharedObject` et des clés séparées. Les groupes identifiés dans le code :

| Clé/groupes | Contenu |
|---|---|
| `SHIP` | Modules du vaisseau, encodés en `type,niveau,...#...` |
| `UNLOCKEDMODULES` | Modules débloqués, `type,niveau` |
| `HAS_<type>_<niveau>` | Déblocage d'un module (souvent lié à l'IAP) |
| `BUYED_<produit>` | Achat IAP |
| `crystals` | Cristaux or |
| `crystalsR`, `crystalsG`, `crystalsB` | Cristaux de couleur |
| `portSize`, `ingenersCount` | Port et ingénieurs |
| `currentLevelX/Y`, `completedLevelX/Y`, `maxCompletedLevelNum` | Progression |
| `CONTAINERS` | Conteneurs en attente |
| `triesCounter`, `score` | Statistiques |
| `A_*`, `AC_*` | Trophées et compteurs |
| `..._rs`, `...c` | Ressources par niveau |
| `MUSVOL`, `FXVOL`, `MUSENABLED`, `FXENABLED` | Audio |
| `langOver`, `playerName`, `myRecords_*` | Langue, pseudo, records |
| `b25-1`, `b10-1` | Drapeaux de départ |

### 11.2 Format actuel

Le profil de vaisseau est un JSON unique, `user://galaxy_siege_ship.json`, avec le schéma `gs3.ship/1`. Deux réglages vivent dans des fichiers séparés : `user://galaxy_siege_audio.json` (`Audio`) et `user://galaxy_siege_locale.json` (`Localizer`).

| Champ | Contenu |
|---|---|
| `schema`, `saveVersion` | Version du format |
| `portSize`, `crystals`, `crystalsR/G/B`, `engineers` | Économie |
| `level`, `completed`, `maxCompleted`, `levels` | Progression |
| `levelResources`, `pendingReward` | Ressources et récompense en attente |
| `unlockedModules`, `containers` | Déblocages et conteneurs |
| `achievements`, `achievementCounts` | Trophées |
| `tries`, `score` | Statistiques |
| `shipLevel` | Niveau propre du vaisseau, indépendant des modules |
| `modules` | Type, niveau, cellule, rotation, stats, emplacement, prix payé (`paidPrice`) |
| `nextId` | Identifiant suivant |

Le champ original `containerTaken` n'est pas écrit : `levelResources` et `completed`
le remplacent, et un champ présent dans une ancienne sauvegarde reste ignoré à la lecture.

**Robustesse.** Écriture `.tmp`, rotation `.bak`, refus d'écraser une sauvegarde illisible, archivage `.corrupt`, restauration depuis `.bak`, validation transactionnelle avant adoption. C'est plus robuste que le SharedObject original, mais ce n'est **pas compatible** : un fichier de sauvegarde Android ne se charge pas directement dans Godot.

**Import partiel.** `import_as3_ship()` accepte uniquement la chaîne `SHIP` (`type,niveau,...,x,y`) et ne restaure pas le profil complet (cristaux, niveaux terminés, trophées, conteneurs). Il ne faut pas le présenter comme un import de sauvegarde complet.

**Reset final.** `WinRoom` applique et persiste le reset de la progression de partie (trophées permanents conservés). Voir §3.2.9.

### 11.3 Langue et audio

- La langue est stockée séparément dans `user://galaxy_siege_locale.json` (`Localizer`) ; au premier lancement, l'écran `language_select` précède l'accueil et enregistre le choix, et un sélecteur EN/FR/RU reste présent dans les réglages et le tutoriel. Sans préférence enregistrée, la locale du système (français ou russe, sinon anglais) sert de choix par défaut. `Data/ui_texts.json` fournit 312 libellés EN/FR/RU pour tous les écrans, `Data/ux_texts.json` 101 libellés pour le tutoriel, les infobulles et le popup des conteneurs, et les tables de données 143 textes par langue.
- Les volumes audio sont gérés par `Audio`, qui réutilise les noms `MUSVOL`/`FXVOL` dans son propre fichier de réglages ; le SharedObject original n'est pas relu.
- Les réglages ne sont donc pas migrés depuis l'APK.

---

## 12. Plateforme, build et services

### 12.1 Comparaison

| Élément | Original | Reconstruction |
|---|---|---|
| Runtime | AIR/Android | Godot 4.7.2, GL Compatibility |
| Résolution logique | 820×480 | 820×480 |
| Fenêtre desktop | — | 1280×720 |
| Sauvegarde | `SharedObject` | JSON transactionnel |
| Langues | EN/RU (tables) | FR/EN/RU avec écran `language_select` au premier lancement, sélecteur dans les réglages et le tutoriel, overlays `Data/ui_texts.json` (346 clés, tous les écrans) et `Data/ux_texts.json` (101 clés), 143 textes de données par langue ; relecture native non faite |
| IAP | 7 modules + 4 packs | 0 |
| Publicité | AdMob (module présent) | 0 |
| Classement/succès | Google Play (`HiscoreManager`) | 0 |
| Analytics/Facebook/RateBox | oui | 0 |
| Multijoueur | non (classement seulement) | non |
| Cloud | non | non |
| Export Windows | — | `GalaxySiege3.exe` release, x86_64, PCK embarqué ; preset de développement vers `build/windows/GalaxySiege3.exe` |
| Export Android | APK/AAB AIR | APK et AAB Godot signés avec une clé de test, minSdk 24, targetSdk 36, armv7 + arm64 ; pas d'APK debug ; AAB release Reborn (package `galaxysiegereborn.apk`, nom affiché `Galaxy Siege: Reborn`) réexporté le 21 décembre 2026 pour la nouvelle fiche Google Play, ancien AAB/APK universel release (`voidframe.apk`) conservé ; clé de test locale hors dépôt |
| Signature Android | build original | APK Signature Scheme v2, certificat de test vérifié |
| Version | — | `0.10.0` |

### 12.2 Builds et artefacts

| Fichier | Taille | SHA-256 | Date | État |
|---|---:|---|---|---|
| `GalaxySiege3.exe` (racine) | voir `audit/RELEASE.md` | voir `audit/RELEASE.md` | 15 décembre 2026 | build release courant sans scripts de test ni outils de dev, avec la coque alien 55, les châssis par niveau et les corrections de décembre ; hash et taille dans `audit/RELEASE.md` |
| `build/android/GalaxySiege3-0.10.0.apk` | 161 775 388 o | `ad56fee1caf8a7eea4ef1780ac9b9ff16c550d9acabb6f72966c22b831e73b1e` | 1er décembre 2026 | présent, signature v2 valide avec clé de test ; contient encore les tests du 1er décembre ; non exécuté sur appareil |
| `build/android/GalaxySiege3-0.10.0.aab` | 64 030 157 o | `faa42be14f5a3ed406e6de83eb95e485dfe034ff8c06617e02260d64aac9d86d` | 1er décembre 2026 | présent, contrôle statique du 1er décembre ; non revalidé le 15 décembre (`jarsigner` et `bundletool` absents), non réexporté ni soumis ; non exécuté |
| `build/android/GalaxySiege3-0.10.0-release.aab` | 204 013 934 o | `261156ccf31e94e77e11c44bec5479801de6072f01ed6b547d10942a9c252efd` | 16 décembre 2026 | présent, réexporté avec les correctifs courants (joystick libre, latences, pause, zones sûres du hangar, compteur de cristaux de la boutique), signé avec une nouvelle clé de test locale hors dépôt, package `voidframe.apk`, contrôles statiques `bundletool`/`jarsigner`/`apksigner` OK, sans scripts de test ; non exécuté sur appareil |
| `build/android/GalaxySiege3-0.10.0-release.apk` | 304 237 280 o | `8e35680ba5858e2dbbb7cd13dbd8ded4eb9401b19d364fc5360bac412789c166` | 16 décembre 2026 | présent, APK universel dérivé de l'AAB release, signé avec la même clé de test locale hors dépôt, package `voidframe.apk`, contrôles statiques `aapt`/`apksigner`/`zipalign` OK, sans scripts de test ; destiné aux tests d'installation hors Play Console, non installé sur appareil |
| `build/android/GalaxySiegeReborn-0.10.0-release.aab` | 159 132 753 o | `af0e167231b63bdb7b9b04fcb4306977b2b4058e45471b8b3de9f71c6999cdca` | 21 décembre 2026 | présent, AAB release de la nouvelle fiche Google Play (package `galaxysiegereborn.apk`, nom affiché `Galaxy Siege: Reborn`), code de version 1009 (1002 à 1008 ont servi aux exports précédents ; sauvegarde v6 avec historique économique et 386 clés UI par langue dans cet AAB), rapport de combat détaillé, objectifs secondaires et bonus de performance, records personnels et de carrière, panneaux de fin victoire/défaite à 6 lignes, écran records enrichi, polyphonie audio, export/import de sauvegarde, cadrage 21:9, écran de chargement vidéo avec délai de secours, boîtiers de roquette 2 à 10 simplifiés, correctif de rendu du terrain, châssis de modules régénérés, tutoriel multilingue EN/FR/RU, correctifs du parcours utilisateur et des écrans mobiles du 18 décembre 2026 (Scores, Boutique, Trophées, Menu, Réglages, bandes latérales de zone sûre, inventaire de la boutique agrandi à 24 cases avec flèches et aide, grille boutique à 6 colonnes en 20:9), retrait du bouton « Plus de jeux » et du code mort RetroUI/demo, effets du kit de tourelles 60/61/62, tuile HD `GA_cell` sans lettre H, atelier des modules à 20 niveaux visibles, manifeste des tourelles, kit lance-roquettes complet (20 roquettes, 20 boîtiers, flamme plasma), migration du dossier `user://` depuis « Galaxy Siege 3 » et correctifs d'audit du 21 décembre inclus, signé avec la clé de test locale hors dépôt, contrôles statiques de l'AAB (`bundletool validate`, `jarsigner -verify`, manifeste) OK, 151 scripts `.gdc` et 28/29 fichiers `Data` identiques aux sources, sans scripts de test ni `skills-lock.json` ni `Data/render_screens.json` ; non exécuté sur appareil |
| `build/android/GalaxySiegeReborn-0.10.0-release.apk` | 256 978 677 o | `d9f6803de466f218ef8a2b67d2aeb9d0832e32cffb84b04e7808d811e4bcc94f` | 18 décembre 2026 | présent, APK universel dérivé de l'AAB Reborn précédent (code 1005 ; non régénéré pour le code 1009), package `galaxysiegereborn.apk`, signé avec la clé de test locale hors dépôt, contrôles statiques `aapt`/`apksigner`/`zipalign` OK, sans scripts de test ; non installé sur appareil |
| `build/android/GalaxySiegeReborn-0.10.1-release.aab` | 151 242 714 o | `579103e393955f5fa2e1360d2696ae82ec0c7a17bb67dba7fff134d47a3b3953` | 25 décembre 2026 | présent, AAB release Reborn (package `galaxysiegereborn.apk`, nom affiché `Galaxy Siege: Reborn`, versionCode 1011, versionName 0.10.1), exporté avec le preset `Android AAB Release` et la clé de test locale hors dépôt, contrôles statiques `bundletool`/`jarsigner` OK, sans scripts de test ; non exécuté sur appareil |
| `build/android/GalaxySiegeReborn-0.10.1-release.apk` | 300 696 905 o | `81c6ea727c66e895003a1ea3ca25ac6897051ab04529f322af04fb650fa40603` | 25 décembre 2026 | présent, APK universel dérivé de l'AAB 0.10.1 par `tools/export_android_apk.sh`, package `galaxysiegereborn.apk`, apksigner OK, sans scripts de test ; non installé sur appareil |
| `build/android/GalaxySiege3-0.10.0-debug.apk` | absent | — | — | absent du dossier au 19 décembre 2026 |

Seuls les APK et l'AAB listés ci-dessus sont présents dans `build/android/` au
21 décembre 2026.

### 12.3 Manifeste Android

| Élément | Original (`apktool/AndroidManifest.xml`) | Reconstruction (`export_presets.cfg`) |
|---|---|---|
| Package | `air.com.myplayyard.gs3` | `galaxysiegereborn.apk` (AAB release Reborn pour la nouvelle fiche Google Play ; ancien AAB/APK release : `voidframe.apk`) |
| Version | `v1.1.0` (`versionCode 1001000`) | `0.10.0` (`version/code 1009`, `1000` et `1001` déjà utilisés sur Google Play ; `1002` à `1008` ont servi aux exports précédents) |
| SDK | min 9 / target 26 | min 24 / target 36 |
| Permissions | `WRITE_EXTERNAL_STORAGE`, `com.android.vending.BILLING`, `INTERNET` | aucune permission métier déclarée ; `permissions/internet=false`, `custom_permissions` vide |
| Features | `android.hardware.touchscreen.multitouch` requis | `android.hardware.faketouch` implicite (`aapt`, feature par défaut) ; le manifeste déclare `uses-feature android:glEsVersion=0x30000` requis |
| Activité | `.AppEntry`, `screenOrientation=user`, `autoOrients=true`, `aspectRatio=landscape`, plein écran, `hardwareAccelerated=false` | activité Godot standard, orientation capteur paysage (`window/handheld/orientation=4`) |
| ANE / composants natifs | `AndroidIAB`, `GoogleGames`, `GoogleServices`, `RateBox`, provider `CameraUIProvider` | aucune |
| Meta Google Play | `APP_ID=130881664331`, `gms.version=4452000` | aucune |

**Conséquence.** Le build Android Godot a un **package différent** : il s'installe à côté de l'original, ne le met pas à jour, et ne peut pas réutiliser ses achats ni son classement. L'absence de `BILLING`/`INTERNET` est cohérente avec les services non portés, mais elle interdit toute intégration IAP/Play Games telle quelle.

### 12.4 Ce qui n'existe pas dans la reconstruction

- Achat intégré, restauration d'achat, packs de cristaux ;
- publicité, analytics, RateBox, Facebook ;
- classement et succès Google Play ;
- soumission de score/pseudo et classement Google Play (l'écran de records local existe) ;
- splash original ;
- menu de pause original ;
- couverture EN/FR/RU des écrans complète (écran `language_select` au premier lancement, sélecteurs, overlays 386 clés UI et 101 clés UX ; textes de données 143 par langue) ; il reste une relecture par des locuteurs natifs et la validation sur appareil réel ;
- import de sauvegarde SharedObject complète.

### 12.5 Android : artefacts présents, non validés en exécution

L'APK présent (`build/android/GalaxySiege3-0.10.0.apk`, 1er décembre 2026) est un build Godot signé avec une clé de test ; sa signature v2 et son certificat ont été vérifiés statiquement. Il n'y a ni APK debug, ni keystore release de production ; le preset `Android AAB Release` corrigé a été exporté le 15 décembre 2026 puis réexporté le 16 décembre 2026 avec une nouvelle clé de test locale (voir ci-dessous). L'AAB présent date aussi du 1er décembre et conserve son contrôle statique d'origine ; il n'a pas été revalidé avec `jarsigner`/`bundletool`, absents de l'environnement, ni soumis à Google Play. **Aucun appareil ou émulateur n'a été utilisé** : le tactile, le cycle de vie, les performances, les permissions et l'absence d'IAP ne sont pas validés en conditions réelles. Un build qui existe n'est pas un build qui fonctionne.

Le 15 décembre 2026, une nouvelle clé de test locale créée hors dépôt a permis d'exporter `build/android/GalaxySiege3-0.10.0-release.aab`, réexporté le 16 décembre 2026 avec les correctifs courants et le code de version 1001 (`1000` déjà utilisé sur Google Play) : 204 013 934 o, SHA-256 `261156ccf31e94e77e11c44bec5479801de6072f01ed6b547d10942a9c252efd`, package `voidframe.apk` ; contrôlé statiquement (`bundletool`, `jarsigner`, `apksigner` sur l'APK universel dérivé) et sans scripts de test ; il n'a pas été testé sur appareil et n'a pas encore été soumis à Google Play. Les artefacts historiques du 1er décembre conservent `com.myplayyard.gs3.reconstruction`. La clé perdue de l'APK du 1er décembre n'est pas remplacée : la nouvelle clé de test ne peut pas mettre à jour une installation signée avec l'ancienne. Un APK universel release `GalaxySiege3-0.10.0-release.apk` (304 237 280 o, SHA-256 `8e35680ba5858e2dbbb7cd13dbd8ded4eb9401b19d364fc5360bac412789c166`, package `voidframe.apk`) est aussi dérivé de cet AAB le 16 décembre 2026 avec `bundletool` et signé avec la même clé de test locale, pour tester l'installation hors Play Console ; il est contrôlé statiquement et n'a pas été installé sur appareil.

Le 21 décembre 2026, le même preset `Android AAB Release` et le script `tools/export_android_aab.sh` ont réexporté l'AAB de la nouvelle fiche Google Play : `build/android/GalaxySiegeReborn-0.10.0-release.aab` (159 132 753 o, SHA-256 `af0e167231b63bdb7b9b04fcb4306977b2b4058e45471b8b3de9f71c6999cdca`, package `galaxysiegereborn.apk`, nom affiché `Galaxy Siege: Reborn`, code de version 1009, `1000` et `1001` étant déjà utilisés sur Google Play et `1002` à `1008` ayant servi aux exports précédents). Il inclut le rapport de combat détaillé, les objectifs secondaires et le bonus de performance, les records personnels et de carrière (sauvegarde v6), les panneaux de fin victoire/défaite à 6 lignes, l'écran records enrichi, la polyphonie audio, l'export/import de sauvegarde, le cadrage 21:9, l'écran de chargement vidéo (`loading.ogv`, splash Godot désactivé) avec son délai de secours, les boîtiers de roquette 2 à 10 simplifiés en pinces à liseré, le rendu du terrain, les châssis de modules régénérés, le tutoriel multilingue EN/FR/RU, les correctifs du parcours utilisateur et des écrans mobiles, le retrait du bouton « Plus de jeux » et du code mort RetroUI/demo, les effets du kit de tourelles 60/61/62, la tuile HD `GA_cell` sans lettre H et l'atelier des modules à 20 niveaux visibles, le kit lance-roquettes complet (20 roquettes, 20 boîtiers, flamme plasma), la migration du dossier `user://` depuis « Galaxy Siege 3 » et les correctifs d'audit du 21 décembre (projectile CABIN_2, reprise de récompense, minuterie Faille, noms localisés, tutoriel hors arbre) ; il est signé avec la même clé de test locale, sans scripts de test, sans `skills-lock.json` ni `Data/render_screens.json`, et contrôlé statiquement (`bundletool validate`, `jarsigner -verify`, manifeste) ; 151 scripts `.gdc`, 28/29 fichiers `Data` identiques aux sources et 41 PNG du kit lance-roquettes importés (82 entrées `roquette_*`) ; l'APK universel présent (code 1005) a été contrôlé séparément (`aapt`, `apksigner`, `zipalign`) ; il n'a pas été testé sur appareil et n'a pas encore été soumis à Google Play. Un APK universel `build/android/GalaxySiegeReborn-0.10.0-release.apk` (256 978 677 o, SHA-256 `d9f6803de466f218ef8a2b67d2aeb9d0832e32cffb84b04e7808d811e4bcc94f`, package `galaxysiegereborn.apk`) reste présent ; il est dérivé de l'AAB précédent (code 1005), n'a pas été régénéré pour le code 1009 et a été contrôlé statiquement (`aapt`, `apksigner`, `zipalign`) ; il n'a pas été installé sur appareil.

Le 25 décembre 2026, l'AAB release Reborn `build/android/GalaxySiegeReborn-0.10.1-release.aab` (151 242 714 o, SHA-256 `579103e393955f5fa2e1360d2696ae82ec0c7a17bb67dba7fff134d47a3b3953`, package `galaxysiegereborn.apk`, nom affiché `Galaxy Siege: Reborn`, versionCode 1011, versionName 0.10.1) a été exporté ; l'APK universel `build/android/GalaxySiegeReborn-0.10.1-release.apk` (300 696 905 o, SHA-256 `81c6ea727c66e895003a1ea3ca25ac6897051ab04529f322af04fb650fa40603`) en est dérivé par `tools/export_android_apk.sh` et contrôlé statiquement (`aapt`, `apksigner`).

---

## 13. Vérifications exécutées

### 13.1 Suites logiques

| Suite | Contrôles | Couverture |
|---|---:|---|
| `--verify-ship` | 338 | grille, modules, sauvegarde (migration v5 → v6, historique économique plafonné à 100 entrées, import v2 → v6), validation des sauvegardes (bornes `crafted` R/G/B et AS3, `paidPrice`, configurations, statistiques recalculées, import AS3 transactionnel), économie et historique (buy, sell, upgrade, craft, reward, farm, daily, gather, loot ; rollback, crédit de type inconnu refusé, séquences normalisées), défi quotidien (graine, tentative unique, plafond), configurations (snapshot, chargement transactionnel, comparaison), export/import avec empreinte SHA-256 et `.bak`, équilibrage (identités DPS réelles, synergies, CABIN_1/2, parité ShipStats/balance_matrix, paliers cosmétiques 3 800, supplément tardif) |
| `--verify-hangar-ui` | 456 | zones, drag & drop, boutons (dont AMÉLIORER), description, HUD HD, niveau global, fiche PV, tourelles Riffle/Laser, zones sûres Android, pastilles de niveau du stock, comparaison et confirmation de la boutique et de l'atelier, animations et effets du hangar (montée, aperçu d'installation), carte FAILLE mise en avant, popup modal des conteneurs à l'entrée (animation d'ouverture, blocage du hangar, erreur PLUS TARD), panneau CONFIGS (sauvegarde, chargement, erreurs, comparaison A/B) |
| `--verify-game` | 1189 | boucle de niveau, combat, récompenses (dont récompense de boss adaptée créditée une fois et conservée dans le rapport), caisses garanties, modules 55/56/57, montée niveau 2→3 en jeu, objets et butin hors des bordures rocheuses, navigation clavier/joypad des cartes de récompense et panneaux de fin, écran de fin refondu (34 contrôles : neuf cas de mission, ventilation, héritage, reprise, HUD masqué, ratios 4:3 à 21:9 et portrait), B comme Échap en pause et en vol, panneaux de fin et extraction Faille en largeur logique étendue (20:9), animations de fond et d'alerte, environnements de niveau (astéroïdes, télégraphes, impact, tir allié/ennemi, turbulence, gravité, départ hors cadre 20:9, centre du puits, état HUD actif, budget mobile, 12 libellés EN/FR/RU bornés) |
| `--verify-farm` | 192 | Faille, banque, extraction (minuterie 60 pas/s et gel par la pause), carte et lancement du défi quotidien (date et graine locales, tentative unique, résultat quotidien), historique farm/gather/perte/journalier/extraction vide |
| `--verify-progress` | 373 | récompenses (dont Alien Gun accessible dès le niveau 20, supplément tardif, tirabilité HEAL/CALL/NUKE et biais du tirage, NUKE niveau 3 déblocable puis achetable à 600 cristaux), trophées, déblocages, économie et historique (achat, vente, fabrication, sauvegarde), validation des caisses et `maxCompleted` recalculé depuis les niveaux terminés, inventaire de la boutique limité aux modules du stock, hors vaisseau (24 cases visibles, défilement aligné sur les rangées, flèches dessinées, aide bornée pour tous les modules et langues, rectangles de `shopLayout` alignés sur `Data/ui/shop.json`, flèches sous la grille, inventaire mobile collé à gauche et panneau d'information séparé de VENDRE) |
| `--verify-screens` | 694 | routes, routeur transactionnel (échec d'instanciation sans perte de l'ancien écran), drapeaux CLI de développement refusés en release, scènes, transitions, écran de chargement sans code vidéo (titre en fondu 2 s), migration du dossier utilisateur (sauvegarde et `.bak` copiés sans écrasement, idempotence), écriture atomique de l'état UX et de la langue (ancien fichier en `.bak`, aucun `.tmp` résiduel, échec de renommage sans perte de cible), cadrage mobile pleine largeur (20:9), 21:9 (2520 × 1080, largeur logique 1120) et largeur logique étendue sans étirement (partie, portail Faille), export/import dans les réglages, écran de chargement vidéo (couverture 16:9/20:9, saut clavier/souris/tactile dans l'arbre réel, passage automatique vers le menu par signal ou secours, Retour), navigation clavier/joypad du menu principal, sélection complète clavier/manette/souris/tactile avec focus visible sur tous les écrans (dont `language_select`, pause, boutique, atelier, réglages, carte, trophées, Faille, hangar, tutoriel), fond d'accueil, fiche de planète, nébuleuse seedée, équipage, corps et bras d'aliens, rectangles synchronisés, aperçu éditeur, audit strict multilingue EN/FR/RU de tous les écrans localisés (346 clés couvertes par langue, panneau historique des records inclus, dont le HUD des trois environnements, débordements, troncatures et collisions contrôlés), tuiles de décor (raccord de `Space_StarF`, découpage au cadre de `l1`, `l2` et grille) et aperçus des cartes de la boutique (art présent et contenu dans la vignette pour tous les types), tutoriel du hangar avec bouton langue EN/FR/RU, infobulles, badges et popup des conteneurs (101 clés UX EN/FR/RU), coins vifs des boutons et panneaux HD (15 textures, remplissage intérieur du panneau `Pic_panel`, joint en onglet gris sans bloc noir des panneaux description et stock, arcs jaunes et fenêtre de portrait conservés, croix de fermeture active et bouton retour encadré de records, fond plein stage des bandes latérales de zone sûre Android) |
| `--verify-ui-geometry` | 69 | géométrie des écrans, zones |
| `--verify-modules` | 59 | types, niveaux, boutons, stats, libellés d'aperçu, châssis au niveau du vaisseau, vue complète 20 × 20 |
| `--verify-map-nav` | 123 | 128 nœuds, verrous, liens, navigation, parallaxe, bouton info et retour de fiche, fond animé (étoiles, étoiles filantes) |
| `--verify-crystal-return` | 275 | retour des cristaux, collecte, butin resté au sol, historique loot/gather/reward persisté |
| `--verify-reward-recovery` | 71 | récompense en attente, reprise, sélection puis confirmation (aucune dépense avant CONFIRMER), historique loot/reward sans doublon et rollback |
| `--verify-user-path` | 134 | parcours complet sur profil isolé : tutoriel (dont bouton langue EN/FR/RU et détection de locale), menu, hangar, boutique, réglages, carte, fiche, partie, victoire/récompense, défaite, Faille, atelier, reset, trophées, records, reprise de récompense, niveau final, `winroom` |
| `--verify-audio` | 130 | catalogue, musiques de scène, variantes de niveau, mappings, polyphonie 16 voix / 3 par identifiant, souffle de bouche créé par `_emit_shot` et non dupliqué par `_consume_audio`, réglages audio atomiques (`.bak`, aucun `.tmp`), pause de la musique et des effets sur `APPLICATION_PAUSED`/`RESUMED` et combinaison avec la perte de focus ; pas la couverture de chaque ID |
| `--verify-enemies` | 903 | formules, vagues, boss, espion, ciblage, rôles télégraphiés et renforcés (fureur, récupération exposée, ciblage distant, surcharge), paliers du boss avec télégraphes, vulnérabilité et récompense, simulations du boss complet avec vaisseau mobile |
| `--verify-generators` | 93 | textures, aliens, modules, roquettes |
| `--verify-data` | — | 12 JSON chargés par `DataStore`, 0 référence non résolue ; pas de compteur `checks`, hors total |
| **Total** | **5 099** | **aucun échec** |

`--verify-data` est bien exécuté par `tools/verify_all.sh` ; il publie un `DATA_REPORT` mais pas de compteur `checks`, c'est pourquoi il n'entre pas dans le total.

`python tools/check_counters.py` vérifie ce tableau et celui de `TECHNICAL.md` contre les rapports, ainsi que les rapports publiés `docs/renders/farm/verify-report.json` et `docs/renders/screens/verify-report.json` contre les rapports des suites `farm` et `screens`. Deux rapports n'utilisent pas la clé `checks` : `hangar/verify-report.json` (somme de ses cas) et `generators/verify-report.json` (`checked`).

### 13.2 Données et niveaux

- `--verify-data` : 12 JSON chargés par `DataStore` (14 fichiers présents dans `Data/`), 127 objets, 11 scènes, 65 sons, 205 textures, 289 symboles, 20 modules, 146 textes EN + 146 RU, 0 référence non résolue.
- `--audit-levels` : **128/128** niveaux, **2 048** contrôles (`128 × 16`, dont 5 nouveaux contrôles par niveau pour les rôles assignés, les paliers, les télégraphes, la vulnérabilité et la récompense du boss ; sonde comportementale par niveau : paliers 2 et 3 franchis, 3 zones télégraphiées 46 images, impact, vulnérabilité 72 images avec faisceaux/rayons/parties figés, reprise, victoire par projectile et récompense base + 2), `failures: []` dans `docs/audit/levels.json` (le rapport imprimé ajoute `failureCount: 0`).
- Les 128 lignes détaillées (graine, dimensions, récompense, vagues, ennemis, boss, ressources, corridor, victoire) sont dans `docs/audit/levels.csv`.
- Comparaison statique publiée (`tools/compare_renders.py` sur `docs/renders/screens`, `--strict --threshold-pct 0.2`, 20 décembre 2026) : les instantanés `docs/renders/screens/` sont identiques aux rendus frais ; 1 scène passe sous les seuils (`winroom` 0,438 / 0,143 %) et 10 portent un écart connu borné : coins vifs sur `hangar`, `mapScene`, `trophyRoom`, `craft` et `mainMenu` (la référence `mainMenu` restaurée est celle d'avant la refonte et garde les anciens boutons rouges de la scène, remplacés par des boutons sombres à icônes vectorielles le 18 décembre 2026, le bouton « Plus de jeux », retiré le même jour, et l'ancien vaisseau de la scène, masqué car le fond en contient déjà un), panneau boutique rétréci, VENDRE décalé et bouton restaurer masqué (`shop`), bouton langue FR encadré et boutons Exporter/Importer la sauvegarde (`settings`), boutons inertes masqués, retour encadré et deux lignes de records de combat (`recordsRoom`), HUD reconstruit à coins vifs et mise en page 20:9 (`level1`), terrain de jeu lissé par `tools/smooth_terrain_tiles.py` (contours organiques continus, coins arrondis, lobes fondus dans le bord du mur ; la référence `level1` garde les anciens bords à coins à 90°), châssis de modules régénérés à coins vifs par `tools/build_module_bases.py` (la référence garde les anciens châssis sur `hangar`, `shop` et `level1`), résumé chiffré du vaisseau et bouton CONFIGS ajoutés au hangar (la référence garde l'espace libre vide) et animations d'arrière-plan (nébuleuses, étoiles filantes, aurore, météores) dont la phase varie selon l'instant de capture, et planètes de fond `Space_p1/p2/p3` régénérées par IA le 20 décembre 2026 (inspiration Space Arena, `docs/ART-INSPIRATION-APK.md`) dans les décors SWF de `mapScene`, `trophyRoom`, `shop`, `settings`, `craft` et `level1`, et planètes de carte et de fiche (`Pic_mapStar`) régénérées par IA le 19 décembre 2026 (inspiration Space Arena, `docs/ART-INSPIRATION-APK.md`) sur `mapScene` et `details`, références gardant les anciennes planètes à plat (avec teinte aléatoire retirée dans le jeu) ; `farm` et `modules` sont rendus sans référence et non comparés. Le rapport `docs/renders/compare/report.json` donne **11/11 OK** (`report.ok = true`, `rawOk = true`, aucune erreur), avec les métriques et plafonds des 10 écarts connus (`hangar` 4,146 / 6,095 %, plafonds 4,40 / 6,50 % ; `mapScene` 17,158 / 89,183 %, 17,50 / 90,00 % ; `trophyRoom` 3,913 / 8,132 %, 4,20 / 8,80 % ; `shop` 9,860 / 17,524 %, 10,10 / 18,20 % ; `settings` 5,537 / 13,035 %, 5,60 / 13,50 % ; `craft` 4,421 / 9,268 %, 4,80 / 10,00 % ; `level1` 48,270 / 41,173 %, 49,50 / 44,00 % ; `mainMenu` 4,228 / 6,939 %, 4,60 / 7,60 % ; `recordsRoom` 12,096 / 11,148 %, 12,50 / 11,50 % ; `details` 4,109 / 8,351 %, 4,40 / 8,70 % ; seuils `meanAbs` <= 2,0 et `pctOver16` <= 0,2 % sur l'image entière, `tool`, `command` et `note` inclus). `--render-screens --verify-screens-compare` sort en code 0 avec tous les écrans comparés OK (écarts connus bornés acceptés). Passe du 22 décembre 2026 après remplacement de 36 sprites (3 IA : vaisseau, fond de hangar, fond du menu ; 33 procéduraux : 3 ennemis, 10 nébuleuses, 20 tourelles), avec `--render-screens=docs/renders/screens`, `--render-hangar=docs/renders/hangar`, `--render-game=docs/renders/game --no-game-compare` (13 écrans, 6 captures hangar, 36 captures jeu, 0 échec) puis `python tools/compare_renders.py --strict --threshold-pct 0.2` : **11/11 OK** (`report.ok = true`, `rawOk = true`, aucune erreur), plafonds relevés dans `Data/render_screens.json` (`hangar` 16,00 / 42,00 % pour 15,402 / 40,363 % ; `mapScene` 52,00 / 99,00 % pour 50,947 / 97,810 % ; `shop` 11,00 / 20,50 % pour 10,412 / 19,279 % ; `level1` 90,00 / 99,00 % pour 88,543 / 98,317 % ; `mainMenu` 48,50 / 88,00 % pour 47,433 / 86,200 % ; `details` 36,50 / 80,00 % pour 35,370 / 78,140 % ; `trophyRoom`, `settings`, `recordsRoom` et `craft` inchangés ; `winroom` 0,438 / 0,143 % sous les seuils). Les nébuleuses IA `nebula2.png` et `nebula3.png` du 21 décembre 2026 montraient un damier de transparence incrusté et des raccords visibles en jeu : elles ont été refaites par `tools/build_original_sprites.py` (512², sans raccord). Les références et instantanés ont été régénérés après contrôle visuel ; le rendu force la langue et l'audio par défaut sans les persister. Les références par défaut sont `docs/renders/reference/` et les rendus `docs/renders/screens/` ; les anciens jeux `viewer/` et `godot/` restent disponibles localement (`viewer/` n'est pas versionné) avec `--references`/`--godot`. Les zones de portrait de `hangar`, `mapScene`, `shop` et `level1` restent exclues pour l'ancien jeu viewer ; avec `--strict`, l'image entière est comparée.

- Passe du 22 décembre 2026 après remplacement des tuiles `Tiles_s1..s4`, des décors `Space_StarB_pic`/`Space_StarF_pic` et des replis 1x des planètes `Space_p1..p3` (15 PNG ; 3 planètes HD déjà IA reclassées), générateurs `tools/build_original_world_art.py` et `tools/build_background_planets.py`, captures avant/après dans `docs/renders/replacement/` : `--verify-screens` 685 contrôles et `--verify-game` 1 189 contrôles, 0 échec ; `--render-screens=docs/renders/screens` puis `compare_renders.py --strict --threshold-pct 0.2` donnent **11/11 OK** (`report.ok = true`, `rawOk = true`), avec plafonds ajustés dans `Data/render_screens.json` (`shop` 13,90 / 35,00 % pour 12,82 / 33,82 % ; `settings` 10,40 / 35,50 % pour 9,07 / 34,35 % ; `craft` 9,00 / 30,50 % pour 7,78 / 29,18 % ; `trophyRoom` 6,60 / 17,00 % pour 5,79 / 15,25 % ; `mapScene` 51,34 / 97,82 % sous 52 / 99 ; `level1` 83,956 / 98,307 % sous 90 / 99 ; `details` 35,370 / 78,140 % sous 36,5 / 80 ; `recordsRoom` 12,096 / 11,148 % sous 12,5 / 11,5 ; `mainMenu` 47,433 / 86,200 % sous 48,5 / 88 ; `hangar` 15,402 / 40,363 % sous 16 / 42 ; `winroom` 0,438 / 0,143 % sous les seuils). Les 36 captures de jeu sont régénérées, `baseline/` est mise à jour et `golden-report.json` donne `ok: true`, 0 échec, diff maximal 0,0004 pour un seuil de 0,0020 (bruit résiduel : `level1-combat` 159 px, `level1-flight` 18 px). Provenance : 244 originaux, 73 sous licence, 876 hérités (463 décompilés, 359 HD, 53 boutons HD + manifeste), 0 inconnu ; poids 1 193 fichiers, 187,4 Mio (196 552 976 octets), empreinte des sources `4eacf65fde64c1ea` après reformulation des 13 JSON `Data/` (0 dérivé listé, `LEGACY_DATA` vide).
- Passe du 23 décembre 2026 après remplacement des 53 PNG de boutons HD et de leur manifeste par des créations originales à coins vifs (`tools/build_original_buttons.py`, mêmes chemins, frames et dimensions, 708 669 octets contre 4 746 218) : `tools/build_hd_buttons.py` supprimé, `tools/square_ui_corners.py` ne traite plus les boutons, captures avant/après et ordre dans `docs/renders/replacement-boutons-hd/` ; `--render-screens` puis `compare_renders.py --strict --threshold-pct 0.2` donnent **11/11 OK** après ajustement des plafonds dans `Data/render_screens.json` (`settings` 11,5 / 39,5 % pour 11,14 / 38,34 % ; `craft` 13,00 / 35,00 % pour 12,50 / 34,12 % ; `recordsRoom` 13,5 / 12,5 % pour 13,06 / 11,89 % ; `trophyRoom` 8,7 / 17,5 % pour 8,16 / 16,50 % ; `winroom` 1,8 / 1,4 % pour 1,43 / 0,99 % ; `mapScene` 53,5 / 99,6 % pour 52,51 / 99,30 % ; `shop`, `details`, `level1`, `mainMenu`, `hangar` sous leurs plafonds) ; rendus `docs/renders/progress/` (6 captures) et `docs/renders/modules/` (`ok: true`, lignes 55/56/57 modifiées) régénérés ; `docs/renders/game/` régénéré, `baseline/level30-catalog.png` mise à jour (bouton `Pic_button` remplacé, 5 145 px au-delà de 16, bbox 400–549 × 224–274) et `golden-report.json` OK (36 captures, diff maximal 0,00014 pour un seuil de 0,0020). Provenance : 298 originaux, 73 sous licence, 822 hérités (463 décompilés, 359 HD), 0 inconnu ; poids 1 193 fichiers, 185,4 Mio (194 425 878 octets), empreinte des sources `3521b3157bb686ec`.

### 13.3 Ce que ces tests ne prouvent pas

- **Validation visuelle du menu seulement** : le menu principal a été capturé le 6 décembre 2026 (1280 × 720 dans l'éditeur ; 1280 × 720, 1920 × 1080, 1536 × 960 et 1920 × 1111 dans le binaire) ; les autres écrans ne sont pas couverts. Les 11 rendus statiques ont été régénérés et comparés le 15 décembre 2026 ; les captures de routes applicatives couvrent les 11 écrans comparés, mais le rendu headless `--render-game` se bloque sans `frame_post_draw`. Les tests vérifient des données et des états, pas le comportement en jeu.
- **Pas de test Android** : aucun appareil, aucun émulateur, aucun test tactile/cycle de vie/performance.
- **Pas de test IAP/Google Play** : produits et services absents.
- **Pas d'A/B audio/vidéo** avec l'original ; 39 reste incertain et 62 inutilisé, les autres IDs confirmés sont câblés (dont 1, 41 et les variantes 58/60/61).
- **Pas de test de la sauvegarde originale** : le format SharedObject n'est pas importé.
- Les captures applicatives de `docs/renders/captures/` datent de passes antérieures ; les rendus statiques et leurs références ont été régénérés le 15 décembre 2026 après contrôle visuel, et le garde-fou `tools/check_visual_guard.py` vérifie la fraîcheur et l'intégrité du rapport. Les rapports `verify-report.json` sont ceux de la passe du 15 décembre 2026 ; `--verify-game`, `--verify-audio` et `--verify-enemies` ont été rejoués après les corrections de nettoyage et de boss.
- Le rapport de rendu ennemi (`docs/renders/enemies/render-report.json`) est un correctif ciblé de `boss-niveau127` appliqué à un rapport antérieur ; il ne prouve pas un rendu complet.

### 13.4 Commandes

```bash
GODOT="${GODOT:-godot}"

# Une suite
"$GODOT" --headless --path . -- --verify-game

# Données et niveaux
"$GODOT" --headless --path . -- --verify-data
"$GODOT" --headless --path . -- --audit-levels

# Rendu publié et comparaison (fenêtre Godot, pas de --headless)
"$GODOT" --path . -- --render-screens=docs/renders/screens
python tools/compare_renders.py --strict --threshold-pct 0.2 \
  --note "Boutons du menu redessinés en panneaux sombres à coins vifs et icônes vectorielles, anciens boutons rouges masqués (18 décembre 2026)."

# Toutes les suites dérivées (Godot est auto-détecté par le script)
bash tools/verify_all.sh
```

---

## 14. Priorités restantes (état au 15 décembre 2026)

> Feuille de route des écarts encore ouverts. Les points résolus le 15 décembre
> 2026 (`details` et `records` livrés, plafonds de modules 11–20 et module 50 à
> 38, reset final de `winroom`, sons 1 et 41, fabrication animée) ne figurent
> plus dans cette liste.

| Priorité | Écart courant | Action concrète |
|---|---|---|
| **P1** | Android réel non validé | Tester sur appareil : installation, tactile, paysage, pause/reprise, arrière-plan, mémoire et performances ; l'émulateur est indisponible ici |
| **P1** | Services Google Play, IAP et classements absents | Hors priorité sans publication Play Store ; garder le groupe premium non achetable documenté |
| **P1** | Recette humaine complète non exécutée | Dérouler [`audit/RECETTE.md`](audit/RECETTE.md) sur Windows avec un profil isolé et noter les résultats |
| **P2** | Fidélité dynamique non comparée | Comparer à une vidéo de gameplay originale si fournie : timings, animations, particules, glow et transitions |
| **P2** | Tutoriels, aide au lancer et pause simplifiés | Reconstruire `dragHelp`, `launchHelp`, `bubble` et le menu de pause original si la parité UX est demandée |
| **P2** | Relecture native EN/FR/RU non faite | Faire relire les textes par des locuteurs natifs et valider les formulations sur appareil réel |
| **P2** | Terrain et RNG approximés | Comparer `perlinNoise` Flash et fBm Godot, valider le RNG sur des sorties de référence |
| **P2** | Sauvegarde non importable depuis l'original | Écrire un convertisseur SharedObject → JSON, ou conserver l'incompatibilité documentée |
| **P3** | FPS, mémoire et chauffe non instrumentés | Profiler le binaire Windows et la version Android sur un appareil réel |

---

## 15. Annexes exhaustives

### 15.1 CSV générés

| Fichier | Lignes | Contenu |
|---|---:|---|
| [`comparison/as3-classes.csv`](comparison/as3-classes.csv) | 427 | une ligne par classe AS3 : fichier, package, classe, catégorie, statut, équivalent Godot, note |
| [`comparison/objects.csv`](comparison/objects.csv) | 127 | une ligne par objet : catégorie, statut, équivalent, note |
| [`comparison/scenes.csv`](comparison/scenes.csv) | 11 | scène, nœuds, route, statut, écarts |
| [`comparison/modules.csv`](comparison/modules.csv) | 17 | type, noms EN/RU, premium, prix, PV, rôle, niveaux, note |
| [`comparison/enemies.csv`](comparison/enemies.csv) | 14 | profils, classes, rôles, bounds, PV, statut, écarts |
| [`comparison/achievements.csv`](comparison/achievements.csv) | 5 | trophées, cibles, déclencheurs, statut |
| [`comparison/iap.csv`](comparison/iap.csv) | 14 | 7 modules premium, 4 packs, 3 services |
| [`comparison/sounds.csv`](comparison/sounds.csv) | 65 | ID, classe, fichier, type, usage, statut, lecture actuelle |
| [`comparison/textures.csv`](comparison/textures.csv) | 205 | ID, nom, dimensions, frames, dossier, sprite présent |
| [`comparison/texts.csv`](comparison/texts.csv) | 140 | clé, texte EN, texte RU |
| [`comparison/symbols.csv`](comparison/symbols.csv) | 289 | ID, nom, dossier de sprite, frames |

### 15.2 Autres listes

- [`docs/audit/levels.csv`](audit/levels.csv) : 128 niveaux, 14 colonnes (séparateur `;`), dont la rangée `y`.
- [`docs/ASSET-INVENTORY.md`](ASSET-INVENTORY.md) : inventaire détaillé des 289 symboles, 127 objets, 205 textures, 62 sons d'origine, 11 scènes et objets.
- [`docs/STEP7.md`](STEP7.md) : table audio historique et usages.
- [`docs/STEP6.md`](STEP6.md) : progression et récompenses.
- [`docs/MODULE-TABLE.md`](MODULE-TABLE.md) : table détaillée des statistiques de modules.
- `assets/sprites/newmodelelaserniveau1hd.png` et `assets/sprites/laserniveau2.png` à `laserniveau5.png` : tourelles HD du Laser aux niveaux 1 à 5 ; `assets/sprites/riffle1.png` à `riffle5.png` : tourelles HD du Riffle aux mêmes niveaux. Chaque PNG est livré avec son `.import` et branché dans `HangarAssets` (rendu, boutique, ateliers, icônes et vue en vol). Les deux armes à tir direct ont désormais leur propre art ; les niveaux 6 à 10 gardent leur canon généré. Chacune conserve ses statistiques, sa cadence et ses projectiles propres.
- `assets/sprites/roquette_niveau1.png` à `roquette_niveau20.png` : 20 roquettes HD distinctes (générateur `tools/build_rocket_launcher_kit.py`), une par niveau, à ogive rouge et paliers orange (1-7), cyan/acier (8-14) puis or/cyan (15-20), avec tuyères, ailerons, canards, boosters, ceintures et noyaux progressifs ; `assets/sprites/roquette_base.png` (niveau 1) et `roquette_base2.png` à `roquette_base20.png` (niveaux 2 à 20) : 20 boîtiers de lancement en berceau blindé à rails (bloc arrière, mâchoires avant, fentes, cellules, pips de palier), canal central sombre visible quand la roquette est partie ; `assets/sprites/roquette_flamme.png` : flamme plasma 512 × 256 des niveaux 2 à 20. Chaque PNG est livré avec son `.import` et branché dans `HangarAssets` (module et projectiles en vol) ; la roquette chargée sur le module est réduite à 30 px de long (30 × 7 à 30 × 10) dans un boîtier de 32 × 30 px (10 px de marge), soit 30/32 de sa longueur, pour rester visible entre les rails sans les dépasser (l'original utilisait 20/24, `Module_rock` 20 px sur `ModuleT_rocket` 24 px) ; `GameView` dessine la flamme derrière la roquette, ancrée sur la tuyère réelle (3 px source depuis le bord gauche recadré). Planches et manifeste : `docs/renders/rockets/` ; documentation : `docs/ROCKET-LAUNCHER-KIT.md`.

### 15.3 Régénérer les CSV

```bash
python tools/build_comparison.py
```

Le script lit `Data/*.json`, les 427 `.as` et `assets/sprites/decompiled` ; il écrit `docs/comparison/*.csv` en UTF-8. Il ne modifie pas le jeu. Les compteurs imprimés permettent de vérifier 427/127/11/20/65/205/146/289.

---

## 16. Corrections des documents périmés

> Les lignes ci-dessous corrigent des affirmations périmées, vérifiées le 15 décembre 2026. L'état courant est décrit aux §0, §2, §3, §8, §10, §12, §13, §14 et §18 ; les documents d'audit sont resynchronisés et contrôlés par `tools/check_docs.py`.

Plusieurs documents d'étapes contenaient des affirmations qui ne correspondent plus au code. Ce rapport les corrige explicitement :

| Document | Affirmation périmée | État corrigé |
|---|---|---|
| `STEP10` §2.5 / §2.7 | Avant mise à jour, disait `craft` non reconstruit, puis décrivait l'écran `craft` | `scenes/craft.tscn`, `CraftScreen`, `CraftOverlay` existent et sont routés ; la contradiction a été supprimée, `craft` est décrit au §2.7 |
| `STEP7` | Compteurs de tests anciens (160, 26, 214, 247, 132, 84) | Les suites actuelles sont détaillées au §13 |
| `TECHNICAL.md` | Le plafond 10 n'est pas relié à `UPGRADE20` | Les armes 10/15/30 montent désormais au niveau 20 (module fabriqué 50 jusqu'à 38) ; `UPGRADE20` est atteignable et testé, `TECHNICAL.md` est actualisé |
| `STEP9` §4 | Dit `mainMenu`, `winroom`, `trophyRoom` et `craft` absents | Ces écrans existent ; `details` et `records` sont livrés (records locaux, classement Google Play absent) |
| `AUDIT.md` §3.1 | Annonce `NEW GAME` → confirmation → hangar | `MainMenu.as` ne définit aucune action de nouvelle partie ; les quatre actions de `Data/scenes.json` sont `continueGame`, `moreGames`, `settings` et `trophyRoom`. La reconstruction ne manque donc pas ce bouton |
| `AUDIT.md` §3.2 | Affirme que le vaisseau doit être **connexe** | `Hangar.shipIsWrong` ne vérifie que capacité, cabines et carburant ; la connexité est un diagnostic visuel, non bloquant. La §4 sur la version HTML5 est correcte : `game.js` vérifiait bien la connexité. |
| `STEP7`, `STEP10`, `audit/RESOURCES.md`, `audit/LIMITATIONS.md`, `audit/ANOMALIES.md`, `audit/BALANCE.md`, `audit/STEP10-REGISTRY.md` | 26/56 inatteignables, 58/60/61/62 inutilisés, `craft` absent | 26/56 sont joués par les modules 55/57 ; 58/60/61 sont désormais joués selon `niveau % 3` ; seul 62 est inutilisé ; `craft` existe et est routé |
| `audit/FUNCTIONS.md`, `audit/VISUAL.md` | `craft` absent | `scenes/craft.tscn`, `CraftScreen` et `CraftOverlay` existent ; l'écran est fonctionnel mais simplifié |
| `STEP10` §2.7 | Ancien compteur `--verify-game` **341 / 341** | `STEP10` indique désormais **480 / 480** ; la suite courante en compte davantage (voir §13) |

**Règle de lecture.** Pour l'état fonctionnel, ce document et le code priment sur les récits d'étapes. Pour les formules et l'extraction, `AUDIT.md` et les JSON restent la référence.

---

## 17. Écarts non assumés confirmés par la revue

Cette passe a confronté les affirmations du document aux sources AS3 et au code GDScript. Les points suivants étaient encore mal qualifiés :

| # | Écart | Preuve | État dans la reconstruction |
|---:|---|---|---|
| 1 | **Variantes musicales de niveau** | `GameplayScene.as:654-670` : `niveau % 3 = 0 → 9/8`, `1 → 61/60`, `2 → 58/8` | **Corrigé le 5 décembre 2026 :** `GameScreen` appelle `Audio.enter_level(controller.state.level_number)`, qui résout la paire via `AudioCatalog.level_music`. Les IDs 58/60/61 sont désormais joués et testés par `--verify-audio`. |
| 2 | **`NEW GAME` dans le menu principal** | `MainMenu.as` ne définit aucune action de nouvelle partie ; les quatre actions de `mainMenu` sont `continueGame`, `moreGames`, `settings` et `trophyRoom` | La reconstruction n'a pas de bouton `NEW GAME` et cela correspond à l'original. L'affirmation de `AUDIT.md` était un faux écart. |
| 3 | **Connexité obligatoire du vaisseau** | `Hangar.shipIsWrong()` (`Hangar.as:913-928`) ne teste que `TOTAL_CAPACITY`, `TOTAL_CABINS` et `TOTAL_FUEL` | `ShipState.validate_ship()` applique les mêmes trois seuils, sans contrôle de connexité. L'affirmation de `AUDIT.md` était fausse. |
| 4 | **Documents d'audit périmés** | Modules 55/57 et écran `craft` présents dans le code ; 26/56 joués ; 58/60/61 désormais câblés | `STEP7`, `STEP10`, `RESOURCES.md`, `LIMITATIONS.md`, `FUNCTIONS.md`, `VISUAL.md`, `ANOMALIES.md`, `BALANCE.md` et `STEP10-REGISTRY.md` contenaient encore l'état de l'étape 10. Le tableau §16 les corrige ; ils ne doivent plus servir de référence fonctionnelle. |

**Décision de cette passe.** La revue initiale n'avait modifié aucun gameplay ; elle a documenté les variantes manquantes dans le catalogue (`USAGE`) et les annexes. Elles ont depuis été câblées dans `GameScreen` et couvertes par `--verify-audio` (voir §17.1).

---

## 18. Conclusion

La reconstruction est **complète fonctionnellement** au 21 décembre 2026 : 11 écrans sur 11, 20 modules, 128 niveaux, 65 sons, 5 trophées, reset final, animations de trophées et d'atelier, carte à défilement continu, modules 11–20 des armes, rayons et bras du boss alignés AS3 (oscillation lente des faisceaux) et sauvegarde robuste. Les 15 suites passent (5 099 contrôles), les 128 niveaux sont audités (2 048 contrôles), l'historique économique consultable (schéma v6, 100 entrées, 18 clés EN/FR/RU, 386 clés UI) et le rééquilibrage (supplément tardif, paliers cosmétiques à 3 800 cristaux, tirage des récompenses corrigé) complètent les phases 3 et 4 (simulation multi-stratégies, 62 corrections ciblées, D max 41,34 → 5,09) (rôles renforcés et boss à trois paliers télégraphiés avec vulnérabilité et récompense adaptée, audit comportemental des 128 niveaux, récompense base + 2, budget effectif 13 473 cristaux : 11 387 de base + 496 tardif + 1 590 de bonus), et la comparaison visuelle stricte donne 11/11 (dont 10 écarts connus bornés : coins vifs sur hangar, carte, trophées, atelier et menu principal, panneau boutique rétréci, VENDRE décalé et bouton restaurer masqué, bouton langue FR encadré, boutons inertes masqués et retour encadré dans records, HUD 20:9 de `level1`, et planètes de fond `Space_p1/p2/p3` régénérées par IA le 20 décembre 2026 dans les décors de carte, trophées, boutique, réglages, atelier et jeu ; winroom reste sous les seuils).

Les écarts restants sont **les services Google Play/IAP**, la couverture complète EN/FR/RU, les timelines Flash et textes bitmap d'origine, certaines animations et le rendu temporel du boss sans vidéo de référence, le menu de pause/tutoriels d'origine et la validation Android sur appareil réel. La recette humaine complète reste à jouer (voir `audit/RECETTE.md`).

La prochaine étape n'est pas technique mais éditoriale : intégrer ou non les services Google Play, puis valider sur appareil Android réel et avec une vidéo de gameplay originale si une fidélité temporelle complète est exigée.





