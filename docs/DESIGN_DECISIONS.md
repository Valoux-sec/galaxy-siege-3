# Galaxy Siege: Reborn — Registre des décisions de conception

Date : 21 décembre 2026. Ce registre conserve la trace des décisions déjà
inscrites dans le projet et de celles prises pendant la passe du 21 décembre
2026. Une décision « actée » est appliquée et testée ; une décision
« proposée » attend une validation explicite et n'est pas implémentée.

## 1. Décisions structurantes déjà présentes (à ne pas remettre en cause)

| ID | Décision | Statut | Preuve dans le dépôt | Pourquoi elle est volontaire |
| --- | --- | --- | --- | --- |
| DD-001 | Reborn est un nouvel épisode, pas un remake de Galaxy Siege 3 | Actée | `PROJECT_VISION.md`, `main_menu_geometry.gd:LOGO_TEXT`, `project.godot` | Les différences avec l'AS3 sont des choix de conception, pas des écarts à corriger |
| DD-002 | Aucun achat intégré, publicité, IAP, Google Play Games ni classement en ligne | Actée | `docs/audit/FUNCTIONS.md` F30/F33, `data/modules.json` (premium sans prix local) | Version hors ligne, sans dépendance à un service tiers |
| DD-003 | Les modules premium existants restent non achetables en cristaux | Actée | `data/modules.json`, `scripts/shop/*`, `docs/EXTENSION-ETUDE.md` | Évite de modifier l'économie et la progression sans décision produit |
| DD-004 | La connexité du vaisseau est un diagnostic non bloquant | Actée | `scripts/ship/ship_state.gd:validate_ship`, `docs/COMPARAISON` §3 | Reprend le comportement de `Hangar.shipIsWrong` |
| DD-005 | Quatre modules de départ : FUEL 5, RIFFLE 10, LASER 15, GRABBER 25 | Actée | `data/modules.json > startingUnlocks` | Point de départ économique d'origine |
| DD-006 | 128 niveaux sur une carte continue de x=0 à x=127, y de −2 à +2 | Actée | `scripts/progression/map_model.gd`, `data/levels.json` | Structure de campagne de la franchise |
| DD-007 | Rôles d'ennemis télégraphiés et boss à trois paliers | Actée | `game/enemy_alien.gd`, `enemy_boss.gd`, `docs/audit/GAMEPLAY.md` | Enrichissement Reborn : lisibilité et variété tactique |
| DD-008 | Trois environnements de niveau (astéroïdes, turbulence, gravité) | Actée | `scripts/game/level_environment.gd`, `--verify-game` | Variété des missions sans refonte du moteur |
| DD-009 | Faille : montée sans fin, banque, extraction confirmée, butin perdu à moitié en cas de destruction | Actée | `scripts/farm/*`, `game_screen.gd`, `farm_tests.gd` | Boucle de risque/récompense originale, sans toucher à la campagne |
| DD-010 | Défi quotidien hors ligne : une tentative par jour, 5 cristaux par vague, plafond 25 | Actée | `scripts/progression/daily_challenge.gd`, `ship_state.gd` | Rejouabilité déterministe sans serveur |
| DD-011 | Trois configurations de vaisseau par profil, chargement transactionnel | Actée | `scripts/ship/ship_state.gd`, tests `--verify-ship` | Confort de construction sans changer les règles |
| DD-012 | Onglet Historique économique : schéma v6, 100 entrées, 9 types, 4 monnaies | Actée | `scripts/ship/ship_state.gd`, `--verify-ship`, `--verify-screens` | Lisibilité de l'économie et traçabilité des opérations |
| DD-013 | Courbe de récompense avec supplément tardif `+max(0,(niveau−63)//4)` (+496) et overrides de niveaux | Actée | `scripts/progression/progress_rules.gd`, `data/levels.json`, `docs/BALANCE-MATRIX.md` | Équilibrage validé par simulation, non modifié par cette passe |
| DD-014 | Paliers cosmétiques du vaisseau à 3 800 cristaux ; budget effectif 13 473 cristaux | Actée | `docs/BALANCE-MATRIX.md`, `docs/EXTENSION-ETUDE.md` | Objectif économique central |
| DD-015 | Écran de fin de mission fondé sur `GameState` réel, cartes sélectionnables et une seule validation | Actée | `scripts/game/win_panel_model.gd`, `game_win_skin.gd`, `--verify-game` | Finition et lisibilité de la récompense |
| DD-016 | Langues EN/FR/RU : 146 textes de données, 386 libellés UI, 101 UX ; choix au premier lancement | Actée | `data/texts*.json`, `ui_texts.json`, `ux_texts.json`, `localizer.gd` | Accessibilité multilingue complète |
| DD-017 | La maquette HTML5 (`archive/web-prototype/game.js`) n'est pas la cible du jeu Godot | Actée | `docs/COMPARAISON` §4, `project.godot` | Deux étapes de développement, pas deux versions à maintenir |
| DD-018 | Plafonds de sécurité mobile : 512 projectiles, 130 ennemis par vague, redessin du hangar 30 i/s | Actée | `projectile_system.gd`, `enemy_system.gd`, `hangar_screen.gd` | Protéger les appareils modestes sans preuve de FPS |
| DD-019 | Les sauvegardes existantes sont préservées ; la lecture est tolérante et l'import transactionnel | Actée | `ship_state.gd`, `scripts/settings/*`, `--verify-ship` | Ne jamais casser un profil joueur |
| DD-020 | Identité de jeu : « Galaxy Siege: Reborn » | Actée | `project.godot`, `export_presets.cfg`, `app.gd`, `main_menu_geometry.gd` | Nom corrigé par le propriétaire du projet (« Reborn », pas « REbornK ») |

