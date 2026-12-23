# Registre des découvertes — étape 10

État au **20 décembre 2026**. Chaque entrée indique l'emplacement, l'état
observé, la différence avec l'AS3, la décision et le résultat vérifié.

Catégories : **B** bloquant, **D** différence importante avec l'original,
**T** amélioration technique recommandée, **F** amélioration facultative.

## 1. Défauts et différences traités

| ID | Cat. | Description | Correction | Résultat |
| --- | :---: | --- | --- | --- |
| STEP10-01 | D | Menu principal absent | route `main_menu`, écran `scenes/main_menu.tscn`, overlay à quatre boutons | route après l'écran de chargement vidéo, 4 boutons, captures, contrôles écran |
| STEP10-02 | D | Écran des trophées absent | `scenes/trophies.tscn`, sélection, compteurs, défilement, description | 5 noms, `WINNER` sélectionné, bornes testées, capture |
| STEP10-03 | D | Écran final absent | route `winroom`, affichage final, validation `WINNER`, retour hangar | capture du binaire, `WINNER` validé |
| STEP10-04 | D | `SAVE20` validé au premier sauvetage | compteur `achievementCounts`, seuil 10, compteur figé | 0/10 à 9, validé à 10 |
| STEP10-05 | D | `KILL3BOSS`/`WINNER` non raccordés | gain `KILL3BOSS` à la victoire, `WINNER` dans `winroom` | tests de seuil 1/3, 2/3, 3/3 |
| STEP10-06 | B | Profil partiellement chargé après module invalide | candidat `ShipState` validé avant adoption | module inconnu et cellule invalide refusés |
| STEP10-07 | T | Retour du hangar fermait l'application | sauvegarde puis route `main_menu` | route couverte par tests et exécution |
| STEP10-08 | T | Réglages toujours retour hangar | `returnRoute` transmis par hangar/menu | test de route et capture |
| STEP10-09 | T | État d'appui conteneur collant | remise à faux dans `_cancel_drag()` | suite hangar |
| STEP10-10 | T | Historique de routes non borné | `MAX_HISTORY=32`, `pop_front` | suite écrans |
| STEP10-11 | T | Masquage de nœud par nom ambigu | `set_hidden_paths`, chemin hiérarchique | rendu trophées avec description conservée |
| STEP10-12 | F | Démarrages de vérification absents | `--verify-screens`, routes CLI | rapport JSON |

## 2. Différences importantes : état au 20 décembre 2026

| ID | Cat. | Description | Emplacement | État | Preuve / justification | Suite |
| --- | :---: | --- | --- | --- | --- | --- |
| STEP10-R01 | D | `details`, `recordsRoom` | `details_screen.gd`, `records_screen.gd` | résolu (hors Google Play) | routes, scènes, fiche planète, records locaux, musique 41, captures | classement/soumission Google Play hors périmètre |
| STEP10-R02 | D | `GameplayScene.reset()` après `winroom` | `winroom_screen.gd` | résolu | reset appliqué et persisté, trophées permanents conservés | — |
| STEP10-R03 | D | `KILL3BOSS` lié à la victoire | `game_screen.gd` | validé au gain | `AlienHeart.onDie` ; chaque niveau a un cœur | — |
| STEP10-R04 | D | IAP, cristaux premium, publicité récompensée | boutique / menu | absents | dépendances Google Play/Apple non reproductibles | décision produit ; ne pas simuler un achat |
| STEP10-R05 | D | Modules niveaux 11–20 | `module_catalog.gd` | résolu (règles AS3) | modules standards et nouvelles armes 60/61/62 jusqu'à 20, module fabriqué 50 jusqu'à 38 ; autres types à 20 maximum (grappin relevé de 3 à 20), récompenses 3 pour `57` et `55`, 1 pour `56` ; `UPGRADE20` couvert | validation visuelle sur appareil |
| STEP10-R06 | D | Couverture EN/FR/RU partielle | textes / `language_select` / réglages / tutoriel / `Data/ui_texts.json` / `Data/ux_texts.json` | résolu (écrans complets) | Écran `language_select` avant l'accueil au premier lancement (choix persisté, locale système par défaut), réglages et tutoriel ; 143 textes par langue + 346 libellés UI EN/FR/RU (tous les écrans) + 101 libellés UX ; sélection clavier/manette/souris/tactile et focus visibles sur tous les écrans (`--verify-screens` 681 contrôles) | relecture par des locuteurs natifs et validation sur appareil réel |
| STEP10-R07 | F | Animations de trophées | `trophy_overlay.gd` | résolu (logique) | auto-scroll, étoiles, son 1 et notification livrés | notification Android non testée |
| STEP10-R08 | F | Retour `winroom` au hangar au lieu de fermer | `winroom_screen.gd` | conservé | choix de sécurité pour une application de bureau | — |
| STEP10-R09 | F | Défilement de la carte | `map_overlay.gd` | résolu | défilement continu avec élan ; rendu exact non comparé à une vidéo | — |
| STEP10-R10 | T | Scripts de test compilés dans les exports | `main.gd`, `export_presets.cfg` | résolu | chargement paresseux en CLI ; presets release Windows et AAB avec exclusions | build Windows release du 15 déc. |

