# Changelog — Galaxy Siege: Reborn

Format inspiré de Keep a Changelog, dates en français (AAAA-MM-JJ).
Ce fichier distingue les changements livrés dans l'arbre de travail de ceux
des passes antérieures documentées.

## [Non publié] — 2026-12-23

Lots 1 à 4 du diagnostic Phase A : sauvegardes et états atomiques avec pause
audio Android, `README.md` et alignement documentaire, workflow GitHub Actions,
nettoyage du code vidéo mort, de la version et d'apktool.

### Ajouté

- `README.md` : présentation, lancement, tests, exports, sauvegardes,
  structure, documentation et limites de licence.
- `.github/workflows/verify.yml` : workflow GitHub Actions (push `main` et
  `refonte-mobile-2026-12-19`, pull requests, lancement manuel) qui installe
  Godot 4.7.2 sous Linux et rejoue `tools/verify_all.sh` ; première exécution
  à confirmer sur GitHub.
- `App.write_text_atomic()` : écriture `.tmp` puis renommage, ancienne version
  conservée en `.bak`, remise en place en cas d'échec.
- Tests : réglages audio atomiques et pause d'application (6 contrôles
  `--verify-audio`), écritures atomiques UX et langue et échec de renommage
  sans perte de cible (4 contrôles `--verify-screens`) ; total **15 suites, 5 058 contrôles, 0 échec**.

### Modifié

- `UxState.save_to()`, `Localizer._apply()` et `Audio._save_settings()`
  utilisent l'écriture atomique ; la cible n'est plus supprimée avant le
  renommage.
- `Audio` met la musique et les effets en pause sur
  `NOTIFICATION_APPLICATION_PAUSED`, bloque les nouveaux effets, puis reprend
  sur `NOTIFICATION_APPLICATION_RESUMED` (combiné à la perte de focus).
- Documentation alignée : compteurs 5 058, `--verify-screens` 683,
  `--verify-audio` 130 ; `RECETTE.md`, `WINDOWS.md`, `ANDROID.md` et
  `RELEASE.md` ne présentent plus la vidéo `loading.ogv` (retirée des sources
  le 21 décembre 2026) comme un contenu courant ; les artefacts du 20-21
  décembre qui l'embarquent restent historiques.

### Lot 4 — nettoyage du code vidéo mort, de la version et d'apktool

- `scripts/menu/loading_screen.gd` : suppression de `VIDEO_PATH`, `VIDEO_SIZE`,
  `AUDIO_FADE_SECONDS`, du `VideoStreamPlayer` et du fondu audio ; l'écran
  garde le titre en fondu et le délai de sortie de 2 s.
- `App.VERSION` alignée sur `project.godot` (`0.10.0`) ; un contrôle de
  `--verify-screens` vérifie l'alignement.
- `tools/apktool.jar` retiré du suivi Git (copie locale conservée, ignorée par
  `.gitignore`) ; `tools/check_export_hygiene.py` contrôle désormais aussi ce
  fichier suivi ; notices et compteurs alignés.
