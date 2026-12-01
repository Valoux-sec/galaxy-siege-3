# Rapport de tests Windows

Version 0.9.0-step9, Godot 4.7.2.stable, Windows x86_64.

## 1. Conditions

- Exécutable : `build/windows/GalaxySiege3.exe`, PCK intégré, release.
- Copie de test : `%LOCALAPPDATA%\Temp\gs3_standalone_090\` ne contenant que
  l'exe, sans projet, sans PCK externe ni fichier de validation.
- Profil isolé dans `%LOCALAPPDATA%\Temp\gs3_validation_profile` via
  `APPDATA`, pour ne pas modifier la sauvegarde réelle de l'utilisateur.
- Captures produites par les modes CLI des écrans, pas par un pilotage
  synthétique de la souris ou du clavier. Copies versionnées :
  [`captures/`](captures/).

## 2. Résultats

| Test | Commande / condition | Résultat |
| --- | --- | --- |
| Lancement autonome | exe seul, `-- --hangar --capture-ui=...` | code 0, capture non vide |
| Hangar | route `hangar` | image 1280 × 720, modules et HUD dessinés |
| Partie | `--game-level=0` | code 0, capture 1280 × 720, vaisseau et décor |
| Carte | `--map` | code 0, planètes et panneaux dessinés |
| Boutique | `--shop` | code 0, catégories et cartes dessinées |
| Réglages | `--settings` | code 0, quatre commandes et retour dessinés |
| Plein écran | `--fullscreen -- --hangar` | code 0, capture **1920 × 1080** |
| Résolution 800 × 600 | `--resolution 800x600` | code 0, capture **800 × 600** |
| Résolution 1920 × 1080 | `--resolution 1920x1080` | code 0, capture **1920 × 1061** |
| Profil valide | redémarrage avec sauvegarde existante | code 0, profil relu |
| Profil neuf | dossier de données vide | code 0, profil par défaut chargé |
| JSON principal corrompu | `.bak` valide présent | code 0, `.bak` relu, principal réécrit |
| Fermeture après capture | tous les lancements | code 0, aucun crash |

Dix lancements de validation ont été effectués sur l'exe final. Aucun échec de
lancement, aucune erreur de script dans les captures. La capture 1920 × 1061
correspond à la zone cliente effectivement disponible dans la fenêtre, pas à
une erreur de jeu ; le plein écran produit bien 1920 × 1080.

## 3. Sauvegardes

Le profil de validation a été sauvegardé, relu après redémarrage, puis testé
avec un JSON principal volontairement tronqué et un `.bak` valide :

- le jeu démarre, restaure les données du `.bak` et affiche le hangar ;
- le fichier principal est **réécrit** après la récupération ;
- le `.bak` valide reste conservé ;
- le profil a ensuite été restauré à partir de la copie de validation.

Ce test a été exécuté avec le correctif de récupération persistante de
`ShipState` (voir [`ANOMALIES.md`](ANOMALIES.md), ANO-02). Le fichier principal
réécrit est du JSON valide de schéma `gs3.ship/1`. Le profil original de
l'utilisateur n'a pas été utilisé pour la corruption.

## 4. Contrôles et périphériques

Les entrées clavier/souris sont communes aux routes et aux tests de jeu ; les
contrôles souris/tactile headless passent (4 contrôles). Le clavier, la souris
et le tactile n'ont **pas** été pilotés manuellement dans cette campagne, et
aucun gamepad n'a été testé. Le jeu Windows n'expose pas de navigation
manette dédiée dans cette version.

## 5. Performances et stabilité

Aucune mesure FPS, mémoire, charge CPU/GPU ou consommation n'a été
instrumentée. Les tests ont seulement montré :

- démarrage et captures sans crash ;
- dix lancements consécutifs avec code 0 ;
- aucune erreur de script dans les captures finales ;
- parfois **2 instances ObjectDB** signalées à la sortie d'un lancement
  hangar, jeu ou plein écran (avertissement de fin de processus, pas de crash).

Le mode `--verify-game` signale encore des avertissements ObjectDB provenant
des contrôleurs créés par la suite de test elle-même (161 instances) ; le
nettoyage de production et l'audit des 128 niveaux ne les reproduisent plus.
Ces avertissements de test sont documentés comme limitation technique, pas
comme une validation de fuite nulle.

## 6. Limitations propres à Windows

- exécutable **non signé** : SmartScreen peut afficher un avertissement ;
- pas de test longue durée, de changement de résolution interactif F11/Alt+Entrée
  ni de débranchement de périphérique ;
- pas de mesure de performance ;
- pas de test avec plusieurs profils utilisateurs Windows ;
- les captures ne remplacent pas un parcours manuel complet.
