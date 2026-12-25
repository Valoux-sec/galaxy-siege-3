# Galaxy Siege: Reborn — Architecture technique

Date : 21 décembre 2026. Description de l'architecture **telle qu'implémentée**
dans le dépôt Godot. Ce document ne propose pas de refonte globale : il expose
les fondations, les points forts et les dettes techniques classées par risque
(voir `AUDIT-SYNTHESE.md`).

## 1. Vue d'ensemble

| Élément | Valeur |
| --- | --- |
| Moteur | Godot 4.7.2 stable, rendu `GL Compatibility` |
| Langage | GDScript (178 fichiers `.gd`), 21 scènes `.tscn` |
| Nom du projet | `Galaxy Siege: Reborn` (`project.godot`) |
| Scène principale | `res://scenes/main.tscn` |
| Version | `0.10.0` (code Android 1010) |
| Plateformes ciblées | Windows (2 presets), Android (3 presets) ; pas de cible web/navigateur pour la version Godot |
| Données | 18 JSON racine dans `data/` (12 chargés par `DataStore`, 2 surcouches, 4 annexes) + 11 JSON dans `data/ui/` |
| Tests | 15 suites headless + audit des niveaux + rendus comparés |

La maquette HTML5 historique (`archive/web-prototype/`) n'est pas
utilisée par Godot et n'est pas maintenue en parallèle : c'est une étape de
développement antérieure.

## 2. Autoloads et responsabilités

| Autoload | Fichier | Rôle |
| --- | --- | --- |
| `App` | `scripts/autoload/app.gd` | Mode test/rendu, drapeaux CLI `--verify-*`, chemins de rapports (`build/reports` ou `GS3_REPORT_DIR`), constantes de scène (`STAGE_SIZE`) et de captures |
| `DataStore` | `scripts/autoload/data_store.gd` | Chargement et validation des 12 JSON, manifeste et empreintes, cache de textes par langue, accès modules/niveaux/textures/scènes |
| `Localizer` | `scripts/autoload/localizer.gd` | Langue active EN/FR/RU, persistance `user://galaxy_siege_locale.json`, signal `language_changed` |
| `GeneratorAssets` | `scripts/autoload/generator_assets.gd` | Accès aux textures et assemblages générés (aliens, modules, roquettes) |
| `Router` | `scripts/autoload/router.gd` | Navigation entre scènes (`language_select`, `main_menu`, `hangar`, `map`, `game`, `farm`, `shop`, `craft`, `trophies`, `winroom`, `details`, `records`, `settings`, `viewer`) et paramètres de route |
| `Audio` | `scripts/autoload/audio.gd` | Catalogue audio (65 sons), musiques de scène et variantes de niveau, polyphonie 16 voix / 3 par identifiant, fondu, ducking modal |
| `UxState` | `scripts/ux/ux_state.gd` | État UX persistant (`user://galaxy_siege_ux.json`) : tutoriel, modules vus dans la boutique |

Dépendances entre couches : les écrans et contrôleurs lisent `DataStore`/`Router`
via les autoloads ; les modèles (`ShipState`, `MapModel`, `ProgressRules`,
`ShipStats`, `GameState`) restent des classes de données testables sans arbre
de scène lorsque c'est possible.

## 3. Organisation du code