### Passe du 18 décembre 2026

- `savePath` est propagé par toutes les routes du parcours (hangar, boutique,
  réglages, carte, fiche, menu, atelier, records, trophées, `winroom`) : un
  profil isolé reste le même jusqu'au bout.
- Les focus différés du hangar et de la carte vérifient que le nœud est encore
  dans l'arbre avant `grab_focus()`.
- Le retour de `winroom` est documenté vers le hangar, comme dans le jeu.
- `--verify-user-path` (134 contrôles) fige ce parcours sur un profil isolé.
- Le tutoriel guidé propose un bouton langue EN/FR/RU immédiat et la langue
  suit la locale du système au premier lancement ; le choix est persisté.
- Premier lancement : l'écran `language_select` s'affiche avant l'accueil et
  enregistre la langue choisie, utilisée par le tutoriel et tout le jeu.
- Traductions : 346 libellés UI EN/FR/RU (`Data/ui_texts.json`), 101 libellés UX
  (`Data/ux_texts.json`) et 143 textes de données par langue ; tous les écrans
  sont couverts.
- Sélection : clavier (flèches, Tab/Maj+Tab, Entrée/Espace/Échap), manette
  (croix, stick, A/B, gâchettes), souris et tactile avec focus visible sur tous
  les écrans ; `--verify-screens` (681 contrôles) couvre cette sélection.
- Les défauts des écrans mobiles (Scores, Boutique, Trophées, Menu, Réglages)
  sont corrigés : croix et retour de records, boutons inertes masqués, panneau
  boutique rétréci, `restoreBtn` masqué, titre de trophée remonté, textes
  localisés, bouton FR encadré et fond plein stage des bandes latérales Android.

### Passe du 19 décembre 2026 — environnements de niveau

- `LevelEnvironment` attribue hors tutoriel (niveaux 0–2 neutres) un cycle
  strict astéroïdes → turbulence → gravité, trois niveaux consécutifs
  distincts ; Faille, tests de boss (`environments_enabled = false`) et
  niveaux neutres inchangés.
- Astéroïdes : première annonce à 360 frames, puis télégraphe de 90 frames
  et 480 frames d'attente avant l'annonce suivante (première entrée à 450) ;
  1–2 rochers (rayon 12–20 px, 1–2 PV, plafond 8) naissent hors du cadre et
  des marges 20:9 (`view_margin`), impact `round(5 × intensité)` PV,
  destruction par tir allié non laser/arc/rail, tirs ennemis traversants.
  Turbulence : calme 240/300, annonce 90 frames (8 directions), rafale
  180 frames, poussée `0,0045 × intensité`. Gravité : deux puits alignés au
  centre (rayon 230 px), attraction `0,005 × intensité`.
