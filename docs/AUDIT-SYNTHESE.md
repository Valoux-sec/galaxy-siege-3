# Galaxy Siege: Reborn — Audit technique et produit

Date de l'audit : 21 décembre 2026
Mise à jour : 25 décembre 2026 (revue des modules ; 15 suites,
5 099 contrôles).
Périmètre : dépôt complet (`scripts/`, `scenes/`, `data/`, `assets/`, `tools/`,
`docs/`, `project.godot`, `export_presets.cfg`), état de la branche
`refonte-mobile-2026-12-19` au-dessus de `e7f4c288`, plus corrections et
vérifications de cette passe.

Les audits historiques détaillés restent dans `docs/AUDIT.md`,
`docs/TECHNICAL.md`, `docs/COMPARAISON-ORIGINAL-RECONSTRUCTION.md` et
`docs/audit/*.md`. Ce document est la synthèse courante : il distingue les
vrais défauts, les préférences de développement, les risques de distribution
et les évolutions proposées.

## 1. Méthode

- Lecture du code Godot (178 scripts `.gd`, 21 scènes `.tscn`), des 12 JSON de
  `data/`, des configurations d'export et des documents d'audit.
- Confrontation aux classes AS3 décompilées uniquement pour vérifier une
  intention précise (ex. `Unit.damageIt`, `Bullet.as`, `Rocket.as`), jamais
  pour imposer une parité.
- Relecture ciblée de `game_controller.gd`, `game_screen.gd`,
  `game_projectile.gd`, `collision_system.gd`, `health_system.gd`,
  `ship_state.gd`, `map_model.gd`, `ux_state.gd`, `audio.gd`, `router.gd`.
- Vérification par les suites existantes et les scripts de garde
  (`check_docs.py`, `check_counters.py`, `check_export_hygiene.py`,
  `asset_weight_report.py`).
- Aucune modification d'équilibrage, d'économie ou de progression.

## 2. État synthétique au 21 décembre 2026