| Dossier | Scripts | Contenu |
| --- | ---: | --- |
| `scripts/autoload/` | 6 | Services globaux (App, DataStore, Localizer, GeneratorAssets, Router, Audio) |
| `scripts/game/` | 58 | Contrôleur de partie, état, vaisseau runtime, armes, projectiles, collisions, santé, ennemis, boss, environnements, effets, écran de jeu et HUD, modèle/skin de fin de mission, tests jeu |
| `scripts/ship/` | 7 | `ShipState` (profil, modules, sauvegarde v6, économie, historique, configurations, trophées), `ModuleCatalog`, `ShipStats`, tests |
| `scripts/hangar/` | 10 | Écran hangar, géométrie, overlay, interactions, popups conteneur |
| `scripts/menu/` | 33 | Menu principal, carte, sélection de langue, chargement, réglages, trophées, winroom, records, details, géométries et tests d'écrans |
| `scripts/progression/` | 11 | `MapModel`, `ProgressRules`, `CrewGeneration`, `DailyChallenge`, overlay carte, tests progression et navigation |
| `scripts/farm/` | 3 | Directeur Faille, tests Faille |
| `scripts/craft/` | 5 | Atelier de fabrication |
| `scripts/shop/` | 5 | Boutique et peau de boutique |
| `scripts/settings/` | 5 | Réglages et import/export de sauvegarde |
| `scripts/ui/` | 9 | Socle d'interface : layout de stage, safe area Android, thème, composants |
| `scripts/ux/` | 7 | `UxState`, guide, tutoriel, textes, infobulles, thème UX |
| `scripts/audio/` | 2 | Catalogue audio et tests audio |
| `scripts/generators/` | 5 | `AS3Random`, générateurs de textures/aliens/modules/roquettes |
| `scripts/audit/` | 2 | Audit des 128 niveaux, simulation d'équilibrage |
| `scripts/render/` | 1 | Rendu et captures |
| `scripts/viewer/` | 8 | Outils de visualisation (module lab, viewer) |

Zones à forte concentration : `game_controller.gd` (901 lignes) orchestre la
boucle de jeu ; `ship_state.gd` (2 419 lignes) cumule profil, validation,
sauvegarde, économie, historique, configurations et trophées. Ces fichiers sont
stables et testés ; un découpage n'est justifié que par un besoin concret.

## 4. Flux d'exécution

### 4.1 Démarrage

`scenes/main.tscn` → `scripts/main.gd` → `App` (drapeaux CLI éventuels, puis
migration éventuelle du dossier utilisateur) → `Localizer` (langue stockée ou
locale système) → chargement éventuel de `UxState` → `Router.goto(...)` vers
`language_select` au premier lancement, sinon `main_menu` / chargement.

En mode test/rendu, la langue est fixée à l'anglais, la migration du dossier
réel n'est pas exécutée et les fichiers réels de profil/langue/UX ne sont ni
lus ni modifiés.

### 4.2 Partie

`GameScreen.setup(params)` crée ou reprend un `GameController` :

- **campagne** : `GameController.setup(state, x, y, ...)` charge le niveau via
  `LevelManager`, configure `GameState`, `ShipController`, `EnemySystem`,
  `LevelEnvironment`, `ProjectileSystem`, `WeaponSystem`, `HealthSystem`,
  `GameEffect`/`Effects` ;
- **reprise d'une récompense** : le niveau est rechargé sans nouvelle tentative,
  puis `_restore_pending_reward()` rétablit phase `WON`, rapport, butin stocké,
  options et présentation de victoire ;
- **Faille** : `setup_farm(state, seed)` charge un niveau ouvert dédié et un
  directeur infini ;
- **défi quotidien** : Faille avec graine/date dérivées de la date locale.

`GameController.step()` s'exécute à pas fixe (1/60 s) :

1. extension éventuelle du monde Faille (`_extend_farm_world`) ;
2. incrément du temps, entrées, déplacement du vaisseau ;
3. tourelles et création des projectiles ;
4. mise à jour des ennemis et du boss ;
5. collisions/projectiles et effets ;
6. modules spéciaux, ennemis post-projectiles, régénération des boucliers ;
7. environnement du niveau, objectif (hors Faille), caméra.

`GameScreen._process(delta)` accumule le temps réel, exécute au maximum
`MAX_CATCHUP` pas par frame, consomme les événements audio et met à jour les
effets/HUD. Les entrées clavier, souris, tactile et manette convergent vers
`GameController.set_input`.

### 4.3 Boucle HUD et rendu

`GameView` dessine le monde (terrain, vaisseau, modules, projectiles, ennemis,
effets) à partir du contrôleur ; `GameUI` dessine le HUD, les panneaux de
récompense, de pause et de fin de mission. Les écrans utilisent des dessins
vectoriels et des textures générées/importées, avec un cadrage logique
820 × 480 étendu en largeur sur mobile (gouttière de décor et zone utile).

## 5. Données et sauvegardes

### 5.1 JSON de jeu

Inventaire exact de `data/` (18 JSON racine, 11 JSON dans `data/ui/` et
`data/control/index.html`) :

