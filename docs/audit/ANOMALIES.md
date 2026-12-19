# Anomalies, corrections et reports

Version **0.10.0-step10**, état au **15 décembre 2026**. Priorités : **P0**
bloquant, **P1** important, **P2** moyen, **P3** mineur ou limite de validation.

## 1. Corrections historiques conservées

### ANO-01 — Impact sur un bouclier

- **Priorité initiale** : P1.
- **Symptôme** : `Nonexistent function 'stat' in base 'RefCounted
  (GameShipModule)'` lors d'un impact de projectile sur un bouclier.
- **Cause** : `GameController.damage_ship_module()` appelait `module.stat()`,
  méthode de `ShipModule` absente du module runtime.
- **Correction** : `float(module.weapon_range)`.
- **Validation actuelle** : `--verify-game` 1027/1027 ; l'erreur n'apparaît plus.

### ANO-02 — Principal corrompu après restauration `.bak`

- **Priorité initiale** : P1.
- **Symptôme** : le profil était rechargé depuis `.bak`, mais le fichier
  principal restait corrompu et la récupération se répétait.
- **Correction** : `_rewrite_recovered_save()` réécrit le principal via `.tmp`
  sans supprimer le `.bak`.
- **Validation actuelle** : `--verify-progress` 320/320, corruption réelle et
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
- **Validation actuelle** : `--verify-enemies` 801/801, dont quatre contrôles
  sur le niveau 4 avec l'espion vivant, y compris un pas de jeu complet qui
  vérifie que la caméra suit le vaisseau après les 35 frames de verrou.

## 2. Corrections de l'étape 10

| ID | Priorité | Anomalie | Correction | Preuve |
| --- | :---: | --- | --- | --- |
| STEP10-01 | P1 | `SAVE20` validé au premier sauvetage | compteur et seuil 10 | 267 contrôles de progression, 0/10 à 9, 10/10 au dixième |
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
| ANO-R03 | Niveaux de modules 11–20 | P2 | résolu (règles AS3) | modules standards et nouvelles armes 60/61/62 jusqu'à 20, module 50 jusqu'à 38 ; autres types à 20 maximum (grappin relevé de 3 à 20), récompenses 3 pour `57`, 2 pour `55`, 1 pour `56` |
| ANO-R04 | Animations de trophées et notifications | P3 | résolu (logique) | auto-scroll, étoiles, son 1 et notification livrés ; notification Android non testée sur appareil |
| ANO-R05 | Langue EN/RU non sélectionnable | P3 | résolu (écrans complets) | écran `language_select` avant l'accueil au premier lancement (choix persisté), sélecteur EN/FR/RU dans les réglages et bouton langue dans le tutoriel ; `Data/ui_texts.json` (271 clés EN/FR/RU) couvre tous les écrans, `Data/ux_texts.json` (101 clés) le tutoriel, les infobulles et le popup des conteneurs ; sélection clavier/manette/souris/tactile et focus visibles contrôlés ; relecture native non faite |
| ANO-R06 | Terrain, RNG, rendu de boss et glow approximés | P2 | partiel | rayons et bras alignés AS3 ; faisceaux à oscillation lente autour du cœur (période ~177 frames, timings des timelines approchés), collision sur le faisceau visible, un module par impact et recharge 36 frames par faisceau et par cible testées (faisceaux superposés au niveau 32) ; restent terrain fBm, RNG variante B et glow, sans vidéo de comparaison |
| ANO-R07 | Aucun test Android physique/émulateur | P1 (validation) | bloqué | pas d'appareil, pas d'émulateur, hyperviseur absent |
| ANO-R08 | 1 son incertain (39), 1 inutilisé (62) | P3 | documenté | son 1 joué avec l'animation de trophée, son 41 avec `details`, 58/60/61 dans `GameScreen`, 26/38/56 sur les modules à bouton |
| ANO-R09 | Avertissements ObjectDB des suites de test | P3 | résolu | `--verify-game`, `--verify-audio` et `--verify-enemies` sans instance ObjectDB, RID ni ressource restante ; `--verify-screens` et audit propres |
| ANO-R10 | Session humaine complète non jouée | P2 (validation) | non fait | aucune automatisation ne remplace un parcours |
| ANO-R11 | Pas de vidéo originale de gameplay | P2 (validation) | bloqué | comparaison temporelle impossible |
| ANO-R12 | FPS/mémoire/chauffe non instrumentés | P3 | non fait | nécessite profiler/appareil |
| ANO-R13 | Exe non signé ; APK et AAB présents avec clé de test (pas d'APK debug) | P3 | documenté | aucun certificat de production fourni ; build Windows release du 15 décembre 2026 non signé |
| ANO-R14 | `GameplayScene.reset()` final après `winroom` | P2 | résolu | reset appliqué et persisté par `winroom`, trophées permanents conservés, reprise après kill couverte |
| ANO-R15 | Scripts de test compilés dans les exports | P3 | résolu | `main.gd` charge les suites à la demande ; presets release Windows et AAB excluent tests et outils de dev |
| ANO-R16 | Défauts des écrans mobiles (Scores, Boutique, Trophées, Menu, Réglages) | P2 | résolu | croix de fermeture active et bouton retour encadré dans records, boutons verts et lecteur inertes masqués, panneau boutique rétréci, VENDRE décalé et bouton restaurer masqué, titre de trophée remonté et texte vide localisé, CONTINUE localisé (le bouton « Plus de jeux » a ensuite été retiré le 18 décembre 2026), bouton FR encadré, fond plein stage des bandes latérales Android ; `--verify-screens` 543 contrôles |

## 4. Priorisation finale

Aucune anomalie **P0** de code n'est connue sur Windows. La P1 restante
concerne la validation Android réelle (ANO-R07). Les P2 restantes sont l'IAP
et le classement Google Play (ANO-R02), la recette manuelle (ANO-R10) et les
approximations sans vidéo de référence (ANO-R06/ANO-R11). Le projet est
consolidé comme version Windows stable et documentée, pas comme une parité
totale avec l'APK.