- Rendu vectoriel sans nouvel asset ; repères et télégraphes toujours visibles
  en profils faible/moyen/élevé (traînées 5/8/12, détails au-dessus du profil
  faible) ; badge HUD coin haut gauche et annonce centrée, pointeur d'objectif
  dégagé ; 12 libellés EN/FR/RU (283 clés UI).
- Contrôles : `--verify-game` 1103 / 1103 à cette passe (39 dédiés),
  `--verify-screens` 653 / 653 (HUD des trois environnements et états
  calme/rafale/rochers actifs audités dans les trois langues), total courant
  15 suites, 4 829 contrôles (détail par suite dans `TECHNICAL.md` §4). Limites : pas de test
  appareil réel ni de capture visuelle regardée ; intensité non jouée à la main.

### Passe du 19 décembre 2026 — rôles d'ennemis télégraphiés

- Quatre rôles ajoutés : rapide (`alien_fast`, petit, ruée télégraphiée 32 images),
  résistant (`alien_tank`, grand, PV ×1,6, blindage 20 %, coup lourd télégraphié
  42 images), à distance (`alien_ranged`, moyen, portée 150–280 px, visée
  télégraphiée 42 images) et soutien (`alien_support`, moyen, inoffensif, soin
  télégraphié 48 images de 20 % des PV maximaux dans 170 px).
- Assignation déterministe par taille et ordinal de spawn
  (`EnemyLevelConfig.role_for_spawn`), sans consommation du RNG AS3 ; niveau 0
  neutre ; rendu vectoriel sans nouvel asset ; événements `enemy_telegraph`,
  `enemy_heal` et `enemy_spawned.role`.
- Audit des 128 niveaux : `roleCounts`/`roleTotal` ajoutés (1 408 contrôles
  inchangés) ; 15 231 rapides, 1 446 résistants, 3 332 distances, 3 305 soutiens
  prévus, 127 niveaux avec au moins un rôle, 75 avec les quatre, niveau 1 sans
  rôle. Matrice régénérée avec poids de rôle (0,15/0,70/0,25/0,35) : médiane
  251,80, 45 niveaux légers, 33 chargés, 126 boss complets, aucune récompense
  hors plage.
- Contrôles : `--verify-enemies` **856 / 856** à cette passe (46 dédiés ;
  **881 / 881** après la phase 3, **890 / 890** après ses correctifs, **903 / 903** après la phase 4), `--verify-game` **1103 / 1103** à cette
  passe (1166 depuis), total courant 15 suites,
  **4 829 contrôles** ; `check_counters.py`, `check_docs.py` et
  `check_visual_guard.py` passent. Limites : pas de test sur
  appareil réel ni de capture visuelle regardée ; ressenti non joué à la main.

### Passe du 19 décembre 2026 — phase 3 : rôles renforcés et boss à paliers

- **Rôles renforcés** : fureur sous 50 % des PV (vitesse ×1,25, cadence ×1,15,
  événement `enemy_enraged`) pour rapide, résistant et tireur ; zigzag du rapide
  et récupération exposée 24 images (+25 % de dégâts subis) après une ruée
  manquée ; le tireur cible la cible la plus éloignée encore à portée et change
  de côté après tir ; le soutien surcharge les alliés soignés (+15 % de vitesse
  et de cadence pendant 90 images).
- **Boss à trois paliers** : `BossController.phase` reste 0 dormant / 2 actif /
  3 détruit ; `combat_stage` 1–3 (`EnemyLevelConfig.BOSS_STAGES`) : assaut
  (> 66 %), pression (≤ 66 %), dernier souffle (≤ 33 %). Vagues de 1/2/3 zones
  télégraphiées (orbe, nova, déluge ; rayon 64/68/72 px, télégraphe 54/50/46
  images, impact 18), puis vulnérabilité 120/96/72 images (cœur +50/+75/+100 %,
  faisceaux/rayons/parties/bras réellement suspendus par `_pause_hazards()`).
