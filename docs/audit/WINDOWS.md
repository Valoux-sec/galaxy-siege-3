# Rapport de tests Windows

Version **0.10.0-step10**, Godot 4.7.2.stable, Windows x86_64.

## 1. Conditions

- Exécutable : `build/windows/GalaxySiege3.exe`, PCK intégré, release,
  `FileVersion` et `ProductVersion` `0.10.0.0`.
- Profil de validation isolé :
  `%LOCALAPPDATA%\Temp\gs3_step10_profile`, via la variable `APPDATA`, pour
  ne pas utiliser la sauvegarde réelle de l'utilisateur.
- Captures produites par les modes CLI, pas par un pilotage synthétique de la
  souris ou du clavier. Les captures versionnées sont dans
  `docs/audit/captures/step10/` ; les copies de travail de
  `build/validation/` ne sont pas conservées. Les copies de référence des
  trois nouveaux écrans sont dans `docs/renders/step10/`.

## 2. Résultats

| Test | Commande / condition | Résultat |
| --- | --- | --- |
| Démarrage normal | exe sans route, `--capture-ui=...` | code 0, menu principal |
| Menu principal | `--main-menu` | code 0, logo et 4 boutons |
| Trophées | `--trophies` | code 0, 5 trophées, description |
| Écran final | `--winroom` | code 0, félicitations, bouton fermer |
| Hangar | `--hangar` | code 0, modules et HUD |
| Carte | `--map` | code 0, planètes et panneaux |
| Boutique | `--shop` | code 0, cartes et catégories |
| Réglages | `--settings` | code 0, commandes et retour |
| Partie | `--game` | code 0, vaisseau et décor |
| 1280 × 720 | résolution du stage | captures non vides |
| 800 × 600 | `--resolution 800x600` | capture 800 × 600, bandes attendues |
| 1920 × 1080 | `--resolution 1920x1080` | capture 1920 × 1080 |
| Profil neuf | `APPDATA` vide | capture correcte, sauvegarde créée |
| JSON principal corrompu | `.bak` valide présent | code 0, `.bak` relu, principal réécrit |
| Fermeture après capture | tous les lancements | code 0, aucun crash observé |

Le séparateur `--` est nécessaire devant les arguments utilisateur d'un
exécutable exporté. Sans lui, Godot ne transmet pas les options au jeu.

Au lancement normal, la fenêtre s'ouvre agrandie sur ordinateur ; les modes
CLI et les captures conservent leur résolution. Les captures des neuf écrans à
1280×720 et du menu aux trois résolutions ont été inspectées. Le stage 820×480
remplit désormais toute la largeur : sur 1280×720, 1920×1080 et la
fenêtre maximisée 1920×1111, il occupe aussi toute la hauteur avec un
étirement horizontal d'au plus 8 % ; sur 800×600 (4:3), la largeur est pleine
et les bandes restent en haut et en bas, proportions conservées. Aucun débordement
de bouton n'a été observé.

## 3. Sauvegardes

Sur le profil isolé :

1. une sauvegarde valide a été créée par le lancement du hangar ;
2. elle a été copiée vers `.bak` ;
3. le fichier principal a été remplacé par `{corrompu` ;
4. le jeu a démarré, a signalé la restauration depuis `.bak` et a réécrit un
   JSON principal valide de schéma `gs3.ship/1` ;
5. le `.bak` valide est resté présent.

La lecture transactionnelle de `ShipState` refuse par ailleurs un module
inconnu ou une cellule invalide sans modifier le profil en mémoire. Ces cas
sont couverts par `--verify-progress` (267 contrôles).

## 4. Contrôles et périphériques

Les entrées clavier/souris/tactile sont testées en logique headless. Cette
campagne n'a **pas** piloté manuellement la souris ou le clavier et n'a pas
testé de gamepad. Les boutons des nouveaux écrans sont définis par des
rectangles et testés par `--verify-screens` ; aucun clic humain n'a été
effectué.

## 5. Performances et stabilité

Aucune mesure FPS, mémoire, CPU/GPU ou consommation n'a été instrumentée.
Les constats sont limités à :

- lancements et captures sans crash ;
- code 0 pour tous les lancements de validation ;
- aucune erreur de script dans les captures finales ;
- parfois 2 instances ObjectDB à la sortie d'un lancement hangar/jeu ;
- 247 instances ObjectDB et 8 ressources dans `--verify-game`, plus 1 RID
  `DummyTexture` ; 97 instances et 5 ressources dans `--verify-audio` ;
  `--verify-screens` ne signale plus de fuite. Ces avertissements proviennent
  des fixtures de test.

L'audit `--audit-levels` se termine proprement et ne reproduit pas ces
avertissements.

## 6. Limitations propres à Windows

- exécutable non signé : SmartScreen peut avertir ;
- pas de test longue durée, de changement interactif de résolution ni de
  débranchement de périphérique ;
- pas de mesure de performance ;
- pas de test multi-profils Windows ;
- les captures ne remplacent pas un parcours manuel complet ;
- l'état déverrouillé d'un trophée n'a pas été capturé sur le profil réel,
  bien que `--verify-screens` couvre la sélection de `WINNER`.