- **12 fichiers chargés par `DataStore.FILES`** : `manifest.json`,
  `class_registry.json`, `scenes.json`, `objects.json`, `textures.json`,
  `symbols.json`, `sounds.json`, `fonts.json`, `texts.json`, `modules.json`,
  `enemies.json`, `levels.json` ;
- **2 surcouches fusionnées par `DataStore`** : `texts_fr.json` (traduction
  française) et `ui_texts.json` (386 libellés UI × 3 langues) ;
- **4 annexes racine** : `generator_parts.json`, `render_screens.json`,
  `ship_modules.json` (variante B de parité), `ux_texts.json` (101 libellés UX
  × 3 langues) ;
- **11 JSON d'interface dans `data/ui/`** : `craft.json`, `details.json`,
  `gameHud.json`, `hangar.json`, `mainMenu.json`, `mapScene.json`,
  `recordsRoom.json`, `settings.json`, `shop.json`, `trophyRoom.json`,
  `winroom.json` ; plus `data/control/index.html`.

`DataStore` vérifie le manifeste et les empreintes (dont `texts_fr.json`) et
signale les entrées exclues (`HISTORY:*`) ou les textures sans sprite.

### 5.2 Profil `ShipState`

- Schéma `saveVersion` 6 ; migration v4/v5 → v6 ; écriture via fichier
  temporaire et `.bak` ; lecture tolérante (fichier absent, illisible ou
  corrompu → repli, sans écraser silencieusement).
- Contenu : modules et grille, cristaux (blanc/R/G/B), ingénieurs, taille du
  port, niveau courant/terminé, `max_completed_level`, `completed_levels`,
  modules débloqués, conteneurs, trophées et compteurs, essais, score, records
  Faille, `dailyChallenge`, `ship_configs` (3), `economyHistory` (100 entrées),
  `pending_reward`, statistiques de carrière, réglages tactiles.
- Validation : bornes des cristaux/ingénieurs/niveaux, clés `x:y` filtrées,
  modules débloqués validés contre le catalogue et dédoublonnés, conteneurs
  limités à `[-30, -20] ∪ [0, 43]`, liste exigée. `maxCompleted` sauvegardé est
  conservé par compatibilité (voir AUDIT M2).
- Export/import texte : empreinte SHA-256 tronquée (non authentifiée), import
  transactionnel avec sauvegarde `.bak`.

### 5.3 Autres états persistants et dossier utilisateur

- Langue : `user://galaxy_siege_locale.json` (écriture directe, voir AUDIT M4).
- UX : `user://galaxy_siege_ux.json` (suppression de la cible avant renommage,
  voir AUDIT M3).
- Préférences audio : `user://galaxy_siege_audio.json`, fichier dédié géré par
  `Audio`.
- **Dossier utilisateur** : Godot dérive `user://` du nom du projet. Avec
  « Galaxy Siege: Reborn », le dossier devient
  `<données>/Godot/app_userdata/Galaxy Siege- Reborn` (le `:` est remplacé
  par `- ` sous Windows). Pour ne pas perdre les profils existants, `App`
  copie au démarrage, hors mode test, chaque fichier racine de l'ancien
  dossier `Galaxy Siege 3` vers le nouveau **s'il n'existe pas déjà**. Aucun
  fichier n'est écrasé ni supprimé, l'ancien dossier reste intact et un
  second lancement ne recopie rien. La fonction
  `App.migrate_legacy_user_data(legacy_dir, target_dir)` est testée par
  `--verify-screens` (3 contrôles : sauvegarde et `.bak`, préservation de la
  langue existante, idempotence, dossier absent sans erreur).

## 6. Audio, localisation, interfaces

- **Audio** : `AudioCatalog` centralise les identifiants (musiques de scène,
  variantes de niveau `niveau % 3` : 9/8, 61/60, 58/8, musique de boss, victoire
  `WIN_MUSIC_ID`), `Audio.play_music` gère fondu/redémarrage, `play_sfx` borne
  la polyphonie (16 globales, 3 par identifiant) avec vol de la plus ancienne
  voix, `set_modal` applique le ducking. Limite : pas de gestion explicite
  `NOTIFICATION_APPLICATION_PAUSED/RESUMED` (mobile).