## 2. Décisions prises pendant la passe du 21 décembre 2026

| ID | Décision | Statut | Mise en œuvre | Test |
| --- | --- | --- | --- | --- |
| DD-021 | Un projectile qui entre en contact avec une cible est consommé, même si les dégâts sont ignorés | Actée | `scripts/game/game_projectile.gd` : `finished = true` après `apply_projectile_damage` dans les branches balle non guidée, balle guidée et roquette | `--verify-game` « tir ignoré par CABIN_2 » (4 contrôles) |
| DD-022 | La reprise d'une récompense en attente rejoue la musique de victoire et réinitialise le panneau | Actée | `game_screen.gd:_start_victory_presentation()` appelé par `_on_phase_changed` (WON) et `_restore_pending_reward` | `--verify-reward-recovery` 71 contrôles (+1) |
| DD-023 | La confirmation d'extraction de la Faille est mesurée en secondes simulées et gelée par la pause | Actée | `game_screen.gd:_tick_farm_confirm(delta)`, appelée après le retour de pause ; 150 pas de 1/60 s = 2,5 s | `--verify-farm` « minuterie indépendante des FPS » et « gelée pendant la pause » (192 contrôles)
| DD-024 | L'extension du monde Faille décale aussi l'ancre des arcs de bouclier et les points des éclairs Tesla | Actée | `game_controller.gd:_extend_farm_world` | `--verify-farm` « ancre du bouclier et éclair Tesla décalés » |
| DD-025 | Le tutoriel ignore les touches lorsqu'il est en mode rendu ou hors de l'arbre visible | Actée | `tutorial_overlay.gd:_unhandled_key_input` | `--verify-screens` « tutoriel hors de l'arbre : touche ignorée » |
| DD-026 | Les noms de planètes et le modèle de carte suivent la langue active, avec cache par langue | Actée | `map_model.gd` (`_name_data_by_language`, signature avec `DataStore.active_language`), `map_overlay.gd` reconstruit le modèle sur `language_changed` | `--verify-progress` « noms de planètes localisés (RU) et retour à la langue d'origine » |
| DD-027 | Les métadonnées de projet, d'export et la bannière utilisent « Galaxy Siege: Reborn » ; l'éditeur Windows n'est plus attribué à MyPlayYard | Actée | `project.godot`, `export_presets.cfg` (Windows ×2, Android ×3), `app.gd`, `audio.gd`, `scripts/viewer/viewer_ui.gd`, `tools/check_docs.py`, `check_export_hygiene.py`, `export_android_aab.sh` | `check_docs.py`, `check_export_hygiene.py`, `--verify-screens` (migration) |
| DD-028 | Les compteurs documentaires et les clés UI publiées sont alignés sur les rapports réels (5 058 contrôles, 386 clés) | Actée | `docs/TECHNICAL.md`, `docs/COMPARAISON-ORIGINAL-RECONSTRUCTION.md`, `docs/audit/*`, `docs/STEP10.md`, rapports publiés farm/screens | `check_counters.py`, `check_docs.py` |
| DD-029 | Le renommage du projet ne casse pas les sauvegardes : les fichiers de l'ancien dossier `user://` « Galaxy Siege 3 » sont copiés au démarrage s'ils manquent, sans écrasement | Actée | `app.gd:migrate_legacy_user_data()` appelé dans `_ready()` hors mode test ; l'ancien dossier reste intact | `--verify-screens` « migration du dossier utilisateur » (3 contrôles) |
| DD-030 | Le test audio vérifie le souffle de bouche du côté positif (`WeaponSystem._emit_shot`) et l'absence de doublon côté `_consume_audio` | Actée | `scripts/audio/audio_tests.gd` : `_emit_shot` crée exactement un effet, `_consume_audio` n'en ajoute aucun | `--verify-audio` 130 contrôles |
| DD-031 | Les préférences UX, de langue et audio utilisent l'écriture atomique partagée | Actée | `app.gd:write_text_atomic` ; `ux_state.gd:save_to`, `localizer.gd:_apply`, `audio.gd:_save_settings` | `--verify-screens` (4 contrôles), `--verify-audio` (2 contrôles) |
| DD-032 | La musique et les effets se gèlent quand l'application passe en arrière-plan | Actée | `audio.gd:set_app_paused` via `NOTIFICATION_APPLICATION_PAUSED`/`RESUMED` | `--verify-audio` (4 contrôles) |