- **Récompense adaptée** : `rewardBonus = 4 + niveau/8 + 1 si ≥ 4 faisceaux +
  1 si rayons`, plus 1 cristal par palier franchi (0 à 2), créditée une seule
  fois par `BossController.claim_reward()` → `GameState.record_boss_reward()`
  avant `win()` ; rapport de combat et récompense en attente conservent
  `bossBonus`/`bossStages`. Bonus de base cumulé sur les 128 niveaux :
  1 587 cristaux (maximum 21 par niveau) ; budgets effectifs :
  **12 972** cristaux cumulés contre **11 385** de base.
- **Audit et contrôles** : `--audit-levels` **128/128**, **2 048 contrôles**
  (`128 × 16`, 5 nouveaux par niveau), avec sonde comportementale par niveau
  (paliers 2 et 3 franchis, 3 zones télégraphiées 46 images, impact,
  vulnérabilité 72 images avec armes figées, reprise, victoire par projectile
  et récompense base + 2) et `bossStageSpecs` publié dans `levels.json` ;
  `--verify-enemies` **903 / 903** (+34 depuis la passe rôles, dont 31 dédiés :
  9 renforts, 16 paliers, 6 paliers 2 et 3), `--verify-game` **1166 / 1166**
  (+2), total 15 suites **4 865 contrôles**, 0 échec. Matrice régénérée avec
  paliers lus dans `levels.json`, télégraphes, vulnérabilité, bonus de base et
  budget effectif (12 972) ; `check_counters.py`, `check_docs.py` et
  `check_visual_guard.py` passent. Limites : lisibilité des zones et tempo non
  jugés en main ; aucun test sur appareil réel.

### Passe du 19 décembre 2026 — historique économique et rééquilibrage

- **Historique économique** : `ShipState.SAVE_VERSION = 6`, `economyHistory`
  plafonné à 100 entrées `{seq, kind, currency, amount, balance, detail}`, 9
  types (`buy`, `sell`, `upgrade`, `craft`, `reward`, `farm`, `daily`,
  `gather`, `loot`), 4 monnaies (`crystal`, `R`, `G`, `B`), crédits via
  `credit_crystals()`, rollback transactionnel et migration v5 → v6 ; panneau
  HISTORIQUE paginé de 7 entrées dans records (bouton masqué si vide, totaux
  par couleur, navigation complète), 18 libellés EN/FR/RU (346 clés UI).
- **Équilibrage** : supplément tardif `+max(0, (niveau - 63) // 4)` (+496
  cristaux, niveaux 64–128 ; budget effectif **13 468** = 11 385 + 496 +
  1 587), paliers cosmétiques du vaisseau à 3 800 cristaux (28,2 % du budget
  contre 5 250 = 40,5 %), `roll_award` corrigé (HEAL 56, CALL 57 et NUKE 55
  tirables, un seul `rng.g()`, biais vers les petites fortunes conservé) ;
  PLASMA et cabines 1–3 restent premium sans IAP. Le NUKE (55) passe aussi de
  maxLevel 2 à 3 (prix 600) : son niveau 3, auparavant inatteignable, devient
  récompensable ; `credit_crystals()` valide le type avant crédit et les
  séquences relues sont normalisées.
- **Contrôles** : `--verify-ship` **310 / 310**, `--verify-progress`
  **370 / 370**, `--verify-screens` **681 / 681**, `--verify-farm` **189 / 189**,
  `--verify-crystal-return` **275 / 275**, `--verify-reward-recovery` **70 / 70**,
  total 15 suites **5 021 contrôles**, 0 échec ; matrice régénérée (budget
  effectif 13 468, paliers 3 800, aucune récompense hors plage) ; limites :
  aucune session jouée à la main ni test Android réel.

### Passe du 19 décembre 2026 — correctifs et perfectionnement

- **Audio** : pool de 16 `AudioStreamPlayer`, 3 voix maximum par identifiant
  d'effet, vol de la plus ancienne voix du même effet puis du pool, `stop_sfx`
  ciblé annulant aussi les `schedule_sfx` de son identifiant, `stop_all_sfx` annulant tous les différés ; vibrations
  facultatives déjà en place. `--verify-audio` : **123 / 123**.