- **Localisation** : textes de données (146/langue), libellés UI (386/langue),
  libellés UX (101/langue). Les noms de planètes sont générés depuis la table
  de la langue active et mis en cache par langue ; la carte se reconstruit sur
  `language_changed`.
- **Socle UI** : `scripts/ui/stage_layout.gd` et `android_safe_area.gd`
  calculent le cadrage et les zones sûres ; `language_select_screen.gd` et
  quelques helpers du hangar ne passent pas encore par ce socle (AUDIT M5).
- **Rendu de fin de mission** : `win_panel_model.gd` (données pures) +
  `game_win_skin.gd` (dessin vectoriel), durée depuis `report.frames`.

## 7. Tests, outils et garde-fous

- Suites headless : `--verify-*` (15 suites, 5 058 contrôles au 23 décembre
  2026), audit `--audit-levels` (128 niveaux, 2 048 contrôles), simulation
  `--balance-sim`.
- Intégration continue : `.github/workflows/verify.yml` (push `main` et
  `refonte-mobile-2026-12-19`, pull requests, lancement manuel) installe
  Godot 4.7.2 sous Linux et rejoue `tools/verify_all.sh` ; première exécution
  GitHub à confirmer.
- Préférences : `App.write_text_atomic()` écrit `.tmp` puis remplace la cible
  (ancienne version en `.bak`, remise en place en cas d'échec) pour le profil
  `ShipState`, l'état `UxState`, la langue `Localizer` et les réglages `Audio`.
  La musique et les effets `Audio` se gèlent sur
  `NOTIFICATION_APPLICATION_PAUSED` et reprennent sur `RESUMED`.
- Les suites écrivent leurs rapports dans `build/reports/...` (ou
  `GS3_REPORT_DIR`) ; `docs/renders/farm/verify-report.json` et
  `docs/renders/screens/verify-report.json` sont des copies publiées.
- Outils de garde : `tools/check_counters.py` (compteurs des rapports vs
  `docs/TECHNICAL.md` et `docs/COMPARAISON-ORIGINAL-RECONSTRUCTION.md`),
  `tools/check_docs.py` (documents, presets, licences, empreintes),
  `tools/check_export_hygiene.py` (exclusions d'export et identité Android),
  `tools/asset_weight_report.py` (poids des assets), `tools/check_visual_guard.py`
  (fraîcheur/intégrité des références visuelles).
- Rendu : `--render-screens`, `--render-game`, `--render-modules`,
  `--render-enemies`, comparaison `tools/compare_renders.py`.
- Équilibrage : `tools/balance_matrix.py` (matrice, CSV, JSON, parité
  `ShipStats`), `tools/balance_overrides.py` (60 overrides reproductibles),
  `tools/ship_parity.py`.

## 8. Exports et compatibilité

- `export_presets.cfg` contient 5 presets : Windows (2) et Android (3 :
  AAB release, APK release, APK universel). Les exclusions retirent les dossiers
  d'étude et tiers (`apk-work/`, `apk2-work/`, `space-arena-assets/`,
  `third_party/`, `tools/`, `docs/`, `archive/` selon preset) et ne laissent que
  les ressources utiles au runtime.
- Métadonnées alignées le 21 décembre 2026 : `config/name`, description du
  projet, `product_name`/`file_description` Windows, `package/name` Android
  (« Galaxy Siege: Reborn »). Le `company_name` Windows est laissé vide au lieu
  d'attribuer le jeu à MyPlayYard. L'identifiant de package reste
  `galaxysiegereborn.apk` pour la continuité des mises à jour.
- L'AAB release Reborn a été réexporté le 23 décembre 2026 en code 1010 depuis
  les sources courantes (libellé Android « Galaxy Siege: Reborn », kit
  lance-roquettes, écritures atomiques et pause audio, 53 boutons HD,
  réorganisation des dossiers, écran de chargement sans vidéo) ; les
  autres artefacts (`GalaxySiege3.exe`, APK universel Reborn code 1005, anciens
  AAB/APK) ne sont pas régénérés par cette passe et gardent leurs métadonnées.
- Aucune compatibilité navigateur de la version Godot n'est annoncée ni testée.
- Sécurité : aucune clé ni secret dans le dépôt ; l'export Android release
  utilise une clé de test locale (voir `docs/audit/ANDROID.md`). Le risque
  principal n'est pas logiciel mais juridique (assets tiers, voir
  `ASSET_LICENSE_AUDIT.md`).

