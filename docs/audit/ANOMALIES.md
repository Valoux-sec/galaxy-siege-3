# Anomalies, corrections et reports

Version **0.10.0**, état au **20 décembre 2026**. Priorités : **P0**
bloquant, **P1** important, **P2** moyen, **P3** mineur ou limite de validation.

## 1. Corrections historiques conservées

### ANO-01 — Impact sur un bouclier

- **Priorité initiale** : P1.
- **Symptôme** : `Nonexistent function 'stat' in base 'RefCounted
  (GameShipModule)'` lors d'un impact de projectile sur un bouclier.
- **Cause** : `GameController.damage_ship_module()` appelait `module.stat()`,
  méthode de `ShipModule` absente du module runtime.
- **Correction** : `float(module.weapon_range)`.
- **Validation actuelle** : `--verify-game` 1166/1166 ; l'erreur n'apparaît plus.

### ANO-02 — Principal corrompu après restauration `.bak`

- **Priorité initiale** : P1.
- **Symptôme** : le profil était rechargé depuis `.bak`, mais le fichier
  principal restait corrompu et la récupération se répétait.
- **Correction** : `_rewrite_recovered_save()` réécrit le principal via `.tmp`
  sans supprimer le `.bak`.
- **Validation actuelle** : `--verify-progress` 373 contrôles, corruption réelle et
  secours conservé.

### ANO-03 — Cycles de références dans l'audit des niveaux

- **Priorité initiale** : P3 (outil).
- **Symptôme** : 1 289 instances ObjectDB à la sortie de l'audit.
- **Correction** : `GameController.cleanup()` et `GameShipModule.release()`
  coupent les cycles ; l'audit les appelle.
- **Validation actuelle** : audit 128/128 sans fuite.

### ANO-04 — Caméra bloquée tant qu'un espion vit

- **Priorité initiale** : P1.
- **Symptôme** : sur le niveau 4 (Polyizos), la caméra reste verrouillée après
  la mort des aliens d'une vague tant que l'espion du niveau est en vie.