| Indicateur | Valeur constatée |
| --- | --- |
| Moteur / version | Godot 4.7.2 stable, `config/version="0.10.1"` |
| Suites logiques | 15 suites, **5 099 contrôles**, 0 échec après cette passe |
| Audit des niveaux | 128/128, 2 048 contrôles |
| Modules | 20 types (`data/modules.json`), niveaux 1–20 (50 : 38, 55/57 : 3, 56 : 1) |
| Niveaux | 128 (x 0..127, y −2..+2), 60 overrides d'équilibrage |
| Langues | EN/FR/RU ; 146 textes de données/langue, 386 clés UI, 101 clés UX |
| Audio | 65 sons référencés, polyphonie 16 voix |
| Captures de jeu | 36 captures `--render-game`, 0 échec (dernière passe de rendu) |
| Android | Artefacts présents (AAB Reborn code 1009 lors de l'audit, remplacé par le code 1010 le 23 décembre 2026 ; APK), **jamais exécutés sur appareil** |
| Distribution | **Bloquée** par les licences d'assets tiers (voir `ASSET_LICENSE_AUDIT.md`) |

## 3. Défauts corrigés pendant cette passe

| Priorité | Défaut réel | Cause | Correction | Preuve |
| --- | --- | --- | --- | --- |
| **Élevé** | Un projectile guidé ou une roquette qui inflige 1 dégât à un vaisseau avec CABIN_2 peut rester collé à sa cible à chaque frame | `HealthSystem.damage_module` renvoie 25 % d'ignorance ; `CollisionSystem.apply_projectile_damage` renvoie `false` sans terminer le projectile ; `Bullet.as` retire pourtant toujours le projectile au contact | `game_projectile.gd` : après le test de collision, `finished = true` dans les trois branches (balle non guidée, balle guidée, roquette) | `--verify-game`, cas « tir ignoré par CABIN_2 » (4 contrôles) |
| **Moyen** | À la reprise d'une récompense en attente, l'écran est en phase WON mais la musique de victoire et l'horloge du panneau ne repartent pas | `_restore_pending_reward` force la phase sans passer par `_on_phase_changed` | `_start_victory_presentation()` factorisée, appelée dans les deux chemins | `--verify-reward-recovery` 71 contrôles |
| **Moyen** | La fenêtre de confirmation d'extraction Faille dure 1,25 s à 120 FPS, 5 s à 30 FPS, et continue de défiler en pause | Décrément de `_farm_confirm_frames` à chaque `_process` avant le test de pause | `_tick_farm_confirm(delta)` en pas simulés de 1/60 s, appelée après la pause | `--verify-farm`, « minuterie indépendante des FPS » et « gelée pendant la pause » |
| **Critique (régression évitée)** | Le passage de `config/name` à « Galaxy Siege: Reborn » change le dossier `user://` et rendrait invisibles les profils existants | Godot dérive le dossier utilisateur du nom du projet ; sous Windows, `:` devient `- ` (`Galaxy Siege- Reborn`) | `App._ready()` copie au démarrage, hors mode test, chaque fichier racine de l'ancien dossier `Galaxy Siege 3` vers le nouveau s'il manque ; aucun écrasement, ancien dossier conservé, second appel sans effet | `--verify-screens`, « migration du dossier utilisateur » (3 contrôles) |
| **Moyen** | Noms de planètes et libellés de carte figés dans la langue de la première génération | Cache statique `_name_data` unique et signature de modèle sans langue | Cache par langue active, signature incluant `DataStore.active_language`, reconstruction de `MapOverlay` sur changement de langue | `--verify-progress`, cas « noms de planètes localisés (RU) » |
| **Moyen** | Identité encore « Galaxy Siege 3 » dans `project.godot`, les exports Windows, la bannière, le viewer et les libellés Android ; éditeur Windows attribué à MyPlayYard | Métadonnées jamais mises à jour après le renommage | `project.godot`, `export_presets.cfg` (5 presets), `app.gd`, `audio.gd`, `viewer_ui.gd`, en-têtes `asset_weight_report.py`/`balance_matrix.py`, gardes `check_docs.py`/`check_export_hygiene.py`/`export_android_aab.sh` alignées | `check_docs.py`, `check_export_hygiene.py`, `--verify-screens` |
| **Faible** | Après rebase de la Faille, l'arc de bouclier et l'éclair Tesla restaient à l'ancienne position | `_extend_farm_world` décalait `effect.position` mais pas `effect.anchor`, ni `projectile.arc_points` | Décalage de l'ancre `shield_f` et de chaque point Tesla | `--verify-farm`, « ancre du bouclier et éclair Tesla décalés » |
| **Faible** | Le tutoriel pouvait consommer une touche lorsqu'il était masqué ou hors de l'arbre | `_unhandled_key_input` sans garde de visibilité, contrairement à `_unhandled_input` | Garde `_render_mode or not is_visible_in_tree()` | `--verify-screens`, « tutoriel hors de l'arbre : touche ignorée » |
| **Faible** | Documentation : totaux de tests et nombre de clés UI désalignés (5 040 au lieu de 5 049 après ajout, 346 au lieu de 386 clés) | Mises à jour manuelles partielles | Compteurs alignés dans les documents vérifiés et rapports publiés farm/screens | `check_counters.py`, `check_docs.py` |
| **Faible** | Test audio obsolète depuis le kit du 20 décembre : il attendait un souffle de bouche créé par `_consume_audio`, déplacé dans `WeaponSystem` | Refactor du kit sans mise à jour du test | Contrôle positif rétabli : `_emit_shot` crée exactement un souffle et un événement ; `_consume_audio` n'ajoute aucun effet et ne rejoue rien | `--verify-audio` 124/124 |

## 4. Problèmes réels encore ouverts (classés)

### Critique

| # | Problème | Preuve | Impact | Recommandation |
| --- | --- | --- | --- | --- |
| C1 | Ressources commerciales extraites encore embarquées (Galaxy Siege 3, Galaxy Siege 2, Space Arena) et historique Git public | `THIRD_PARTY_NOTICES.md`, `LICENSE`, `assets/` | Aucune distribution publique légale possible | Exécuter le plan de `ASSET_LICENSE_AUDIT.md` ; ne pas publier de nouveaux binaires |
| C2 | Aucune validation en exécution sur appareil/émulateur Android | `docs/audit/ANDROID.md`, rapports statiques seulement | Cycles de vie, tactile, safe area réelle, performances inconnus | Tester l'AAB sur appareil réel avant toute annonce Android |

### Élevé

| # | Problème | Preuve | Impact | Recommandation |
| --- | --- | --- | --- | --- |
| E1 | Aucune instrumentation FPS/mémoire ; seuls des plafonds existent (analyse par sous-système et protocole dans `TECHNICAL_ARCHITECTURE.md` §9) | `docs/audit/FUNCTIONS.md` F38 | Risque de régression de fluidité sur mobile modeste | Mesurer d'abord (`--bench-farm`, profilage Windows puis Android), optimiser ensuite |
| E2 | Le dépôt public expose déjà les APK/AAB/EXE et assets dans l'historique | `THIRD_PARTY_NOTICES.md` §3, §7 | Retrait d'un commit insuffisant | Réécriture d'historique ou nouveau dépôt propre après remplacement/licence |
| E3 | Aucune session humaine intégrale de jeu ni recette complète | `docs/audit/RECETTE.md` (« session humaine NON exécutée ») | Difficulté, lisibilité et ressenti non prouvés | Dérouler `docs/audit/RECETTE.md` sur Windows puis Android |

### Moyen

| # | Problème | Détail et localisation | Recommandation |
| --- | --- | --- | --- |
| M1 | `Router.goto` retire l'écran courant avant d'instancier le suivant | `scripts/autoload/router.gd` ; si l'instanciation échoue, l'écran est perdu | Instancier d'abord, puis remplacer ; test d'échec de route |
| M2 | `maxCompleted` peut être importé supérieur aux niveaux réellement terminés | `ship_state.gd:_load_progress` conserve la valeur sauvegardée pour compatibilité | Décider si c'est une compatibilité voulue ou une faille ; migration douce plutôt que troncature |
| M3 | `UxState.save_to` supprime la cible avant `rename` (aucun `.bak`) | `scripts/ux/ux_state.gd` | Utiliser le même schéma atomique que `ShipState` (écriture temporaire + backup + remplacement) |
| M4 | `Localizer._apply` écrit le fichier de langue sans passe atomique et sans `.bak` | `scripts/autoload/localizer.gd` | Écriture temporaire puis renommage ; garder le repli silencieux |
| M5 | L'écran de choix de langue n'utilise pas le socle safe area partagé, et certains helpers sont dupliqués | `language_select_screen.gd`, `hangar_screen.gd` | Factoriser dans `scripts/ui/` et couvrir en 20:9/21:9 |
| M6 | `GameController.cleanup()` ne libère pas explicitement un `Effects.new()` hors arbre | `game_controller.gd` | Vérifier la fuite au `--verbose` et libérer si confirmée |
| M7 | Les drapeaux CLI de développement ne sont pas gardés en build release | `scripts/main.gd` | Les désactiver hors `OS.is_debug_build()` ou hors mode test explicite |
| M8 | Comportements de soutien à confirmer : auto-soin (`enemy_alien.gd`), ALIENGUN du soutien sans salves (`support_wing.gd`), tirs du soutien comptés comme joueur (`projectile_system.gd`) | Audit de lecture | Trancher l'intention avant toute modification ; ne pas « corriger » vers l'AS3 à l'aveugle |
| M9 | Surtirs comptés dans `damage_dealt` (dégâts réellement appliqués non distingués de la demande) | `ProjectileSystem` / télémétrie | Décider de la définition de la statistique ; impacte l'affichage de fin de mission |
| M10 | Ressources de sauvegarde perfectibles : `paidPrice`/`crafted` peu bornés, `ShipConfigs` dupliqué et faiblement validé | `ship_state.gd` | Validation défensive dans une passe dédiée avec tests de rejet |
| M11 | Commentaire trompeur sur le supplément tardif (premier +1 à l'index 67, total +496) | `docs`/code | Corriger le commentaire sans toucher la formule |

### Faible

| # | Problème | Recommandation |
| --- | --- | --- |
| F1 | `hangar_screen.gd` duplique des helpers de zone sûre | Unifier avec `scripts/ui/android_safe_area.gd` |
| F2 | `Turoriel` : pas de test direct de la navigation manette dans tous les écrans | Étendre `--verify-screens` sans urgence |
| F3 | Certains documents d'étape contiennent encore des totaux historiques (5 039) | Les conserver comme historique daté ou les marquer obsolètes |
| F4 | Accessibilité : relecture native EN/FR/RU non faite | Relecture humaine des 386 + 101 clés et des 146 textes |

### Améliorations facultatives (préférences, pas des défauts)

- Découper `game_controller.gd` (901 lignes) en sous-systèmes si le rythme de
  développement l'exige, sans refonte globale.
- Générer les tables de constantes de géométrie à partir d'une source unique.
- Ajouter un menu de configuration des commandes tactiles depuis le menu
  principal. Ces points ne bloquent pas la jouabilité actuelle.

## 5. Équilibrage et cohérence (constat, sans modification)

- 128 niveaux audités ; 60 overrides reproductibles ; indice de difficulté
  maximal ramené de 35,21 à 5,33 ; 0 niveau au-dessus de 5,5 ; 0 niveau tardif
  sous 0,20 ; 0 répétition d'archétype triple non variée
  (`docs/audit/BALANCE.md`).
- Budget effectif cumulé : 13 473 cristaux (11 387 de base + 496 tardif +
  1 590 de bonus de boss) ; paliers cosmétiques à 3 800 cristaux.
- Les armes gardent des identités distinctes (RIFFLE polyvalent, LASER à
  faisceau chargé, ROCKET lourd mono-cible ciblant le plus gros ennemi, 60
  perforant, 61 éventail court non guidé, 62 chaîne instantanée, 35 multi-balles,
  36 plasma, 50 fabriqué à formule R/G/B).
- Aucun équilibrage n'a été modifié pendant cette passe. Les améliorations
  d'équilibrage proposées sont dans `FEATURES_ROADMAP.md` et attendent une
  validation.

## 6. Vérifications exécutées les 21 et 23 décembre 2026

- Les 15 suites ont été relancées après corrections (les 12 suites non
  touchées avec les rapports de la passe, les 3 suites modifiées relancées) :
  `--verify-game` (1 189), `--verify-farm` (192),
  `--verify-progress` (371), `--verify-reward-recovery` (71),
  `--verify-screens` (685), `--verify-ship` (310), `--verify-hangar-ui` (456),
  `--verify-ui-geometry` (69), `--verify-modules` (59), `--verify-map-nav`
  (123), `--verify-crystal-return` (275), `--verify-user-path` (134),
  `--verify-audio` (124), `--verify-enemies` (903), `--verify-generators` (93),
  toutes avec code de sortie 0 et 0 échec, soit **15 suites, 5 054 contrôles**
  (5 040 avant cette passe, +14 contrôles).
- Les scripts de garde ont été exécutés dans la même passe de validation (voir
  `TESTING.md` et `CHANGELOG.md`).
- L'AAB release Reborn a été réexporté le 23 décembre 2026 en code 1010
  (160 714 551 o, SHA-256
  `322ec5fa78bfccb5c100987a38db7ac8db90705b098f084847a48585e03b1318`),
  signé avec la clé de test locale et contrôlé statiquement
  (`bundletool validate`, `jarsigner -verify`, manifeste) ; il embarque les
  sources du 23 décembre 2026 (écritures atomiques, pause audio, 53 boutons HD,
  réorganisation des dossiers, écran de chargement sans vidéo, `Data/texts_fr.json`
  en LF conforme au manifeste). Aucun test Android réel n'a été exécuté.
- Aucun test de rendu fenêtré, aucun test Android réel, aucune écoute audio
  complète, aucune mesure de FPS n'ont été réalisés dans cette passe.

## 7. Fichiers modifiés pendant cette passe

- Code : `scripts/game/game_projectile.gd`, `scripts/game/game_screen.gd`,
  `scripts/game/game_controller.gd`, `scripts/ux/tutorial_overlay.gd`,
  `scripts/progression/map_model.gd`, `scripts/progression/map_overlay.gd`,
  `scripts/autoload/app.gd`, `scripts/autoload/audio.gd`,
  `scripts/viewer/viewer_ui.gd`.
- Tests : `scripts/game/game_tests.gd`,
  `scripts/game/reward_recovery_tests.gd`, `scripts/farm/farm_tests.gd`,
  `scripts/progression/progress_tests.gd`, `scripts/menu/menu_tests.gd`,
  `scripts/audio/audio_tests.gd`.
- Configuration et outils : `project.godot`, `export_presets.cfg`,
  `tools/check_docs.py`, `tools/check_export_hygiene.py`,
  `tools/export_android_aab.sh`, `tools/asset_weight_report.py`,
  `tools/balance_matrix.py`.
- Documentation : guides du projet (`docs/PROJECT_VISION.md`,
  `docs/DESIGN_DECISIONS.md`, `docs/AUDIT-SYNTHESE.md`,
  `docs/GAMEPLAY_SYSTEMS.md`, `docs/FEATURES_ROADMAP.md`,
  `docs/TECHNICAL_ARCHITECTURE.md`, `docs/TESTING.md`,
  `docs/ASSET_LICENSE_AUDIT.md`) et `CHANGELOG.md` à la racine, compteurs de
  `docs/TECHNICAL.md`,
  `docs/COMPARAISON-ORIGINAL-RECONSTRUCTION.md`, `docs/audit/*.md`,
  `docs/STEP10.md`, rapports publiés farm/screens.

## 8. Bilan par phase (10 rubriques)

| Rubrique | Phase 1 — Audit et cadrage | Phase 2 — Correctifs gameplay/UI | Phase 3 — Identité, compatibilité, durcissement | Phase 4 — Documentation et vérifications |
| --- | --- | --- | --- | --- |
| Analysé | Dépôt complet, 178 scripts, 21 scènes, 18 JSON racine, docs existants, licences | Projectile CABIN_2, reprise de récompense, minuterie Faille, rebase Faille, tutoriel, noms localisés | `user://` après renommage, test audio, gel par la pause, identité restante (viewer, en-têtes d'outils) | Inventaire `data/`, compteurs, performances par sous-système, axes demandés non couverts |
| Amélioré | 9 documents racine en français, distinctions livré/proposé | 6 correctifs ciblés, sans toucher équilibrage/économie/progression | Migration sans perte des profils, test audio positif, preuve de pause, identité « Reborn » complétée | Inventaire exact, feuille de route P1–P10 + axes A1–A5, bilan de perf sans mesure inventée |
| Fichiers | 9 `.md` racine ; `README` inchangé | `game_projectile.gd`, `game_screen.gd`, `game_controller.gd`, `tutorial_overlay.gd`, `map_model.gd`, `map_overlay.gd` | `app.gd`, `audio.gd`, `viewer_ui.gd`, `project.godot`, `export_presets.cfg`, outils, tests | Les 9 docs racine, `docs/TECHNICAL.md`, `docs/COMPARAISON`, `docs/audit/*`, rapports publiés |
| Bugs | Aucun code modifié | 6 défauts corrigés | 1 régression critique évitée (profils `user://`), 1 test affaibli renforcé, 1 preuve manquante ajoutée | Compteurs et inventaire de données alignés |
| Fonctionnalités | Aucune | Aucune nouvelle règle ; seuls des bugs sont corrigés | Aucune ; compatibilité et identité seulement | P1–P10 et A1–A5 restent **proposés**, aucun code de gameplay |
| Tests | Stratégie existante relue | +9 contrôles (jeu 4, Faille 2, progression 1, reprise 1, écrans 1) | +5 contrôles (écrans 3 migration, Faille 1 pause, audio 1 souffle) | 15 suites relancées/alignées, +2 048 contrôles d'audit hors total |
| Résultats | 15 suites, 5 040 contrôles avant la passe | 15 suites, 5 049 contrôles, 0 échec | 15 suites, 5 054 contrôles, 0 échec | `check_docs`, `check_counters`, `check_export_hygiene`, `asset_weight_report` OK |
| Régressions | Aucune | Aucune détectée par les suites | Aucune ; migration testée et non destructive | Aucune |
| Problèmes restants | Licences, Android réel, performance non mesurée, recette humaine | Mêmes limites ; pause non couverte (corrigée en phase 3) | Mêmes limites ; artefacts à réexporter pour le nouveau libellé | Mêmes limites ; dette documentaire de redondance non refondue |
| Recommandations | Lire `PROJECT_VISION` et `DESIGN_DECISIONS` avant de coder | Trancher M8/M9 avant toute mécanique | Mesurer avant d'optimiser ; valider Android réel | Faire la recette humaine, puis choisir P1/P2/P10 ou A1–A5 après validation |

## 9. Ce qui reste recommandé en priorité

1. Trancher les questions de conception M8/M9 et valider une session humaine
   (recette) avant toute nouvelle mécanique.
2. Sécuriser les robustesses de sauvegarde et de routeur (M1–M4) avec tests.
3. Instrumenter les performances sur Windows puis Android réel (E1, C2).
4. Traiter le risque licences (C1/E2) avant toute diffusion.
5. Puis seulement, piocher dans `FEATURES_ROADMAP.md` par ordre de valeur.