## 9. Performances — analyse par sous-système (sans mesure nouvelle)

Aucune optimisation de performance n'a été appliquée pendant cette passe et
aucune mesure FPS, mémoire ou batterie fiable n'a été produite (ni fenêtre
rendue, ni Android réel). L'analyse ci-dessous décrit les mécanismes réels et
le protocole de mesure à appliquer avant toute optimisation.

| Sous-système | Fonctionnement constaté | Risque / limite | Mesure proposée |
| --- | --- | --- | --- |
| Boucle de simulation | Pas fixe 1/60 s, `MAX_CATCHUP` borné dans `GameScreen._process` ; la Faille étend le monde par paliers | Rattrapage borné mais coût par pas non mesuré | Compter les pas et le temps par pas dans `--bench-farm` |
| Collisions et projectiles | Listes de projectiles/ennemis parcourues à chaque pas ; plafonds 512 projectiles et 130 ennemis | Coût quadratique en cas de forte densité | Temps du pas avec 512 projectiles et 130 ennemis, même graine |
| Effets et particules | Effets créés dans des tableaux, consommés par `_consume_audio`/rendu ; feuilles VFX | Allocations par tir et par impact | Profilage mémoire et nombre d'effets actifs par capture |
| Rendu et HUD | `GameView`/`GameUI` redessinés, textures HD mipmappées avec cache LRU (2 bureau, 1 mobile), hangar plafonné à 30 i/s | Redessins et bande passante GPU sur mobile modeste | FPS et temps de frame sur Windows puis Android réel, 16:9 et 20:9 |
| Audio | Polyphonie 16 voix / 3 par identifiant, effets différés annulables | Coût des voix et latence non mesurés | Latence et voix actives pendant les vagues denses |
| Chargement | 12 JSON lus au démarrage, textes en cache, textures à la demande | Temps de démarrage sur appareil non mesuré | Chronométrer démarrage à froid et retour menu/hangar |
| Mobile | Orientation paysage, safe area simulée en test, pas de test appareil | Cycle de vie, thermique et batterie inconnus | Profilage Android Studio sur appareil réel avant toute annonce |

Le banc existant `--bench-farm` (`scripts/audit/...`, voir `docs/TECHNICAL.md`
§4.3) fournit un cadre déterministe (graines, durée, taille de fenêtre) ; il
n'a pas été exécuté dans cette passe. Protocole recommandé : même build, même
graine, même durée, mesure avant/après, puis validation sur appareil réel.

## 10. Dettes techniques et évolutions recommandées

| Priorité | Dette | Bénéfice attendu | Risque si corrigé |
| --- | --- | --- | --- |
| Élevée | Aucune mesure de performance (voir §9) | Cibler les optimisations utiles | Nul, c'est une mesure |
| Élevée | Validation sur appareil réel absente | Détecter les défauts tactiles/cycle de vie/perf | Nul, c'est une vérification |
| Moyenne | `Router.goto` détruit l'écran avant d'instancier | Évite un écran perdu si une scène échoue | Faible, à couvrir par test |
| Moyenne | `UxState`/`Localizer` non atomiques | Résistance à une coupure d'écriture | Faible |
| Moyenne | Duplication safe area (`language_select`, hangar) | Cohérence mobile | Faible |
| Moyenne | Drapeaux CLI de développement en release | Surface d'appel réduite | Faible |
| Moyenne | `Effects.new()` non libéré dans `cleanup` (à confirmer) | Moins de fuites à la sortie | Faible |
| Faible | Découpage de `ship_state.gd`/`game_controller.gd` | Maintenabilité | Moyen (refactoring large) |
| Facultative | Génération des tables de géométrie | Source unique | Faible |

Aucune de ces dettes ne remet en cause les systèmes fiables existants
(calcul des statistiques, collisions, sauvegarde versionnée, audit des
niveaux, suite de tests).