- **Cause** : `EnemySystem._population()` comptait `spies.size()` alors
  qu'`AlienSpy` n'entre jamais dans `Unit.enemies` (aucun `init(true)` dans
  l'AS3) ; le verrou de vague attendait une population nulle.
- **Correction** : `_population()` reproduit `Unit.enemies` (aliens vivants et
  unités de la base éveillées, cœur compris) sans les espions ; le plafond des
  œufs passe par la même population.
- **Validation actuelle** : `--verify-enemies` 903/903, dont quatre contrôles
  sur le niveau 4 avec l'espion vivant, y compris un pas de jeu complet qui
  vérifie que la caméra suit le vaisseau après les 35 frames de verrou.

## 2. Corrections de l'étape 10

| ID | Priorité | Anomalie | Correction | Preuve |
| --- | :---: | --- | --- | --- |
| STEP10-01 | P1 | `SAVE20` validé au premier sauvetage | compteur et seuil 10 | 371 contrôles de progression, 0/10 à 9, 10/10 au dixième |
| STEP10-02 | P1 | Profil partiellement chargé si un module invalide suit des modules valides | `from_dict` construit et valide un candidat avant adoption | module inconnu et cellule invalide refusés, état conservé |
| STEP10-03 | P2 | `KILL3BOSS` et `WINNER` non raccordés | victoire de niveau et ouverture de `winroom` | seuils 3/3 et `WINNER` testés |
| STEP10-04 | P2 | `mainMenu`, `trophyRoom`, `winroom` absents | trois scènes et trois routes | 18 contrôles d'écran, captures |
| STEP10-05 | P3 | Retour hangar fermait l'application | `handle_back` vers `main_menu` | route exécutée |
| STEP10-06 | P3 | Réglages toujours retour hangar | `returnRoute` | routes menu/hangar |
| STEP10-07 | P3 | `_container_down` restait vrai après annulation | remise à faux | 26 contrôles hangar |
| STEP10-08 | P3 | Historique de routes non borné | `MAX_HISTORY=32` | 18 contrôles écrans |
| STEP10-09 | P3 | Masquage ambigu du nœud `container` | `set_hidden_paths` | capture trophées avec description |

## 3. Anomalies et différences restantes

| ID | Problème / différence | Priorité | État | Justification ou prochaine action |
| --- | --- | :---: | --- | --- |
| ANO-R01 | `details`, `recordsRoom` | P2 | résolu (hors Google Play) | scènes et routes livrées, fiche planète, records locaux, musique 41 jouée, captures |
| ANO-R02 | Modules premium et paquets de cristaux absents | P2 | ouvert | IAP Google/Apple non reproductible localement |
| ANO-R03 | Niveaux de modules 11–20 | P2 | résolu (règles AS3) | modules standards et nouvelles armes 60/61/62 jusqu'à 20, module 50 jusqu'à 38 ; autres types à 20 maximum (grappin relevé de 3 à 20), récompenses 3 pour `57` et `55`, 1 pour `56` |
| ANO-R04 | Animations de trophées et notifications | P3 | résolu (logique) | auto-scroll, étoiles, son 1 et notification livrés ; notification Android non testée sur appareil |
| ANO-R05 | Langue EN/RU non sélectionnable | P3 | résolu (écrans complets) | écran `language_select` avant l'accueil au premier lancement (choix persisté), sélecteur EN/FR/RU dans les réglages et bouton langue dans le tutoriel ; `Data/ui_texts.json` (386 clés EN/FR/RU) couvre tous les écrans, `Data/ux_texts.json` (101 clés) le tutoriel, les infobulles et le popup des conteneurs ; sélection clavier/manette/souris/tactile et focus visibles contrôlés ; relecture native non faite |
| ANO-R06 | Terrain, RNG, rendu de boss et glow approximés | P2 | partiel | rayons et bras alignés AS3 ; faisceaux à oscillation lente autour du cœur (période ~177 frames, timings des timelines approchés), collision sur le faisceau visible, un module par impact et recharge 36 frames par faisceau et par cible testées (faisceaux superposés au niveau 32) ; restent terrain fBm, RNG variante B et glow, sans vidéo de comparaison |
| ANO-R07 | Aucun test Android physique/émulateur | P1 (validation) | bloqué | pas d'appareil, pas d'émulateur, hyperviseur absent |
| ANO-R08 | 1 son incertain (39), 1 inutilisé (62) | P3 | documenté | son 1 joué avec l'animation de trophée, son 41 avec `details`, 58/60/61 dans `GameScreen`, 26/38/56 sur les modules à bouton |
| ANO-R09 | Avertissements ObjectDB des suites de test | P3 | résolu | `--verify-game`, `--verify-audio` et `--verify-enemies` sans instance ObjectDB, RID ni ressource restante ; `--verify-screens` et audit propres |
| ANO-R10 | Session humaine complète non jouée | P2 (validation) | non fait | aucune automatisation ne remplace un parcours |
| ANO-R11 | Pas de vidéo originale de gameplay | P2 (validation) | bloqué | comparaison temporelle impossible |
| ANO-R12 | FPS/mémoire/chauffe non instrumentés | P3 | non fait | nécessite profiler/appareil |
| ANO-R13 | Exe non signé ; APK et AAB présents avec clé de test (pas d'APK debug) | P3 | documenté | aucun certificat de production fourni ; build Windows release du 16 décembre 2026 non signé |
| ANO-R14 | `GameplayScene.reset()` final après `winroom` | P2 | résolu | reset appliqué et persisté par `winroom`, trophées permanents conservés, reprise après kill couverte |
| ANO-R15 | Scripts de test compilés dans les exports | P3 | résolu | `main.gd` charge les suites à la demande ; presets release Windows et AAB excluent tests et outils de dev |
| ANO-R17 | Audio : sons de même identifiant interrompus et voix non bornées | P2 | résolu (logique) | pool de 16 `AudioStreamPlayer`, 3 voix par identifiant, vol de la plus ancienne, `stop_sfx` ciblé, annulation des `schedule_sfx` différés ; `--verify-audio` 123 contrôles ; pas d'écoute réelle |
| ANO-R18 | Export/import de sauvegarde absent | P2 | résolu (logique) | code `GS3-SAVE-1:<sha256>:<base64>` avec validation transactionnelle, écriture atomique et `.bak` ; boutons, confirmation avant remplacement et statut localisé dans les réglages ; 310 contrôles vaisseau, 12 contrôles UI ; presse-papiers Android non testé |
| ANO-R20 | Tirages de récompense bloqués sur les index hauts (HEAL 56, CALL 57, NUKE 55) | P2 | résolu (logique) | `ProgressRules.roll_award` étale la courbe quadratique sur n² valeurs avec un seul `rng.g()` ; HEAL, CALL et NUKE sont tirables, biais vers les petites fortunes conservé ; 57/55/56 vérifiés sur 500 graines, `--verify-progress` 371 contrôles |
| ANO-R21 | Historique des gains et dépenses absent | P2 | résolu (logique) | `ShipState` v6 (`economyHistory`, 100 entrées, 9 types, 4 monnaies, migration v5 → v6), panneau records paginé en 18 clés EN/FR/RU (346 clés UI), rollback et persistance ; `--verify-ship` 310, `--verify-screens` 682, `--verify-farm` 189, `--verify-crystal-return` 275, `--verify-reward-recovery` 70 ; consultation testée en headless, pas de clic manuel ni Android réel |
| ANO-R22 | NUKE (55) niveau 3 inatteignable | P2 | résolu (logique) | `AWARDS` plafonnait le NUKE au niveau 2 alors que `ModuleCatalog.MAX_LEVELS` et le prix 600 prévoient le niveau 3 : maxLevel passe à 3, niveau 3 proposé après le niveau 2, déblocable puis achetable à 600 cristaux ; `--verify-progress` 371 contrôles |
| ANO-R19 | Ressources commerciales et dépôt public | P1 (juridique/validation) | partiel | passe propriété du 22 décembre 2026 : `apk-work/*`, `apk2-work/*`, `space-arena-assets/*`, APK et outils retirés du suivi Git (copies locales, `.gitignore`), 37 sprites top-level non référencés et 293 PNG décompilés jamais chargés supprimés, atlas de police bitmap remplacé par Days One (OFL), 65 MP3 CC0, 36 sprites originaux, copyright et description du projet mis à jour ; `check_export_hygiene.py` classe la provenance et échoue en `--strict`. Le 22 décembre 2026, 15 PNG (tuiles `Tiles_s1..s4`, décors `Space_StarB_pic`/`Space_StarF_pic`, replis 1x des planètes `Space_p1..p3`) sont remplacés par des créations originales (`tools/build_original_world_art.py`, `tools/build_background_planets.py`, captures `docs/renders/replacement/`) et 3 planètes HD déjà IA sont reclassées. Le 23 décembre 2026, les 53 PNG de boutons HD et leur manifeste sont remplacés par des créations originales à coins vifs (`tools/build_original_buttons.py`, captures `docs/renders/replacement-boutons-hd/`) : restent **822 fichiers hérités** dans `assets/` (463 décompilés, 359 HD) ; les **13 JSON `Data/`** ont été reformulés le 22 décembre 2026 (schéma `reborn.*`, `LEGACY_DATA` vide, 0 dérivé listé), plus l'historique Git public et la marque « Galaxy Siege » (MyPlayYard) : version distribuable non prête, voir `docs/COMMERCIAL_READINESS.md` |
| ANO-R16 | Défauts des écrans mobiles (Scores, Boutique, Trophées, Menu, Réglages) | P2 | résolu | croix de fermeture active et bouton retour encadré dans records, boutons verts et lecteur inertes masqués, panneau boutique rétréci, VENDRE décalé et bouton restaurer masqué, titre de trophée remonté et texte vide localisé, CONTINUE localisé (le bouton « Plus de jeux » a ensuite été retiré le 18 décembre 2026), bouton FR encadré, fond plein stage des bandes latérales Android ; `--verify-screens` 682 contrôles |

## 4. Priorisation finale

Aucune anomalie **P0** de code n'est connue sur Windows. La P1 restante
concerne la validation Android réelle (ANO-R07) et la mise en conformité
licences du dépôt public (ANO-R19). Les P2 restantes sont l'IAP
et le classement Google Play (ANO-R02), la recette manuelle (ANO-R10) et les
approximations sans vidéo de référence (ANO-R06/ANO-R11). Le projet est
consolidé comme version Windows stable et documentée, pas comme une parité
totale avec l'APK.

## 5. Audit du 20 décembre 2026 — corrections ciblées

| ID | Sujet | Priorité | Statut | Vérification |
|---|---|---|---|---|
| ANO-R23 | Tutoriel du hangar en 20:9 : voile et carte bornés au stage 820×480 | P2 | résolu | `TutorialOverlay.apply_stage_layout` reçoit la taille logique du hangar ; le stage 820×480 reste identique ; capture 1600×720 avec `--fill-width` vérifiée (carte centrée, voile plein stage, cible encadrée) |
| ANO-R24 | Victoire résolue au milieu du pas de simulation | P2 | résolu | l'appel précoce de `_resolve_projectile_hits` est retiré ; `_resolve_objective` reste appelé une seule fois en fin de `step()` ; `--verify-game` 1 166 contrôles |
| ANO-R25 | Captures CLI : lecture possible du profil réel et incrément de tentative | P2 | résolu | `--capture-ui` active le mode test et `load_from_file` ignore le profil principal en capture ; `mark_try`/sauvegarde sautés ; `fixed_language` déjà actif |
| ANO-R26 | `tools/verify_all.sh` échoue sans Godot dans le `PATH` | P3 | résolu | recherche de `tools/godot/Godot_v*-stable_win64_console.exe` puis du dossier Téléchargements |
| ANO-R27 | Trophée `UPGRADE20` non accordé par une caisse au niveau 20 | P2 | résolu | `open_container` accorde `UPGRADE20` à partir de `CATALOG_MAX_LEVEL`, comme `grant_award` ; vérifié par script ciblé (caisse 20 → module niveau 20 → trophée validé) |
| ANO-R28 | `CABIN_2` : multiplicateur de bouclier > 3 donnant des dégâts nuls ou négatifs | P2 | résolu | réduction plafonnée à 75 % dans `HealthSystem.damage_module`, minimum 1 conservé ; `--verify-game` 1 166 contrôles ; script ciblé `improve_shield = 8` : 100 dégâts → 25 appliqués, 2 dégâts → 1 |
| ANO-R29 | Boutique : bouton BUY jamais grisé et style PREMIUM écrasé au survol | P2 | résolu | solde réel transmis à `paint_card` ; branche premium prioritaire ; capture 1600×900 à 0 cristal : BUY gris observé ; style premium doré vérifié par lecture du code (rangée coupée sur la capture) |
| ANO-R30 | Faille : Échap/retour ignorait la confirmation d'extraction en deux appuis | P2 | résolu | `_handle_escape` passe par `_toggle_farm_extract`, comme le clic sur la flèche ; `--verify-crystal-return` 275 contrôles |
| ANO-R31 | Effets de jeu dessinés avec des positions monde dans l'espace écran | P2 | résolu (logique) | `Effects` est compensé par `-camera` à chaque frame, décalé par `shift()` quand la ferme étend le monde et son culling se juge en coordonnées écran ; script ciblé : pièce conservée après rebase, retirée hors écran bas ; non vérifié par capture de particules en mouvement |
| ANO-R32 | Winroom 20:9 : décor et cadre restent calés sur 820×480 | P2 | résolu | animation 195 étirée sur la largeur utile (754 px sur 817, marge transparente exclue), textes centrés, croix et zone cliquable/halo ancrées au bord droit ; capture 1600×720 `--fill-width` inspectée (contenu x 0–1599, croix x 1508–1582) et rendu 16:9 inchangé ; `--verify-screens` 682 contrôles |
| ANO-R33 | Sauvegarde : valeurs négatives ou hors bornes (cristaux, ingénieurs, conteneurs) | P2 | résolu | `_load_progress` valide et borne : cristaux/ingénieurs ≥0, niveaux x 0..127 et y -2..2, `maxCompleted` recalculé, modules débloqués filtrés catalogue/niveaux/dédoublonnés avec repli sur les modules de départ, conteneurs limités à -30/-20/0..43 (liste `TYPE_ARRAY` exigée, scalaire ou élément invalide refusé) ; modules fabriqués (`crafted` R/G/B ≥1 et ≤40, AS3 cohérent), prix payé plafonné au catalogue, configurations validées par le catalogue avec statistiques recalculées et import AS3 transactionnel ; script ciblé 18 cas, aller-retour `0:0`/`1:-1` et `[4,-20,-30]` conservé ; `--verify-progress` 373 contrôles |
| ANO-R34 | Plafond de simulation de balance (130) non documenté | P3 | résolu | `ENEMY_CAP = 130` documenté dans `scripts/audit/balance_simulation.gd` (en-tête et code), `tools/balance_matrix.py` (méthode et limites), `docs/BALANCE-MATRIX.md` et `docs/audit/BALANCE.md` ; `enemyCap` exporté dans `docs/balance-simulations.json` et vérifié par `check_docs.py` |
| ANO-R35 | Compteurs et dates historiques de certains documents d'audit | P3 | résolu | dates d'état harmonisées au 20 décembre 2026 (build Windows 16 décembre 2026) et compteurs alignés sur les rapports (`--verify-game` 1166, total 5 021) dans ANOMALIES, RECETTE, FUNCTIONS, STEP10-REGISTRY et README ; `tools/check_counters.py` et `tools/check_docs.py` OK |
| ANO-R36 | Captures de validation des ennemis (spy, destruction du boss) trompeuses | P3 | résolu | spy placé à `camera + (570, 170)`, hors de la coque, visible dans `enemies/spy.png` ; `boss-niveau0/30/127` masquent l'intro (`LevelEnvironment.INTRO_FRAMES`) et nomment les niveaux 1/5/31/128 ; `shield-rays` montre le bouclier, les rayons et 3 aliens sans bandeau d'intro ; `boss-destruction` montre le cœur détruit (hp 0, actif faux) et les explosions, sans cœur ni barre de vie ; `--render-enemies` 11 captures, 0 échec, `compare_enemies.py` OK, images inspectées, `--verify-enemies` 903 contrôles |

## 6. Audit complet du 20 décembre 2026 — 201 captures fraîches, 12 sous-agents

| ID | Sujet | Priorité | Statut | Vérification |
|---|---|---|---|---|
| ANO-R37 | Faille : le retour Android (`handle_back`) contournait la confirmation d'extraction | P2 | résolu | `GameScreen.handle_back` passe par `_toggle_farm_extract` dès que `farm_can_extract()` est vrai ; script ciblé : premier appui arme la confirmation, second extrait ; `--verify-crystal-return` 275, `--verify-farm` 189 |
| ANO-R38 | Effets : décalage horizontal en 20:9, dessin au-dessus du HUD, animation non figée en pause | P2 | résolu | `effects_node` est placé sous le HUD, compensé par `_world_gutter - camera`, synchronisé aussi en rendu/avance manuelle et mis en pause avec la vue ; script ciblé : ordre d'arbre, position (65, -100), pause/reprise |
| ANO-R39 | Capture CLI de l'écran de chargement vide (`--loading --capture-ui`) | P2 | résolu | l'aperçu de capture rejoue le fondu du titre ; garde centralisée dans `_finish()` (minuterie et entrée ne changent pas de route) ; captures 1600×900 à 1 s et 3 s vérifiées ; `--verify-screens` 682 contrôles |
| ANO-R40 | Atelier 20:9 : cristaux des emplacements décalés hors du panneau | P2 | résolu | `root-anim:145/146/147` ne décale que les cristaux racine de la colonne d'ajout (extra) ; `anim:145/146/147` décale les sprites enfants des emplacements et `crystallsGa/Ra/Ba` leurs compteurs dans la gouttière centrale (extra/2) ; capture 1600×720 `--fill-width --craft` inspectée (cristaux alignés sur x0 dans le panneau centré) et rendu 16:9 inchangé ; `--verify-screens` 682 contrôles |
| ANO-R41 | Module lab : rendu limité à N1–N10 environ (N11–N20 masqués) | P2 | résolu | `CONTENT_MAX_WIDTH = 2000` et grille ajustée à la fenêtre (`grid_scale_for`, `grid_fits`, `_fit_actual` sur la zone réelle de défilement) : rendu 2000×1700 à l'échelle 1:1 avec les 20 colonnes N1–N20 et les 20 types (`gridVisible: true`, sans barre de défilement), vue complète en 1920×1080 (62 %) et 1280×720 (37 %) ; `--verify-modules` 59 contrôles ; `docs/renders/modules/module-lab.png` inspecté |
| ANO-R42 | « RÉSIST. » compte deux fois les PV des modules boucliers | P2 | résolu | `ShipStats.resistance = int(round(hull))` (plus d'ajout de `shield_hp`) ; `tools/balance_matrix.py` aligné sur la même formule ; `docs/ship-parity.json` régénéré (25 cas), `tools/ship_parity.py` et cas de parité `--verify-ship` OK ; simulation, overrides (60, plancher ×0,30) et `docs/BALANCE-MATRIX.md` régénérés ; `--verify-ship` 310, `--verify-progress` 371, `--verify-game` 1166 |
| ANO-R50 | Audit du 23 décembre 2026 : bandeau de vague décentré, solde de l'historique sur CLOSE, doublons FR/RU de la Faille, jauge de carburant pleine en Faille, bouton Annuler mort sur la carte | P2 | résolu | bandeau centré (`WAVE_POSITION.x = 300`, y 108 en campagne pour éviter la distance d'objectif, y 94 en Faille) avec contrôle strict du centre ; historique records décalé sous CLOSE (`HISTORY_TOTALS_OFFSET` 64) avec contrôle de non-chevauchement ; `UI_FARM_CLICK_AGAIN` = « CONFIRMER À NOUVEAU » (FR) et « ПОДТВЕРДИТЬ ЕЩЁ РАЗ » (RU) ; jauge de carburant masquée en Faille (`shows_fuel_gauge`) ; `MapOverlay.button_visibility()` transmis à `MapSkin` et Annuler comparé aux boutons réellement dessinés, cadrage de prévisualisation traité comme point de départ ; 7 captures et rapport dans `docs/renders/control/`, `--render-game` 36/36 à 0 écart (baselines mises à jour), `--render-progress` 6/6, `--verify-screens` 694, `--verify-map-nav` 123, `--verify-farm` 192, `--verify-progress` 373, `--verify-game` 1189, 15 suites 5 099 contrôles |
| ANO-R43 | Tutoriel hangar étape 1 : cible sur toute la grille alors que le texte demande de choisir dans le stock | P2 | résolu | `guide_model.gd` cible l'étape hangar « store » et `hangar_overlay.tutorial_rects()["store"] = current.store_hud_rect` ; captures 1600×720 et 1600×900 inspectées (flèche et cadre sur le panneau STOCK) ; `--verify-hangar-ui` 456, `--verify-user-path` 134, `--verify-screens` 682 |
| ANO-R44 | Espions et aliens moyens dessinés sous la coque du vaisseau | P2 | résolu | ordre de dessin corrigé dans `game_view.gd` : objectif, coque, ennemis, boss, PV du boss, charges laser ; `_draw_objective` ignore une cible morte ; `enemies/spy.png` montre les espions rouges au-dessus de la coque ; `--verify-game` 1166 et `--verify-enemies` 903 |
| ANO-R45 | Cibles tactiles sous 44 px (Passer tutoriel, CONFIGS, historique records) | P3 | résolu | seuil retenu ≥32 px logiques (≥44 px rendus à l'échelle mobile) : Passer tutoriel 26→32, CONFIGS 22→32, fermeture historique records 22→32 et précédent/suivant 26→32 (`HISTORY_CONTROLS_BOTTOM` 38→40) ; `--verify-screens` 682, `--verify-ui-geometry` 69, `--verify-hangar-ui` 456 et `--verify-user-path` 134 |
| ANO-R46 | Ducking modal jamais appelé | P3 | résolu | `Audio.set_modal(true/false)` appelé symétriquement : confirmations et modale des réglages, historique records (set_state/ouverture/fermeture), confirmation boutique, confirmation atelier (état/demande/acceptation/annulation), popup conteneur (setup/fermeture) avec libération dans `_exit_tree` ; `--verify-audio` 123, `--verify-screens` 682 et `--verify-user-path` 134 |
| ANO-R47 | Documentation : dates contradictoires, placeholder `@@ROLE307@@`, sous-compteurs et en-têtes périmés | P3 | résolu | dates d'état au 20 décembre 2026 et build Windows au 16 décembre 2026 (ANOMALIES, RECETTE, FUNCTIONS, STEP10-REGISTRY, LIMITATIONS, README, RELEASE, WINDOWS, BALANCE, TECHNICAL, COMPARAISON, EXTENSION) ; `@@ROLE307@@` remplacé par 3 305 (STEP10-REGISTRY et STEP10) ; sous-compteurs F09/F10/F14/F17/F19/F20 et totaux 5 021 / 1 166 alignés ; `tools/check_docs.py` attend 20 décembre 2026 pour `RECETTE.md` ; `check_counters.py` et `check_docs.py` OK |
| ANO-R48 | Écran de fin de mission : statistiques illisibles, titre d'amélioration incohérent, doubles coches vertes, récompenses peu visibles, HUD visible derrière la fenêtre et durée `00:00` à la reprise | P2 | résolu | modèle `win_panel_model.gd` (télémétrie réelle, durée depuis `report.frames`, `N/A` sans tir, « — » pour un rapport hérité, ventilation exacte des cristaux) et skin `game_win_skin.gd` (tuiles de combat, objectifs, récompenses animées, cartes complètes entièrement tactiles avec états distincts, bouton CONFIRMER L'AMÉLIORATION / CONTINUER) ; HUD masqué et non interactif ; sélection seule au clic, engagement unique verrouillé (`_claim_in_progress`, `_outcome_claimed`), cartes possédées et indisponibles renseignées sans invention, aides avant confirmation en trois langues et titre singulier en liste mixte ; 38 contrôles `--verify-game`, 71 `--verify-reward-recovery`, audit EN/FR/RU `--verify-screens` 682 et 32 captures `--render-game` à 0 écart ; pas de test sur téléphone réel |

| ANO-R49 | Audit du 23 décembre 2026 : fonds HD obsolètes, audits et équilibrage chargés à `y = 0`, matrice de balance périmée | P1 | résolu | `tools/upscale_hd_backdrops.py` régénère les deux WebP HD (4128×2304, 4032×2268) depuis les fonds du 22 décembre, réimport Godot effectué (`--verify-screens` 694, `--verify-hangar-ui` 456) ; `MapModel.level_center_y(level_x)` est le helper unique de la rangée réelle, utilisé par `MapModel.build`, `LevelAudit` et `BalanceSimulation` ; `y` est publié dans `docs/audit/levels.json`/`LEVELS.md`/`levels.csv` et `docs/balance-simulations.json`/`balance-matrix.json`/`.csv` (`--audit-levels` 128/128, 2 048 contrôles ; `--balance-sim` 0 erreur) ; 62 overrides recalculés, matrice régénérée (`D` max 41,34 → 5,09, 45 → 0 niveaux difficiles, 3 → 0 faciles tardifs) ; tests `--verify-progress` 373, `--verify-enemies` 903, `--verify-game` 1189 ; `tools/check_docs.py` et `tools/check_counters.py` OK |
