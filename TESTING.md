# Galaxy Siege: Reborn — Stratégie et état des tests

## Contrôles de la refonte du 25 décembre 2026

Les 15 suites du projet ont réussi sur Windows sous Godot 4.7.2 avec
5 099 contrôles. L'audit des niveaux valide 128 départs et chemins vers
l'objectif, soit 2 048 contrôles au total. Le contrôle complémentaire
effectue 442 vérifications. Il exerce les secours après écriture interrompue,
les anciens profils, les 60 cabines, les montages et les points de tir
des armes générées ainsi que les 365 variantes de niveau du catalogue.

```sh
godot --headless --path . res://tools/verify_reborn.tscn -- --verify-data
godot --path . -- --render-screens=build/preview-fr --capture-language=fr
```

Les dossiers de capture doivent rester distincts des références historiques.
Les écarts visuels dépassent les limites historiques pour le menu, la boutique,
les réglages, le hangar et le vol. Les seuils de comparaison et les anciennes
images de référence restent inchangés. Les tests de parcours couvrent les
formats larges et les zones sûres simulées. Les contrôles Windows ne valident
ni le rendu sur un appareil Android ni le ressenti en jeu.

La commande suivante régénère les 80 pièces HD et les 11 châssis à partir
des tracés Godot. Elle réécrit leurs PNG. Lancer ensuite un import Godot.

```sh
godot --headless --path . --script tools/build_module_plates.gd -- --verify-data
godot --headless --path . --import
```

## Historique

Date : 23 décembre 2026. Ce document décrit la stratégie de tests réelle du
dépôt, les résultats observés et ce qui reste hors de portée des tests
automatiques.

## 1. Principes

- **Déterminisme** : tirages `AS3Random` à graine fixe, aucun test ne dépend de
  l'horloge ni du hasard système ; la langue et l'audio sont neutralisés en
  mode test/rendu.
- **Isolation** : les profils de test utilisent des fichiers temporaires
  (`res://.*-test-*` ou `user://`) supprimés en fin de suite ; les fichiers
  réels de langue, UX et sauvegarde ne sont ni lus ni modifiés.
- **Un contrôle = une assertion** : chaque suite compte ses contrôles et écrit
  un rapport JSON dans `build/reports/` (`GS3_REPORT_DIR` ou `--report-dir`
  changent la racine).
- **Rapports publiés** : `docs/renders/farm/verify-report.json` et
  `docs/renders/screens/verify-report.json` sont les copies publiées des
  rapports des suites farm et screens ; `check_counters.py` vérifie leur
  identité.
- **Honnêteté** : un test unitaire prouve une règle, pas le ressenti, la
  difficulté, les performances ou un appareil Android réel.

## 2. Résultats courants (23 décembre 2026)

