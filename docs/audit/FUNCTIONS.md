# Audit fonctionnel — Galaxy Siege 3

Version **0.10.0-step10**, état des vérifications au **20 décembre 2026**.
Références : classes AS3 de `apk-work/decompiled/scripts/scripts/`, données
`Data/*.json`, tests Godot, captures de `docs/renders/` et build Windows release.

## 1. Méthode

Chaque domaine a été confronté, lorsque possible, à trois sources :

1. le code AS3 original et les données extraites ;
2. une suite Godot reproductible (`--verify-*`) ou l'audit `--audit-levels` ;
3. une capture ou un rendu, sans considérer la ressemblance visuelle comme une
   preuve de comportement.

Aucune session humaine intégrale n'a été jouée au 20 décembre 2026 (voir
[`RECETTE.md`](RECETTE.md)). Les tests couvrent les règles, les transactions
et les états ; les clics réels, la difficulté et le ressenti ne sont pas
validés par ces suites. La navigation de haut niveau a été exercée par les
routes CLI et les captures, pas par un enchaînement manuel de tous les boutons.

## 2. Matrice fonctionnelle

Légende : **C** conforme au niveau testé, **P** partiel, **NC**
absent/non conforme, **NV** non vérifiable.

| ID | Fonctionnalité | Preuve réellement disponible | État |
| --- | --- | --- | --- |
| F01 | Lancement et chargement des données | exe Windows autonome, 12 JSON, 0 référence non résolue | **C** |
| F02 | Menu principal original | route `main_menu`, 4 boutons, captures 3 résolutions, 5 contrôles écran | **P** (classement externe absent, clics non manuels) |
| F03 | Hangar : affichage, modules, zones, lancement | 456 contrôles `--verify-hangar-ui` (dont 194 navires), captures | **P** (pas de parcours clic complet) |
| F04 | Carte, sélection et retour | 123 contrôles `--verify-map-nav`, défilement continu avec élan, captures carte, audit des 128 nœuds | **C** (logique) |
| F05 | 128 niveaux : chargement et configuration | `--audit-levels` 128/128, 2 048 contrôles | **P** (pas de partie manuelle par niveau) |
| F06 | Progression, déblocages, étoiles | 371 contrôles `--verify-progress`, 128 niveaux modélisés | **C** |
| F07 | Combat complet d'une mission | 1189 contrôles `--verify-game`, tests d'états | **P** (pas de session intégrale) |
| F08 | Physique du vaisseau, carburant, bords | 9 contrôles de déplacement, 4 caméra/limites | **C** |
| F09 | Armes, cadence, ciblage, améliorations | 66 contrôles « différences entre armes », 9 armes 60/61/62, 43+46 laser chargé, 7 cadence, 4 bonus cabine | **P** |
| F10 | Collisions, dégâts, projectiles | 16 collisions et dégâts, 45 boucliers/PV, régression d'impact bouclier | **C** (logique) |
| F11 | Modules, destruction, dernière cabine, défaite | 7 contrôles de défaite, tests de dégâts | **C** |
| F12 | Ennemis petits/moyens/grands et rôles télégraphiés | 903 contrôles `--verify-enemies` (dont 55 dédiés aux rôles : assignation, télégraphes 32/42/42/48 images, dégâts, soin, fureur < 50 % PV, récupération exposée +25 %, ciblage de la cible la plus éloignée à portée, surcharge alliée +15 % sur 90 images, déterminisme), captures de tailles | **P** (timings/animations et nouvelle lisibilité des rôles non comparés à l'original) |
| F13 | Espion alien | 11 contrôles dédiés | **C** (règles) |
| F14 | Vagues, apparitions, plafond, rôles par taille | 22 contrôles vagues et apparitions (`--verify-enemies`), configurations des 128 niveaux, rôles déterministes sans RNG supplémentaire (niveau 0 neutre) | **C** (configuration) |
| F15 | Base-boss, phases, paliers, tourelles, faisceaux, rayons, bras | contrôles boss et ennemis ; rayons (44 pas) et bras (`dragTarget`/`rSpeed`) alignés AS3 ; faisceaux : oscillation lente des émetteurs autour du cœur (période ~177–199 frames, proche des timelines AS3), collision sur le faisceau visible (segment 290 px, premier module par impact, recharge 36 frames par faisceau et par cible, faisceaux superposés testés) ; phase 3 : 3 paliers `combat_stage` (assaut/pression/dernier souffle), zones télégraphiées 54/50/46 images, vulnérabilité 120/96/72 images (cœur +50/+75/+100 %, faisceaux/rayons/parties/bras réellement figés), 22 contrôles dédiés (16 paliers/télégraphes/vulnérabilité/récompense + 6 paliers 2 et 3), audit comportemental des 128 niveaux, captures | **P** (faisceaux, visuel et timings non comparés à une vidéo) |
| F16 | Projectiles ennemis | 11 contrôles, même `ProjectileSystem` | **C** (logique) |
| F17 | Ressources, grappin, conteneurs | 15 contrôles ressources/grappin, 11 conteneurs par niveau, audit par niveau | **P** (type exact des conteneurs incertain) |
| F18 | Économie : cristaux, achat, revente, historique | 19 contrôles économie, 20 contrôles historique (`ShipState` v6, 100 entrées, 9 types, 4 monnaies, rollback, migration v5 → v6), 7 récompenses, panneau records paginé ; paliers cosmétiques 3 800 cristaux | **P** (IAP exclu, pas de clic manuel) |
| F19 | Récompenses de fin de niveau | 7 contrôles récompenses (`--verify-progress`), 10 victoire par le cœur, 23 navigation des récompenses, supplément tardif (+496 cristaux niveaux 64–128), tirage corrigé (HEAL/CALL/NUKE tirables), captures ; récompense de boss adaptée (base + 1 par palier franchi, soit base + 2 vérifié à l'audit) créditée une fois et conservée dans le rapport/la récompense en attente (`bossBonus`, `bossStages`) | **P** (choix non cliqué manuellement) |
| F20 | Sauvegarde, rechargement, `.bak` | 26 contrôles sauvegarde, 6 validation, 20 fichiers illisibles, migration v5 → v6, exe Windows, corruption réelle, lecture transactionnelle | **C** Windows / **NV** Android |
| F21 | Transitions entre scènes | routeur, fondu, retours, captures | **P** (tous les écrans ne sont pas reproduits) |
| F22 | Victoire par destruction du cœur | 10 contrôles, audit par projectile réel sur 128 niveaux | **C** (condition) / **P** (parcours manuel) |
| F23 | Défaite par destruction du vaisseau | 7 contrôles défaite et dernière cabine | **C** |
| F24 | Boutique et catégories | capture réelle, tests de prix/vente | **P** (premium non achetable) |
| F25 | Réglages audio et retour | route, capture, 130 contrôles audio (dont réglages atomiques), `returnRoute` | **P** (boutons non cliqués manuellement) |
| F26 | Audio : 65 MP3, musiques, effets, volumes | 130 contrôles, catalogue et associations AS3, pause sur `APPLICATION_PAUSED`/`RESUMED` | **P** (pas d'écoute intégrale) |
| F27 | Graphismes, animations, effets | 11 comparaisons statiques, 1 118 PNG, captures | **P** (runtime non comparé image par image) |
| F28 | HUD de partie | captures jeu, contrôles de ressources graphiques | **P** |
| F29 | Trophées et écran de trophées | route, 5 trophées, compteurs, seuils, auto-scroll, étoiles, son 1 et notification, 689 contrôles écran | **P** (notification Android physique non testée) |
| F30 | Achats intégrés, paquets de cristaux | volontairement absents | **NC** |
| F31 | Niveaux de modules 11–20 | 1–20 pour les modules standards et les nouvelles armes 60/61/62, 1–38 pour le module fabriqué 50 ; autres types à 20 maximum (grappin relevé de 3 à 20), récompenses 3 pour `57` et `55`, 1 pour `56` (NUKE 55 niveau 3 rendu récompensable le 19 décembre 2026, maxLevel 3, prix 600) ; 59 contrôles modules | **C** (règles AS3, extension NUKE documentée) |
| F32 | Langues EN/FR/RU | 143 textes par langue + 386 libellés UI (`Data/ui_texts.json`, dont 18 pour l'historique économique) et 101 libellés UX (`Data/ux_texts.json`) EN/FR/RU ; écran `language_select` avant l'accueil au premier lancement (choix persisté atomiquement), sélecteur dans les réglages, bouton langue dans le tutoriel ; tous les écrans couverts ; sélection clavier/manette/souris/tactile et focus visibles sur tous les écrans ; `--verify-screens` (689 contrôles) contrôle en strict les écrans dans les trois langues (débordements, troncatures, collisions), les 386 clés couvertes par langue et la sélection ; `--verify-user-path` vérifie le bouton langue du tutoriel et la détection de locale | **P** (relecture native non faite) |
| F33 | `details`, `recordsRoom` | routes et scènes livrées, fiche planète et records locaux avec historique économique consultable, musique 41 jouée, captures | **C** (hors classement Google Play) |
| F34 | Session de jeu complète, du lancement à la fin | couverte par suites (`--verify-crystal-return`, `--verify-reward-recovery`, `--verify-progress`) ; pas de session humaine | **NV** (manuel) |
| F35 | Version Windows installable et stable | exe release autonome reconstruit le 16 décembre 2026, testé après export, 0 crash observé | **P** (pas de test longue durée/FPS) |
| F36 | Version Android installable et tactile | AAB release Reborn réexporté le 21 décembre 2026 (code 1009, package `galaxysiegereborn.apk`, clé de test, contrôle statique seul), APK universel Reborn (code 1005), ancien AAB/APK `voidframe` et APK/AAB du 1er décembre présents ; pas d'APK debug ; aucun appareil/émulateur | **NV** |
| F37 | Contrôles clavier/souris/tactile | entrées unifiées, tests souris/tactile headless | **P** Windows / **NV** Android physique |
| F38 | Performance, mémoire, consommation | aucune instrumentation FPS/mémoire ; sorties `--verify-game`, `--verify-audio` et `--verify-enemies` propres | **NV** |
| F39 | Environnements de niveau | astéroïdes, turbulence et gravité attribués en cycle strict hors tutoriel (Faille et tests de boss neutres) ; 39 contrôles `--verify-game` (télégraphes, plafond, impact, tir allié/ennemi, départ hors cadre 20:9, poussée, attraction dont centre du puits, budget mobile, 12 libellés EN/FR/RU bornés) et HUD audité dans `--verify-screens` | **P** (logique testée, pas de session manuelle ni appareil réel) |

## 3. Écrans et navigation

| Écran original | État dans la reconstruction | Preuve |
| --- | --- | --- |
| `mainMenu` | fonctionnel | route par défaut, 4 boutons, captures |
| `hangar` | fonctionnel | route, captures, 456 contrôles |
| `mapScene` | fonctionnel | route, modèle de carte, captures |
| `shop` | fonctionnel pour les modules standards | route, capture, tests économie |
| `settings` | fonctionnel | route, capture, contrôles audio, `returnRoute` |
| `level1` / jeu | fonctionnel | route, captures, 1189 contrôles |
| `trophyRoom` | fonctionnel | route, 5 trophées, capture, animations et son |
| `winroom` | fonctionnel | route, capture, `WINNER` |
| `viewer` | outil de rendu, pas un écran de jeu | route de développement |
| `details` | fonctionnel | route, fiche planète, capture, musique 41 |
| `recordsRoom` | fonctionnel (local) | route, records locaux, capture ; classement Google Play absent |
| `craft` | fonctionnel | route, formules, aperçu, fabrication et textes volants |

Le retour depuis le hangar, la carte, la boutique et les réglages passe par le
routeur. Après la victoire finale, la reconstruction ouvre `winroom`, applique
le reset final de la progression de partie (persisté, trophées permanents
conservés) et revient au hangar ; l'AS3 ferme les scènes à la place.

## 4. Enchaînement de session

L'enchaînement logique couvert par les tests et les routes est :

`démarrage → menu → hangar → carte → niveau → combat → victoire/défaite →
récompense → sauvegarde → reprise`.

Ce parcours est couvert par les suites et la récupération de récompense, mais
il n'a pas été parcouru en une seule session humaine avec tous les choix de
récompense, achats, sauvegarde et fermeture. Cette session est **non
vérifiée** (F34), et non un succès déduit des tests unitaires ; voir
[`RECETTE.md`](RECETTE.md).

## 5. Principales limites fonctionnelles

- Les modules premium, l'IAP, les paquets de cristaux et le classement
  Google Play ne sont pas reproductibles localement.
- Les plafonds courants sont 20 pour les modules standards, les nouvelles
  armes 60/61/62 et le grappin (relevé de 3 à 20), 38 pour le module fabriqué
  50, avec les récompenses limitées à 3 pour `57` et `55`, 1 pour `56`.
- La difficulté, les timings, le rendu visuel et les animations ne sont pas
  comparés à une vidéo originale ; les notifications Android ne sont pas
  testées sur appareil.
- Android n'a pas été exécuté sur un appareil réel.
- La session de recette humaine complète reste à faire.

## Passe correctifs et perfectionnement du 19 décembre 2026

- **Audio** : polyphonie bornée (16 voix globales, 3 par identifiant), vol de
  la plus ancienne voix, arrêt ciblé et annulation des effets différés ;
  130 contrôles `--verify-audio`.
- **Sauvegardes** : export/import texte avec empreinte SHA-256 tronquée (non authentifiée), import
  transactionnel avec `.bak`, boutons Exporter/Importer dans les réglages et
  statut localisé (386 clés UI × 3 langues) ; 310 contrôles `--verify-ship`,
  689 contrôles `--verify-screens`.
- **Mobile** : tests 21:9 et zones sûres simulées ; 1124 contrôles
  `--verify-game`, 192 `--verify-farm`, 456 `--verify-hangar-ui`.
- **Phase 3 (19 décembre 2026)** : rôles d'ennemis renforcés (fureur, zigzag,
  récupération exposée, ciblage distant, surcharge) et boss à trois paliers
  (télégraphes lisibles, vulnérabilité 120/96/72 images avec armes figées,
  récompense adaptée) ; `--verify-enemies` 903, `--verify-game` 1124, audit
  comportemental des 128 niveaux **2 048** contrôles (`128 × 16` : paliers 2 et
  3 franchis, 3 zones télégraphiées 46 images, vulnérabilité 72 images avec
  faisceaux/rayons/parties figés, reprise, récompense base + 2), total
  15 suites **5 039 contrôles**, 0 échec ; matrice en budget effectif
  (12 972 à cette passe, 13 468 depuis le supplément tardif). Limites : lisibilité et ressenti
  non validés en main ni sur appareil réel.
- **Historique économique et rééquilibrage (19 décembre 2026)** :
  `ShipState` v6 (`economyHistory`, 100 entrées, 9 types, 4 monnaies, solde
  après opération, migration v5 → v6), panneau HISTORIQUE paginé dans records
  (7 entrées, bouton masqué si vide), 18 clés EN/FR/RU (386 clés UI) ;
  supplément tardif +496 cristaux, paliers cosmétiques 3 800 cristaux (28,2 %
  du budget effectif 13 468), `roll_award` corrigé (HEAL/CALL/NUKE tirables), NUKE (55) niveau 3 récompensable (maxLevel 3, prix 600), crédit de type inconnu refusé et séquences relues normalisées ;
  `--verify-ship` 310, `--verify-progress` 371, `--verify-screens` 689,
  `--verify-farm` 192, `--verify-crystal-return` 275,
  `--verify-reward-recovery` 71 ; 15 suites **5 064 contrôles**, 0 échec.
  Limites : pas de session manuelle ni de test Android réel.
- **Licences** : 5 presets filtrés et `tools/check_export_hygiene.py` ; dépôt
  public et assets commerciaux encore présents (version distribuable non prête).
- **Android** : AAB release Reborn réexporté le 21 décembre 2026 (versionCode
  1009, 159 132 753 o, SHA-256
  `af0e167231b63bdb7b9b04fcb4306977b2b4058e45471b8b3de9f71c6999cdca`, package
  `galaxysiegereborn.apk`, nom affiché `Galaxy Siege: Reborn`), signé avec la
  clé de test locale, contrôles statiques OK ; il inclut le kit lance-roquettes
  complet, la migration du dossier `user://` et les correctifs d'audit du
  21 décembre ; l'APK universel présent reste dérivé de l'AAB précédent
  (code 1005) ; aucun test sur appareil.