## 3. Décisions explicitement non prises (hors autonomie sans validation)

Ces points modifieraient l'identité, l'équilibrage ou la progression ; ils
restent documentés dans `AUDIT-SYNTHESE.md` et `FEATURES_ROADMAP.md` :

- Modifier les PV, dégâts, prix, cadences, récompenses ou overrides de niveaux.
- Réintroduire les modules premium dans l'économie en cristaux ou ajouter un IAP.
- Changer la formule de récompense, le supplément tardif ou le plafond de la
  Faille.
- Supprimer ou remplacer les rôles télégraphiés, les paliers de boss, les
  environnements ou l'historique économique.
- Corriger le comportement du soutien (auto-soin, ALIENGUN sans salve) avant
  confirmation de son intention de conception.
- Tronquer `maxCompleted` d'anciennes sauvegardes sans stratégie de migration.
- Remplacer les assets tiers ou réécrire l'historique Git (voir
  `ASSET_LICENSE_AUDIT.md`).

## 4. Règles de décision pour la suite

1. Toute modification de gameplay doit être précédée d'un constat dans `AUDIT-SYNTHESE.md`
   et d'une fiche dans `DESIGN_DECISIONS.md` ou `FEATURES_ROADMAP.md`.
2. Un changement d'équilibrage exige une simulation ou une mesure avant/après
   (`tools/balance_matrix.py`, `--balance-sim`) et une validation du propriétaire.
3. Une correction de bug ne doit pas changer une intention de conception : en
   cas de doute, elle est proposée, pas appliquée.
4. Un test de non-régression accompagne toute correction de logique.
5. Les sauvegardes ne sont jamais invalidées : ajouter une migration, pas une
   rupture de format.
