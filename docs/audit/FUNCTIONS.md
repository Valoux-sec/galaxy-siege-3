# Audit fonctionnel — Galaxy Siege 3

Version **0.10.0-step10**. Références : classes AS3 de
`apk-work/decompiled/scripts/scripts/`, données `Data/*.json`, tests Godot,
captures de `docs/renders/` et du binaire Windows.

## 1. Méthode

Chaque domaine a été confronté, lorsque possible, à trois sources :

1. le code AS3 original et les données extraites ;
2. une suite Godot reproductible (`--verify-*`) ou l'audit `--audit-levels` ;
3. une capture ou un rendu, sans considérer la ressemblance visuelle comme une
   preuve de comportement.

Aucune session humaine intégrale n'a été jouée. Les tests couvrent les règles,
les transactions et les états ; les clics réels, la difficulté et le ressenti
ne sont pas validés par ces suites. La navigation de haut niveau a été
exercée par les routes CLI et les captures, pas par un enchaînement manuel de
tous les boutons.

## 2. Matrice fonctionnelle

Légende : **C** conforme au niveau testé, **P** partiel, **NC**
absent/non conforme, **NV** non vérifiable.

| ID | Fonctionnalité | Preuve réellement disponible | État |
| --- | --- | --- | --- |
| F01 | Lancement et chargement des données | exe Windows autonome, 12 JSON, 0 référence non résolue | **C** |
| F02 | Menu principal original | route `main_menu`, 4 boutons, captures 3 résolutions, 5 contrôles écran | **P** (classement externe absent, clics non manuels) |
| F03 | Hangar : affichage, modules, zones, lancement | 120 contrôles `--verify-hangar-ui`, captures | **P** (pas de parcours clic complet) |
| F04 | Carte, sélection et retour | 106 contrôles `--verify-map-nav`, captures carte, audit des 128 nœuds | **C** (logique) |
| F05 | 128 niveaux : chargement et configuration | `--audit-levels` 128/128, 1 408 contrôles | **P** (pas de partie manuelle par niveau) |
| F06 | Progression, déblocages, étoiles | 267 contrôles `--verify-progress`, 128 niveaux modélisés | **C** |
| F07 | Combat complet d'une mission | 480 contrôles `--verify-game`, tests d'états | **P** (pas de session intégrale) |
| F08 | Physique du vaisseau, carburant, bords | 9 contrôles de déplacement, 4 caméra/limites | **C** |
| F09 | Armes, cadence, ciblage, améliorations | 39 contrôles d'armes, 7 cadence, 4 bonus cabine | **P** |
| F10 | Collisions, dégâts, projectiles | 7 collisions, 10 boucliers/PV, régression d'impact bouclier | **C** (logique) |
| F11 | Modules, destruction, dernière cabine, défaite | 7 contrôles de défaite, tests de dégâts | **C** |
| F12 | Ennemis petits/moyens/grands | 894 contrôles ennemis, captures de tailles | **P** (timings/animations non comparés) |
| F13 | Espion alien | 11 contrôles dédiés | **C** (règles) |
| F14 | Vagues, apparitions, plafond | 16 contrôles vagues, configurations des 128 niveaux | **C** (configuration) |
| F15 | Base-boss, phases, tourelles, faisceaux, rayons | 36 contrôles boss, 12 attaques, captures | **P** (intérieurs/trajectoires approximés) |
| F16 | Projectiles ennemis | 11 contrôles, même `ProjectileSystem` | **C** (logique) |
| F17 | Ressources, grappin, conteneurs | 8 contrôles ressources/grappin, audit par niveau | **P** (type exact des conteneurs incertain) |
| F18 | Économie : cristaux, achat, revente | 16 contrôles économie, 3 récompenses | **P** (IAP exclu) |
| F19 | Récompenses de fin de niveau | 3 contrôles récompenses, 8 victoire, captures | **P** (choix non cliqué manuellement) |
| F20 | Sauvegarde, rechargement, `.bak` | 23 contrôles sauvegarde, exe Windows, corruption réelle, lecture transactionnelle | **C** Windows / **NV** Android |
| F21 | Transitions entre scènes | routeur, fondu, retours, captures | **P** (tous les écrans ne sont pas reproduits) |
| F22 | Victoire par destruction du cœur | 8 contrôles, audit par projectile réel sur 128 niveaux | **C** (condition) / **P** (parcours manuel) |
| F23 | Défaite par destruction du vaisseau | 7 contrôles défaite et dernière cabine | **C** |
| F24 | Boutique et catégories | capture réelle, tests de prix/vente | **P** (premium non achetable) |
| F25 | Réglages audio et retour | route, capture, 105 contrôles audio, `returnRoute` | **P** (boutons non cliqués manuellement) |
| F26 | Audio : 62 MP3, musiques, effets, volumes | 105 contrôles, catalogue et associations AS3 | **P** (pas d'écoute intégrale) |
| F27 | Graphismes, animations, effets | 11 comparaisons statiques, 766 PNG, captures | **P** (runtime non comparé image par image) |
| F28 | HUD de partie | captures jeu, contrôles de ressources graphiques | **P** |
| F29 | Trophées et écran de trophées | route, 5 trophées, compteurs, seuils, 18 contrôles | **P** (animations/notifications absentes) |
| F30 | Achats intégrés, paquets de cristaux | volontairement absents | **NC** |
| F31 | Niveaux de modules 11–20 | catalogue 20 pour 10/15/30 ; statistiques 11–20 calculées, à valider | **P** (validation) |
| F32 | Langues EN/FR/RU | 143 textes par langue ; sélecteur EN/FR/RU dans le menu et les réglages, couverture partielle | **P** |
| F33 | `details`, `recordsRoom` | `details` squelette, `records` partiel | **P** (partiel) |
| F34 | Session de jeu complète, du lancement à la fin | non jouée manuellement | **NV** |
| F35 | Version Windows installable et stable | exe autonome, lancements de validation, 0 crash observé | **P** (pas de test longue durée/FPS) |
| F36 | Version Android installable et tactile | APK release/debug et AAB signé construits ; aucun appareil/émulateur | **NV** |
| F37 | Contrôles clavier/souris/tactile | entrées unifiées, tests souris/tactile headless | **P** Windows / **NV** Android physique |
| F38 | Performance, mémoire, consommation | aucune instrumentation FPS/mémoire ; avertissements de sortie de test | **NV** |

## 3. Écrans et navigation

| Écran original | État dans la reconstruction | Preuve |
| --- | --- | --- |
| `mainMenu` | fonctionnel | route par défaut, 4 boutons, captures |
| `hangar` | fonctionnel | route, captures, 120 contrôles |
| `mapScene` | fonctionnel | route, modèle de carte, captures |
| `shop` | fonctionnel pour les modules standards | route, capture, tests économie |
| `settings` | fonctionnel | route, capture, contrôles audio, `returnRoute` |
| `level1` / jeu | fonctionnel | route, captures, 480 contrôles |
| `trophyRoom` | fonctionnel | route, 5 trophées, capture, 18 contrôles |
| `winroom` | fonctionnel | route, capture, `WINNER` |
| `viewer` | outil de rendu, pas un écran de jeu | route de développement |
| `details` | absent | — |
| `recordsRoom` | absent | — |
| `craft` | fonctionnel (simplifié) | route, formules, aperçu et fabrication |

Le retour depuis le hangar, la carte, la boutique et les réglages passe par le
routeur. Après la victoire finale, la reconstruction ouvre directement
`winroom` et revient au menu ; l'AS3 passe par le hangar et réinitialise la
progression de partie, ce qui reste une différence documentée.

## 4. Enchaînement de session

L'enchaînement logique couvert par les tests et les routes est :

`démarrage → menu → hangar → carte → niveau → combat → victoire/défaite →
récompense → retour hangar/carte`.

Il n'a pas été parcouru en une seule session humaine avec tous les choix de
récompense, achats, sauvegarde et fermeture. Cette session est **non
vérifiée** (F34), et non un succès déduit des tests unitaires.

## 5. Principales limites fonctionnelles

- `details` et `recordsRoom` ne sont pas compensés par des captures.
- Les modules premium et l'IAP ne sont pas reproductibles localement.
- Les récompenses de modules au-delà du niveau 10 ne sont pas proposées.
- Les animations de trophées et notifications Android sont absentes.
- La difficulté, les timings et les trajectoires ne sont pas comparés à une
  vidéo originale.
- Android n'a pas été exécuté sur un appareil.