- Tests : `--verify-screens` 683 contrôles (+1 garde de version, −7 contrôles
  de l'écran de chargement après retrait du code vidéo mort, remplacés par des
  contrôles ciblés sur l'absence de code vidéo, le titre en 20:9 et sa
  visibilité jusqu'à la fin) ; 15 suites, **5 058 contrôles, 0 échec**.

Aucun nouvel exe Windows ni AAB Android n'a été exporté dans cette passe.

## [Non publié] — 2026-12-21

Passe de compréhension, d'audit et de durcissement sur la base
`refonte-mobile-2026-12-19` (HEAD `e7f4c288`). **Aucun commit ni push n'a été
effectué dans cette passe.** Aucun changement d'équilibrage, d'économie ou de
progression.

### Documentation (nouveaux documents racine)

- `PROJECT_VISION.md` : vision Reborn, systèmes fondamentaux, nouveautés,
  décisions à préserver, classification A/B/C/D, questions ouvertes.
- `DESIGN_DECISIONS.md` : registre DD-001 à DD-030 (décisions actées,
  non prises, règles de décision).
- `AUDIT.md` : audit technique et produit classé par priorité, correctifs de
  la passe, dettes restantes, recommandations.
- `GAMEPLAY_SYSTEMS.md` : règles réelles (construction, 20 modules, combat,
  ennemis/boss, économie, Faille, interface, langues).
- `FEATURES_ROADMAP.md` : propositions P1 à P10 argumentées sur 7 critères et
  axes complémentaires A1 à A5 (équipements rares, capacités actives, missions
  particulières, récompenses alternatives, événements dynamiques), strictement
  non implémentés, plus questions à trancher.
- `TECHNICAL_ARCHITECTURE.md` : autoloads, dossiers, flux, données,
  sauvegardes, exports, dettes techniques.
- `TESTING.md` : stratégie, compteurs, nouveaux tests, commandes, limites.
- `CHANGELOG.md` : ce fichier.
- `ASSET_LICENSE_AUDIT.md` : inventaire des licences et plan de transition.

### Corrigé

- **Combat** : un projectile guidé ou une roquette qui inflige 1 dégât à un
  vaisseau équipé de CABIN_2 pouvait rester collé à sa cible quand le tir était
  ignoré (25 %). Le contact consomme désormais toujours le projectile, comme
  `Bullet.as`/`Rocket.as` retirent le projectile au contact.
- **Reprise de récompense** : la musique de victoire et l'horloge du panneau
  sont rejouées quand un choix en attente est restauré après redémarrage.
- **Faille** : la confirmation d'extraction dure 2,5 s en temps simulé
  (150 pas de 1/60 s), indépendamment des FPS, et est gelée par la pause
  (vérifié par un vrai passage `_set_paused`/`_process`).
- **Faille** : l'extension du monde décale aussi l'ancre des arcs de bouclier
  `shield_f` et tous les points des éclairs Tesla en cours.
- **Tutoriel** : les touches sont ignorées lorsque la surcouche est hors de
  l'arbre visible ou en mode rendu.
- **Langues** : les noms de planètes et le modèle de carte suivent la langue
  active ; cache par langue et reconstruction de la carte sur changement de
  langue.
- **Identité** : `project.godot` (nom, description), `export_presets.cfg`
  (`product_name`/`file_description` Windows, `package/name` Android ×3,
  `company_name` Windows retiré, copyright neutralisé), bannière `App`, en-tête
  `Audio`, viewer et en-têtes des rapports de poids/équilibrage utilisent
  « Galaxy Siege: Reborn ». Les gardes `tools/check_docs.py`,
  `tools/check_export_hygiene.py` et `tools/export_android_aab.sh` attendent le
  nouveau libellé Android.
- **Compatibilité des sauvegardes** : le renommage change le dossier `user://`
  dérivé par Godot. `App` copie désormais au démarrage, hors mode test, les
  fichiers racine absents de l'ancien dossier « Galaxy Siege 3 » vers le
  nouveau (« Galaxy Siege- Reborn » sous Windows), sans écraser ni supprimer
  l'existant et sans recopier au second lancement.
- **Documentation** : compteurs de tests alignés sur les rapports réels
  (5 054 contrôles ; jeu 1 189, farm 192, progression 371, reprise 71, écrans
  685, audio 124) et nombre de clés UI corrigé (386 au lieu de 346) dans les
  documents concernés ; rapports publiés farm et screens recopiés.

### Ajouté (tests)

- 14 contrôles de non-régression : 4 dans `--verify-game`, 3 dans
  `--verify-farm` (dont le gel par la pause), 1 dans `--verify-progress`,
  1 dans `--verify-reward-recovery`, 4 dans `--verify-screens` (dont 3 pour la
  migration du dossier utilisateur), 1 dans `--verify-audio` (souffle de bouche
  positif). Total : 15 suites, **5 054 contrôles**, 0 échec.
- `--verify-audio` : contrôle obsolète corrigé et renforcé (le souffle de
  bouche est créé par `WeaponSystem._emit_shot` depuis le kit du 20 décembre) ;
  la suite vérifie maintenant le chemin positif et qu'aucun effet n'est ajouté
  par `_consume_audio`. 124 contrôles, 0 échec.

### Export Android

- AAB release Reborn réexporté le 21 décembre 2026 en versionCode 1009 :
  `build/android/GalaxySiegeReborn-0.10.0-release.aab` (159 132 753 o, SHA-256
  `af0e167231b63bdb7b9b04fcb4306977b2b4058e45471b8b3de9f71c6999cdca`),
  package `galaxysiegereborn.apk`, nom affiché `Galaxy Siege: Reborn`, signé
  avec la clé de test locale, contrôles statiques `bundletool`/`jarsigner` OK.
  Il embarque le kit lance-roquettes complet, la migration du dossier `user://`,
  le libellé « Galaxy Siege: Reborn » et les correctifs d'audit. L'APK universel
  (code 1005) et l'exe Windows du 20 décembre 2026 ne sont pas réexportés.
- `export_presets.cfg` : `version/code` des trois presets Android passé de 1008
  à 1009.

### Fichiers modifiés

- Code : `scripts/game/game_projectile.gd`, `scripts/game/game_screen.gd`,
  `scripts/game/game_controller.gd`, `scripts/ux/tutorial_overlay.gd`,
  `scripts/progression/map_model.gd`, `scripts/progression/map_overlay.gd`,
  `scripts/autoload/app.gd`, `scripts/autoload/audio.gd`,
  `scripts/viewer/viewer_ui.gd`.
- Tests : `scripts/game/game_tests.gd`,
  `scripts/game/reward_recovery_tests.gd`, `scripts/farm/farm_tests.gd`,
  `scripts/progression/progress_tests.gd`, `scripts/menu/menu_tests.gd`,
  `scripts/audio/audio_tests.gd`.
- Configuration/outils : `project.godot`, `export_presets.cfg`,
  `tools/check_docs.py`, `tools/check_export_hygiene.py`,
  `tools/export_android_aab.sh`, `tools/asset_weight_report.py`,
  `tools/balance_matrix.py`.
- Docs : 9 documents racine, `docs/TECHNICAL.md`,
  `docs/COMPARAISON-ORIGINAL-RECONSTRUCTION.md`, `docs/audit/RELEASE.md`,
  `docs/audit/WINDOWS.md`, `docs/audit/RECETTE.md`, `docs/audit/BALANCE.md`,
  `docs/audit/GAMEPLAY.md`, `docs/audit/FUNCTIONS.md`,
  `docs/audit/ANOMALIES.md`, `docs/audit/ANDROID.md`,
  `docs/audit/LIMITATIONS.md`, `docs/STEP10.md`,
  `docs/renders/farm/verify-report.json`, `docs/renders/screens/verify-report.json`,
  `docs/renders/compare/report.json` (fraîcheur du garde-fou visuel),
  `docs/BALANCE-MATRIX.md`, `docs/balance-matrix.json`,
  `docs/balance-matrix.csv` (en-tête mis à jour, valeurs inchangées),
  `docs/APP-WEIGHT-REPORT.md`, `docs/asset-weight-report.json` (régénérés par
  `tools/asset_weight_report.py`).

### Non fait / limites

- Aucun test sur appareil ou émulateur Android ; aucun rendu fenêtré relancé
  dans cette passe ; aucune mesure de performance ; session humaine non jouée.
- L'APK universel Reborn (code 1005) et l'exe Windows du 20 décembre 2026 ne
  sont pas réexportés ; l'AAB 1009 remplace l'export 1008 comme artefact
  Android courant. Aucun APK debug n'est produit.
- Les assets tiers restent non distribuables (voir `ASSET_LICENSE_AUDIT.md`).

## Passes antérieures (repères documentés)

### 2026-12-20 — Kit lance-roquettes et finitions

- Kit graphique complet du lance-roquettes (module 30, 20 niveaux, boîtiers,
  flamme, roquettes en vol), tourelles 60/61/62, captures de jeu dédiées,
  documentation `docs/ROCKET-LAUNCHER-KIT.md`.
- Récompense de boss adaptée, écran de fin de mission refondu (modèle + skin),
  audit visuel strict, 36 captures de jeu figées.
- AAB release Reborn code 1008 (clé de test, remplacé par le code 1009) et contrôles statiques Android.

### 2026-12-19 — Extension Reborn, rôles, boss, historique, Faille

- Rôles d'ennemis télégraphiés et boss à trois paliers avec vulnérabilité et
  récompense adaptée.
- Environnements de niveau : astéroïdes, turbulence, gravité.
- Faille à montée sans fin, banque/extraction, défi quotidien hors ligne.
- Historique économique (`ShipState` v6, 100 entrées), records de carrière,
  panneau de fin enrichi, tutoriel et choix de langue au premier lancement.
- Équilibrage : supplément tardif (+496), paliers cosmétiques 3 800, tirage
  HEAL/CALL/NUKE, 60 overrides de niveaux, matrice d'équilibrage.
- Icône et planètes originales générées ; identité visuelle Reborn.

### 2026-12-15 au 2026-12-16 — Stabilisation et builds

- Sauvegarde renforcée (migration, `.bak`, export/import SHA-256), tests
  mobile 20:9/21:9/safe area, corrections d'écrans, build Windows release
  autonome reconstruit.

### 2026-12-01 — Premier build Android

- APK Godot signé avec clé de test, vérification statique de signature ;
  aucun test sur appareil.
