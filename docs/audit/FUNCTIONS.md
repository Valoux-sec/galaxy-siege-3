# Audit fonctionnel — Galaxy Siege 3

Version 0.9.0-step9. Références : classes AS3 de
`apk-work/decompiled/scripts/scripts/`, données `Data/*.json`, tests Godot,
captures de `docs/renders/` et captures Windows de `captures/`.

## 1. Méthode et portée

Chaque domaine a été confronté à trois sources lorsque c'était possible :

1. le code AS3 original et les données extraites ;
2. une suite Godot reproductible (`--verify-*`) ou l'audit `--audit-levels` ;
3. une capture ou un rendu, sans considérer la ressemblance visuelle comme une
   preuve de comportement.

Aucune session humaine intégrale n'a été jouée. Les tests couvrent les règles,
les transactions et les états ; les clics réels, la difficulté et le ressenti
ne sont donc pas validés par ces suites. La navigation de haut niveau a été
exercée par les routes CLI et les captures, pas par un enchaînement manuel de
tous les boutons.

## 2. Matrice fonctionnelle

Légende : **C** conforme, **P** partiel, **NC** non conforme/absent,
**NV** non vérifiable.

| ID | Fonctionnalité | Preuve réellement disponible | État |
| --- | --- | --- | --- |
| F01 | Lancement et chargement des données | exe Windows autonome, 12 JSON, 0 référence non résolue | **C** |
| F02 | Hangar : affichage, modules, zones, lancement | 26 contrôles `--verify-hangar-ui`, captures, comparaison statique | **P** (pas de parcours clic complet) |
| F03 | Menu principal original | symbole statique seulement ; aucune route fonctionnelle | **NC** |
| F04 | Carte, sélection et retour | modèle 26 contrôles, captures carte, audit des 128 nœuds | **C** (logique) |
| F05 | 128 niveaux : chargement et configuration | `--audit-levels` 128/128, 1 408 contrôles | **P** (pas de partie manuelle par niveau) |
| F06 | Progression, déblocages, étoiles | 134 contrôles `--verify-progress`, 128 niveaux modélisés | **C** |
| F07 | Combat complet d'une mission | 216 contrôles `--verify-game`, tests d'états | **P** (pas de session intégrale) |
| F08 | Physique du vaisseau, carburant, bords | 9 contrôles de déplacement, 4 caméra/limites | **C** |
| F09 | Armes, cadence, ciblage, améliorations | 39 contrôles d'armes, 7 cadence, 4 bonus cabine | **P** (pas de test manuel de chaque module) |
| F10 | Collisions, dégâts, projectiles | 7 collisions, 10 boucliers/PV, régression d'impact bouclier | **C** (logique) |
| F11 | Modules, destruction, dernière cabine, défaite | 7 contrôles de défaite, tests de dégâts | **C** |
| F12 | Ennemis petits/moyens/grands | 247 contrôles ennemis, captures de tailles | **P** (timings/animations non comparés à une vidéo) |
| F13 | Espion alien | 11 contrôles dédiés | **C** (règles) |
| F14 | Vagues, apparitions, plafond | 16 contrôles vagues, configurations des 128 niveaux | **C** (configuration) |
| F15 | Base-boss, phases, tourelles, faisceaux, rayons | 36 contrôles boss, 12 attaques, captures | **P** (intérieurs et trajectoires approximés) |
| F16 | Projectiles ennemis | 11 contrôles, même `ProjectileSystem` que le joueur | **C** (logique) |
| F17 | Ressources, grappin, conteneurs | 8 contrôles ressources/grappin, audit des ressources par niveau | **P** (type exact des conteneurs incertain) |
| F18 | Économie : cristaux, achat, revente | 16 contrôles économie, 3 récompenses | **P** (IAP exclu) |
| F19 | Récompenses de fin de niveau | 3 contrôles récompenses, 8 victoire, captures | **P** (choix visuel non cliqué manuellement) |
| F20 | Sauvegarde, rechargement, `.bak` | 23 contrôles sauvegarde, exe Windows, corruption réelle | **C** Windows / **NV** Android |
| F21 | Transitions entre scènes | routeur, fondu, captures des routes | **P** (écrans manquants) |
| F22 | Victoire par destruction du cœur | 8 contrôles, audit par projectile réel sur 128 niveaux | **C** (condition) / **P** (parcours manuel) |
| F23 | Défaite par destruction du vaisseau | 7 contrôles défaite et dernière cabine | **C** |
| F24 | Boutique et catégories | capture réelle, tests de prix/vente, lecture des cartes | **P** (premium non achetable) |
| F25 | Réglages audio et retour | route, capture, 84 contrôles audio | **P** (boutons non cliqués manuellement) |
| F26 | Audio : 62 MP3, musiques, effets, volumes | 84 contrôles, catalogue et associations AS3 | **P** (pas d'écoute intégrale) |
| F27 | Graphismes, animations, effets | 11 comparaisons statiques, 766 PNG, captures | **P** (runtime non comparé image par image) |
| F28 | HUD de partie | captures jeu, contrôles de ressources graphiques | **P** (HUD non comparé à une vidéo) |
| F29 | Trophées et écran de trophées | compteurs dans le profil ; aucun écran raccordé | **NC** |
| F30 | Achats intégrés, paquets de cristaux | volontairement absents | **NC** |
| F31 | Niveaux de modules 11–20 | catalogue plafonné à 10 | **NC** |
| F32 | Langues EN/RU | 140 textes EN et 140 RU dans les données ; aucun sélecteur | **P** |
| F33 | `mainMenu`, `winroom`, `trophyRoom`, `details`, `recordsRoom`, `craft` | aucun écran fonctionnel | **NC** |
| F34 | Session de jeu complète, du lancement à la fin | non jouée manuellement | **NV** |
| F35 | Version Windows installable et stable | exe autonome, 9 lancements de validation, 0 crash | **P** (pas de test longue durée/FPS) |
| F36 | Version Android installable et tactile | APK/AAB construits ; aucun appareil/émulateur | **NV** |
| F37 | Contrôles clavier/souris/tactile | entrées unifiées, tests souris/tactile headless | **P** Windows / **NV** Android physique |
| F38 | Performance, mémoire, consommation | aucune instrumentation FPS/mémoire ; quelques avertissements de sortie | **NV** |

## 3. Écrans et navigation

| Écran original | État dans la reconstruction | Preuve |
| --- | --- | --- |
| `hangar` | fonctionnel | route, captures, 26 contrôles |
| `mapScene` | fonctionnel | route, modèle de carte, captures |
| `shop` | fonctionnel pour les modules standards | route, capture, tests économie |
| `settings` | fonctionnel | route, capture, contrôles audio |
| `level1` / jeu | fonctionnel | route, captures, 216 contrôles |
| `viewer` | outil de rendu, pas un écran de jeu | route de développement |
| `mainMenu` | absent | — |
| `winroom` | absent | — |
| `trophyRoom` | absent (symbole statique seulement) | — |
| `details` | absent | — |
| `recordsRoom` | absent | — |
| `craft` | absent | — |

Le retour depuis une partie, la carte, la boutique et les réglages passe par
le même routeur. Le niveau 127 terminé revient à la carte ; il ne déclenche
pas le `winroom` original, qui n'existe pas dans l'application.

## 4. Enchaînement de session

L'enchaînement logique suivant est couvert par les tests et les routes :

`démarrage → hangar → carte → niveau → combat → victoire/défaite → retour
hangar/carte`.

Il n'a pas été parcouru en une seule session humaine avec tous les choix de
récompense, achats, sauvegarde et fermeture. Une telle session est listée
comme **non vérifiée** (F34), et non comme un succès déduit des tests unitaires.

## 5. Principales limites fonctionnelles

- Les écrans absents ne sont pas compensés par des captures statiques.
- Les modules premium et l'IAP ne sont pas reproductibles localement.
- Les récompenses de modules au-delà du niveau 10 ne sont pas proposées.
- Les trophées sont stockés mais pas présentés.
- La difficulté, les timings et les trajectoires ne sont pas comparés à une
  vidéo originale, faute de séquence de référence.
- Android n'a pas été exécuté sur un appareil.