- **Sauvegardes** : export `GS3-SAVE-1:<sha256>:<base64 déflaté>` et import
  transactionnel avec validation `ShipState.from_dict`, écriture atomique et
  `.bak` ; boutons Exporter/Importer dans les réglages avec confirmation avant remplacement et statut localisé
  (329 clés UI, 6 nouvelles clés × 3 langues). `--verify-ship` : **271 / 271**
  (9 contrôles d'échange) ; `--verify-screens` : **653 / 653** (12 contrôles UI
  d'échange, audit strict des 329 clés).
- **Mobile** : tests 21:9 (2520 × 1080, largeur logique 1120, échelle 2,25)
  ajoutés aux écrans, zones sûres simulées, partie, portail Faille et hangar ;
  `--verify-game` **1103 / 1103** à cette passe (1166 depuis), `--verify-farm` **185 / 185**,
  `--verify-hangar-ui` **456 / 456**.
- **Licences et exports** : les 5 presets excluent `apk2-work/*`,
  `space-arena-assets/*`, `GalaxySiege3.exe`, etc. ; `tools/check_export_hygiene.py`
  contrôle les exclusions, inclusions, cibles et identité. Le dépôt distant
  est public ; au 23 décembre 2026 (après le lot boutons HD), `assets/`
  contient encore 822 fichiers hérités de GS3 (463 décompilés, 359 HD) ; les
  53 PNG de boutons HD et leur manifeste sont originaux
  (`tools/build_original_buttons.py`) ; les 13 JSON `Data/` sont reformulés dans le
  schéma projet (0 dérivé listé). Aucune version distribuable n'est prête, l'historique Git
  doit être réécrit ou recréé après remplacement des restes (voir
  `docs/COMMERCIAL_READINESS.md`).
- **Total** : 15 suites, **4 829 contrôles**, 0 échec. Limites : aucun test sur
  appareil Android réel, aucune écoute audio complète, aucune session humaine.

### Passe du 20 décembre 2026 — correctifs ciblés

- Winroom 20:9 (décor 195 étiré sur sa largeur utile, textes centrés, croix et
  zone cliquable ancrées au bord droit) et atelier 20:9 (cristaux d'emplacements
  dans la gouttière centrale, colonne d'ajout à droite) ; captures 1600×720
  avec `--fill-width` inspectées et rendu 16:9 inchangé.
- Sauvegarde validée (cristaux/ingénieurs ≥0, niveaux bornés, modules
  débloqués filtrés et dédoublonnés, conteneurs -30/-20/0..43 uniquement),
  `RÉSIST.` limité à la coque, parité `docs/ship-parity.json`/`balance_matrix.py`
  et simulation régénérées (60 overrides, plancher ×0,30, D max 35,21 → 5,33) ;
  plafond `ENEMY_CAP = 130` documenté.
- Tutoriel hangar étape 1 ciblé sur le panneau STOCK ; espions et aliens moyens
  dessinés au-dessus de la coque ; cibles tactiles ≥32 px logiques ; ducking
  modal appelé ; captures ennemies spy/shield-rays/destruction fidèles ;
  module lab N1–N20 complet.
- Documentation harmonisée au 20 décembre 2026 (`@@ROLE307@@` → 3 305), 15 suites,
  **5 021 contrôles**, 0 échec.

## 3. Anomalies bloquantes

Aucune anomalie **P0** n'est connue dans le chemin Windows 0.10.0. Les tests
de corruption produisent volontairement des erreurs JSON : elles sont
attendues et suivies d'un chargement sain.

## 4. Priorisation

1. **Avant une diffusion plus large** : valider Android sur appareil réel et
   faire jouer la recette humaine ; obtenir une signature de production.
2. **Parité fonctionnelle** : IAP et services Google Play si exigés ; couverture
   complète EN/FR/RU.
3. **Fidélité visuelle/audio** : comparaison temporelle avec une vidéo
   originale si elle est fournie.
4. **Technique** : profilage FPS/mémoire et tests de longue durée.