Résultat de référence de la passe : **15 suites, 5 058 contrôles, 0 échec**
(contre 5 054 avant les changements du 23 décembre 2026 : +6 audio, +4 écrans
pour les écritures atomiques, +1 garde de version alignée, −7 contrôles de
l'écran de chargement après retrait du code vidéo mort).

| Suite | Commande headless | Contrôles | Couverture principale |
| --- | --- | ---: | --- |
| Vaisseau / hangar logique | `--verify-ship` | 310 | Grille, modules, catalogue, sauvegarde/migration v6, économie, historique, configurations, équilibrage |
| Interface du hangar | `--verify-hangar-ui` | 456 | Zones tactiles, glisser-déposer, boutons, fiches, HUD, tourelles |
| Jeu (combat) | `--verify-game` | 1 189 | 128 niveaux, armes, projectiles, collisions, boucliers, modules spéciaux, boss, environnements, HUD, fin de mission |
| Faille | `--verify-farm` | 192 | Montée sans fin, rebase, extraction, banque, défi quotidien, historique Faille |
| Progression | `--verify-progress` | 371 | 128 niveaux, carte, noms localisés, récompenses, économie, atelier, boutique, sauvegarde/validation |
| Écrans / menu | `--verify-screens` | 683 | Routes, chargement, menu, hangar, boutique, atelier, langues, UX, tutoriel, migration du dossier utilisateur, écritures atomiques UX et langue, 20:9, 21:9, safe area |
| Géométrie UI | `--verify-ui-geometry` | 69 | Rectangles et zones des écrans |
| Modules (lab) | `--verify-modules` | 59 | Types, niveaux, boutons, statistiques, aperçus, grille 20×20 |
| Navigation carte | `--verify-map-nav` | 123 | 128 nœuds, verrous, liens, défilement, parallaxe, fiche |
| Retour des cristaux | `--verify-crystal-return` | 275 | Collecte, butin resté au sol, historique loot/gather/reward |
| Reprise de récompense | `--verify-reward-recovery` | 71 | Choix en attente, fermeture brutale, reprise, musique de victoire, confirmation unique |
| Parcours utilisateur | `--verify-user-path` | 134 | Première session, tutoriel, langue, menu, hangar, boutique, carte |
| Audio | `--verify-audio` | 130 | Catalogue, musiques de scène/variantes de niveau, polyphonie, volume, souffle de bouche, réglages atomiques, pause d'application |
| Ennemis | `--verify-enemies` | 903 | Formules, vagues, rôles télégraphiés, espion, boss, paliers |
| Générateurs | `--verify-generators` | 93 | Textures, aliens, modules, roquettes |
| **Total** | | **5 058** | **0 échec** |

Hors total : `--verify-data` (12 JSON, pas de compteur `checks`) et
`--audit-levels` (**128/128 niveaux**, **2 048 contrôles**).

### Suites rejouées spécifiquement après les corrections du 21 décembre 2026

- `--verify-game` : 1 189 contrôles, 0 échec (dont 4 nouveaux contrôles
  « tir ignoré par CABIN_2 » : balle et roquette consommées au contact, PV
  inchangés, aucun impact compté).
- `--verify-farm` : 192 contrôles, 0 échec (+3 : minuterie d'extraction à
  30 i/s, gel réel par `_set_paused`/`_process`, ancre de bouclier et éclair
  Tesla décalés au rebase).
- `--verify-progress` : 371 contrôles, 0 échec (+1 : noms de planètes en
  russe puis retour à la langue d'origine, modèle de carte libellé).
- `--verify-reward-recovery` : 71 contrôles, 0 échec (+1 : musique de victoire
  restaurée avec la récompense en attente).
- `--verify-screens` : 685 contrôles, 0 échec (+4 : touche ignorée par le
  tutoriel hors de l'arbre, et 3 contrôles de migration du dossier
  utilisateur : copie de la sauvegarde et du `.bak`, langue existante
  préservée, idempotence, dossier absent sans erreur).
- `--verify-audio` : 124 contrôles, 0 échec (+1 : `_emit_shot` crée bien un
  souffle de bouche ; `_consume_audio` n'en ajoute aucun et ne rejoue rien).

Les dix autres suites ont été rejouées dans la même passe de validation et
passent toutes (code de sortie 0, 0 échec), soit **15 suites, 5 054 contrôles**.
La suite audio a révélé un contrôle obsolète : depuis le kit graphique du
20 décembre, le souffle de bouche est créé par `WeaponSystem` au tir et non
plus par `_consume_audio` ; le test vérifie désormais le chemin positif
(`_emit_shot`) et l'absence de doublon, sans changer le nombre de contrôles
(124).

### Passe du 23 décembre 2026

- `--verify-screens` : 683 contrôles (base 685 : +4 écritures atomiques,
  +1 garde de version alignée sur `project.godot`, −7 contrôles de l'écran de
  chargement vidéo morts) — `UxState.save_to` écrit sans `.tmp` résiduel et
  conserve l'ancien état en `.bak` ; la langue persistée déplace l'ancien
  fichier en `.bak` avant remplacement ; un échec de renommage laisse la
  cible existante intacte et retire le `.tmp` ; l'écran de chargement vérifie
  l'absence de code vidéo résiduel, le titre en 20:9 et sa visibilité jusqu'à
  la fin.
- `--verify-audio` : 130 contrôles (+6) — réglages audio écrits atomiquement
  (`.bak` avec l'ancienne version, aucun `.tmp`), pause de la musique et des
  effets sur `NOTIFICATION_APPLICATION_PAUSED`/`RESUMED`, blocage des nouveaux
  effets pendant la pause, reprise, combinaison avec la perte de focus.

Les treize autres suites sont rejouées dans la même passe et passent toutes
(code de sortie 0, 0 échec), soit **15 suites, 5 058 contrôles**.

## 3. Nouveaux tests de non-régression

| Correctif | Test ajouté | Ce qui est prouvé |
| --- | --- | --- |
| Projectile consommé après un tir ignoré (CABIN_2) | `game_tests.gd:_test_ignored_hit_consumes_projectile` | Avec une graine RNG provoquant l'ignorance à 1 dégât, une balle guidée ennemie et une roquette terminent au contact sans retirer de PV ni produire d'impact |
| Musique de victoire à la reprise | `reward_recovery_tests.gd:_test_recovery` | Après fermeture brutale et retour depuis le menu, l'écran WON restauré demande `[WIN_MUSIC_ID, 0]` à `Audio` |
| Minuterie d'extraction Faille | `farm_tests.gd:_test_extract_confirmation` | 74 pas de 1/30 s laissent 2 pas, le 75e termine la confirmation et ferme l'état visuel ; un passage réel par `_set_paused(true)` et `_process(0.5)` laisse les 150 pas inchangés |
| Rebase Faille des effets | `farm_tests.gd:_test_endless_climb` | L'ancre `shield_f` et les points de l'éclair Tesla sont décalés de `FARM_REBASE_ROWS * CELL` (1 500 px) lors de l'extension |
| Noms localisés | `progress_tests.gd:_test_map_names` | 128 noms changent en russe, restent valides, la carte reste libellée, puis les noms par défaut sont restitués après retour de langue |
| Clavier du tutoriel | `menu_tests.gd:_test_ux_screens` | Un appui Entrée sur un tutoriel hors de l'arbre ne change pas son étape |
| Migration du dossier utilisateur | `menu_tests.gd:_test_legacy_user_data_migration` | La sauvegarde et son `.bak` sont copiés depuis l'ancien dossier, la langue existante n'est pas écrasée, le second appel ne copie rien, un dossier hérité absent ne produit pas d'erreur |
| Souffle de bouche au tir | `audio_tests.gd:_test_gameplay_audio_and_effects` | `WeaponSystem._emit_shot` ajoute exactement un effet et un événement ; `_consume_audio` n'ajoute aucun effet et ne rejoue rien |

## 4. Commandes

```bash
GODOT=tools/godot/Godot_v4.7.2-stable_win64_console.exe
"$GODOT" --headless --path . -- --verify-game
"$GODOT" --headless --path . -- --verify-farm
"$GODOT" --headless --path . -- --verify-progress
"$GODOT" --headless --path . -- --verify-reward-recovery
"$GODOT" --headless --path . -- --verify-screens
# Suite complète, audit, rendus et comparaisons (selon environnement)
bash tools/verify_all.sh
```

Contrôles obligatoires après modification de sources, assets ou docs :

```bash
python tools/asset_weight_report.py
rm -rf tools/__pycache__
python tools/check_docs.py
python tools/check_counters.py
python tools/check_export_hygiene.py
```

Rendus fenêtrés (obligatoires pour produire des images, à ne pas lancer en
headless) : `--render-modules=docs/renders/modules`,
`--render-game=docs/renders/game`, `--render-screens=docs/renders/screens`,
`--render-enemies=docs/renders/enemies` ; comparaison par
`tools/compare_renders.py` et `tools/check_visual_guard.py`.

## 5. Ce que les tests couvrent par domaine

- **Construction** : validation capacité/cabines/carburant, catalogue, niveaux
  maximaux, synergies, parité `ShipStats`/balance_matrix, géométrie du hangar,
  placements, fiches et comparaisons.
- **Combat** : cadences, salves, ciblage, projectiles (cycle, plafond 512),
  collisions, dégâts/boucliers/régénération, destruction des modules, dernière
  cabine, modules 55/56/57, armes 60/61/62, kit roquettes, boss et paliers,
  environnements (astéroïdes, turbulence, gravité), conditions de victoire et
  de défaite.
- **IA** : rôles et télégraphes, fureur, récupération exposée, ciblage distant,
  surcharge, espion, vagues et plafond 130.
- **Progression/économie** : 128 niveaux, carte, étoiles, déblocages,
  récompenses, supplément tardif, tirages HEAL/CALL/NUKE, prix, vente,
  amélioration, fabrication, conteneurs, historique économique, carrière,
  trophées, défi quotidien.
- **Sauvegardes** : aller-retour, migrations v4/v5 → v6, validation, fichiers
  corrompus, `.bak`, import/export SHA-256, reprise de récompense en attente,
  migration du dossier `user://` après renommage du projet.
- **Interface/mobile** : routes, géométries, textes EN/FR/RU (386 clés UI,
  101 UX, 146 textes), focus clavier/manette, tactile, cadrages 20:9/21:9,
  safe area simulée.
- **Audio** : catalogue, associations, polyphonie, volume, ducking modal.
- **Rendus** : 36 captures de jeu avec références figées (dernière passe de
  rendu antérieure à cette passe ; 0 écart signalé), 11 écrans comparés à
  l'ancien viewer avec écarts connus bornés.

## 6. Limites et ce que les tests ne prouvent pas

- **Aucun test Android réel** : ni émulateur, ni appareil, ni tactile réel, ni
  cycle de vie veille/reprise, ni performances.
- **Aucune session humaine complète** : la recette de `docs/audit/RECETTE.md`
  reste « non jouée » ; le ressenti, la lisibilité et la difficulté ne sont pas
  validés.
- **Pas d'écoute audio subjective** ni de comparaison A/B avec l'original.
- **Pas de mesure FPS/mémoire** ; les plafonds (512 projectiles, 130 ennemis,
  30 i/s de redessin du hangar) sont des garde-fous, pas des benchmarks.
- **Pas de test du format de sauvegarde SharedObject original** ni des services
  Google Play/IAP (volontairement absents).
- **Pas de test de licence** : les assets tiers restent un risque juridique non
  couvert par les tests (voir `ASSET_LICENSE_AUDIT.md`).
- Les tests UI headless vérifient des géométries, des états et des chaînes,
  pas le rendu pixel à pixel de chaque écran.

## 7. Ajouter un test

1. Choisir la suite propriétaire du comportement (jeu, progression, Faille,
   écrans, etc.) et y ajouter un cas nommé.
2. Utiliser une graine fixe et un fichier isolé ; ne jamais toucher aux
   fichiers réels.
3. Vérifier le rapport JSON et mettre à jour les compteurs des documents
   (`docs/TECHNICAL.md`, `docs/COMPARAISON-ORIGINAL-RECONSTRUCTION.md`,
   `docs/audit/*`) puis rejouer `check_counters.py`, `check_docs.py` et
   `check_export_hygiene.py`.
4. Si la suite farm ou screens change, recopier son rapport vers
   `docs/renders/<suite>/verify-report.json`.
5. Si un rendu change volontairement, régénérer les références avec le
   contrôle visuel approprié et mettre à jour le garde-fou visuel.
