# Audit fonctionnel — Galaxy Siege 3

Version **0.10.0-step10**, état des vérifications au **15 décembre 2026**.
Références : classes AS3 de `apk-work/decompiled/scripts/scripts/`, données
`Data/*.json`, tests Godot, captures de `docs/renders/` et build Windows release.

## 1. Méthode

Chaque domaine a été confronté, lorsque possible, à trois sources :

1. le code AS3 original et les données extraites ;
2. une suite Godot reproductible (`--verify-*`) ou l'audit `--audit-levels` ;
3. une capture ou un rendu, sans considérer la ressemblance visuelle comme une
   preuve de comportement.

Aucune session humaine intégrale n'a été jouée au 15 décembre 2026 (voir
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
| F03 | Hangar : affichage, modules, zones, lancement | 417 contrôles `--verify-hangar-ui` (dont 194 navires), captures | **P** (pas de parcours clic complet) |
| F04 | Carte, sélection et retour | 123 contrôles `--verify-map-nav`, défilement continu avec élan, captures carte, audit des 128 nœuds | **C** (logique) |
| F05 | 128 niveaux : chargement et configuration | `--audit-levels` 128/128, 1 408 contrôles | **P** (pas de partie manuelle par niveau) |
| F06 | Progression, déblocages, étoiles | 320 contrôles `--verify-progress`, 128 niveaux modélisés | **C** |
| F07 | Combat complet d'une mission | 1036 contrôles `--verify-game`, tests d'états | **P** (pas de session intégrale) |
| F08 | Physique du vaisseau, carburant, bords | 9 contrôles de déplacement, 4 caméra/limites | **C** |
| F09 | Armes, cadence, ciblage, améliorations | 39 contrôles d'armes, 7 cadence, 4 bonus cabine | **P** |
| F10 | Collisions, dégâts, projectiles | 7 collisions, 10 boucliers/PV, régression d'impact bouclier | **C** (logique) |
| F11 | Modules, destruction, dernière cabine, défaite | 7 contrôles de défaite, tests de dégâts | **C** |
| F12 | Ennemis petits/moyens/grands | 801 contrôles `--verify-enemies`, captures de tailles | **P** (timings/animations non comparés) |
| F13 | Espion alien | 11 contrôles dédiés | **C** (règles) |
| F14 | Vagues, apparitions, plafond | 16 contrôles vagues, configurations des 128 niveaux | **C** (configuration) |
| F15 | Base-boss, phases, tourelles, faisceaux, rayons, bras | contrôles boss et ennemis ; rayons (44 pas) et bras (`dragTarget`/`rSpeed`) alignés AS3 ; faisceaux : oscillation lente des émetteurs autour du cœur (période ~177–199 frames, proche des timelines AS3), collision sur le faisceau visible (segment 290 px, premier module par impact, recharge 36 frames par faisceau et par cible, faisceaux superposés testés), captures | **P** (faisceaux, visuel et timings non comparés à une vidéo) |
| F16 | Projectiles ennemis | 11 contrôles, même `ProjectileSystem` | **C** (logique) |
| F17 | Ressources, grappin, conteneurs | 8 contrôles ressources/grappin, audit par niveau | **P** (type exact des conteneurs incertain) |
| F18 | Économie : cristaux, achat, revente | 16 contrôles économie, 3 récompenses | **P** (IAP exclu) |
| F19 | Récompenses de fin de niveau | 3 contrôles récompenses, 8 victoire, captures | **P** (choix non cliqué manuellement) |
| F20 | Sauvegarde, rechargement, `.bak` | 23 contrôles sauvegarde, exe Windows, corruption réelle, lecture transactionnelle | **C** Windows / **NV** Android |
| F21 | Transitions entre scènes | routeur, fondu, retours, captures | **P** (tous les écrans ne sont pas reproduits) |
| F22 | Victoire par destruction du cœur | 8 contrôles, audit par projectile réel sur 128 niveaux | **C** (condition) / **P** (parcours manuel) |
| F23 | Défaite par destruction du vaisseau | 7 contrôles défaite et dernière cabine | **C** |
| F24 | Boutique et catégories | capture réelle, tests de prix/vente | **P** (premium non achetable) |
| F25 | Réglages audio et retour | route, capture, 114 contrôles audio, `returnRoute` | **P** (boutons non cliqués manuellement) |
| F26 | Audio : 65 MP3, musiques, effets, volumes | 114 contrôles, catalogue et associations AS3 | **P** (pas d'écoute intégrale) |
| F27 | Graphismes, animations, effets | 11 comparaisons statiques, 766 PNG, captures | **P** (runtime non comparé image par image) |
| F28 | HUD de partie | captures jeu, contrôles de ressources graphiques | **P** |
| F29 | Trophées et écran de trophées | route, 5 trophées, compteurs, seuils, auto-scroll, étoiles, son 1 et notification, 543 contrôles écran | **P** (notification Android physique non testée) |
| F30 | Achats intégrés, paquets de cristaux | volontairement absents | **NC** |
| F31 | Niveaux de modules 11–20 | 1–20 pour les modules standards et les nouvelles armes 60/61/62, 1–38 pour le module fabriqué 50 ; autres types à 20 maximum (grappin relevé de 3 à 20), récompenses 3 pour `57`, 2 pour `55`, 1 pour `56` ; 51 contrôles modules | **C** (règles AS3) |
| F32 | Langues EN/FR/RU | 143 textes par langue + 271 libellés UI (`Data/ui_texts.json`) et 101 libellés UX (`Data/ux_texts.json`) EN/FR/RU ; écran `language_select` avant l'accueil au premier lancement (choix persisté), sélecteur dans les réglages, bouton langue dans le tutoriel ; tous les écrans couverts ; sélection clavier/manette/souris/tactile et focus visibles sur tous les écrans ; `--verify-screens` (543 contrôles) contrôle en strict les écrans dans les trois langues (débordements, troncatures, collisions), les 271 clés couvertes par langue et la sélection ; `--verify-user-path` vérifie le bouton langue du tutoriel et la détection de locale | **P** (relecture native non faite) |
| F33 | `details`, `recordsRoom` | routes et scènes livrées, fiche planète et records locaux, musique 41 jouée, captures | **C** (hors classement Google Play) |
| F34 | Session de jeu complète, du lancement à la fin | couverte par suites (`--verify-crystal-return`, `--verify-reward-recovery`, `--verify-progress`) ; pas de session humaine | **NV** (manuel) |
| F35 | Version Windows installable et stable | exe release autonome reconstruit le 15 décembre 2026, testé après export, 0 crash observé | **P** (pas de test longue durée/FPS) |
| F36 | Version Android installable et tactile | APK et AAB présents (1er décembre 2026, clé de test ; pas d'APK debug) ; aucun appareil/émulateur | **NV** |
| F37 | Contrôles clavier/souris/tactile | entrées unifiées, tests souris/tactile headless | **P** Windows / **NV** Android physique |
| F38 | Performance, mémoire, consommation | aucune instrumentation FPS/mémoire ; sorties `--verify-game`, `--verify-audio` et `--verify-enemies` propres | **NV** |

## 3. Écrans et navigation

| Écran original | État dans la reconstruction | Preuve |
| --- | --- | --- |
| `mainMenu` | fonctionnel | route par défaut, 4 boutons, captures |
| `hangar` | fonctionnel | route, captures, 417 contrôles |
| `mapScene` | fonctionnel | route, modèle de carte, captures |
| `shop` | fonctionnel pour les modules standards | route, capture, tests économie |
| `settings` | fonctionnel | route, capture, contrôles audio, `returnRoute` |
| `level1` / jeu | fonctionnel | route, captures, 1036 contrôles |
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
  50, avec les récompenses limitées à 3 pour `57`, 2 pour `55` et 1 pour `56`.
- La difficulté, les timings, le rendu visuel et les animations ne sont pas
  comparés à une vidéo originale ; les notifications Android ne sont pas
  testées sur appareil.
- Android n'a pas été exécuté sur un appareil réel.
- La session de recette humaine complète reste à faire.
