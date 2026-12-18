# Rapport de tests Windows

Version **0.10.0-step10**, Godot 4.7.2.stable, Windows x86_64. État au
**16 décembre 2026**.

## 1. Conditions

- Exécutable courant : `GalaxySiege3.exe` à la racine du projet, build release
  du 16 décembre 2026 (correctifs latence, joystick tactile libre et menu de
  pause), PCK embarqué, `FileVersion` et `ProductVersion`
  `0.10.0.0`, taille 261 105 936 o, SHA-256
  `b565090d119b0895bdde0def2acb7ce484dcde2235ee4dd01adf2642ebfc03d9`.
- Preset : `Windows Desktop Release` (`[preset.3]`), qui exclut les scripts de
  test et les renderers/outils de développement ; le preset `Windows Desktop`
  reste le build de développement.
- Profil isolé pour les essais manuels : `%LOCALAPPDATA%\Temp\...` via la
  variable `APPDATA`, pour ne pas utiliser la sauvegarde réelle.
- Les captures versionnées dans `docs/audit/captures/` et `docs/renders/`
  proviennent des passes CLI antérieures ; elles n'ont pas été recapturées en
  fenêtre sur le binaire du 16 décembre.

## 2. Passe release du 16 décembre 2026

| Test | Commande / condition | Résultat |
| --- | --- | --- |
| Export Windows release | `--export-release "Windows Desktop Release" ./GalaxySiege3.exe` | code 0, PCK embarqué |
| Version moteur | `GalaxySiege3.exe --version` | code 0, `4.7.2.stable.official.ed1daf0bf` |
| Données | `GalaxySiege3.exe --headless -- --verify-data` | code 0, `DATA_REPORT ok=true`, 12 JSON, 0 référence non résolue |
| Démarrage | `GalaxySiege3.exe --headless --quit-after 30` | code 0, données chargées, aucune erreur de script |
| Contenu PCK | table des 7 292 entrées du PCK embarqué | 0 test `*_tests.gd`, 0 `level_audit`, renderer, scène de rendu/démo, batch ou banc de dev |
| Signature | `Get-AuthenticodeSignature` | `NotSigned` (aucun certificat fourni) |
| Versions fichier | `VersionInfo` | `FileVersion=0.10.0.0`, `ProductVersion=0.10.0.0` |

Après le lancement headless normal, la sortie signale **2 instances ObjectDB
et 1 ressource** restantes (limite connue d'un lancement normal sans suite de
test) ; aucune erreur de script n'apparaît et le code de sortie est 0.

## 2.1 Campagne de captures antérieure (Windows)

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

L'écran de chargement vidéo a été ajouté après le build du 16 décembre 2026 :
il est vérifié en éditeur le 17 décembre 2026 (capture `--loading --capture-ui`,
passage automatique au menu à la fin de la vidéo (signal `finished` ou délai
de secours), `--verify-screens` à 439 contrôles) et
n'est pas encore dans `GalaxySiege3.exe`.

Au lancement normal, la fenêtre s'ouvre agrandie sur ordinateur ; les modes
CLI et les captures conservent leur résolution. Les captures des neuf écrans à
1280×720 et du menu aux trois résolutions ont été inspectées lors de la passe
antérieure. Le stage 820×480 remplit toute la largeur sur les formats proches
du 16:9 ; sur 800×600 (4:3), les bandes restent en haut et en bas. Aucun
débordement de bouton n'avait été observé. Ces captures ne remplacent pas une
nouvelle inspection du binaire du 15 décembre.

## 3. Sauvegardes

Sur le profil isolé lors de la campagne antérieure :

1. une sauvegarde valide a été créée par le lancement du hangar ;
2. elle a été copiée vers `.bak` ;
3. le fichier principal a été remplacé par `{corrompu` ;
4. le jeu a démarré, a signalé la restauration depuis `.bak` et a réécrit un
   JSON principal valide de schéma `gs3.ship/1` ;
5. le `.bak` valide est resté présent.

La lecture transactionnelle de `ShipState` refuse un module inconnu ou une
cellule invalide sans modifier le profil en mémoire. Ces cas sont couverts
par `--verify-progress` (316 contrôles), `--verify-crystal-return` (271) et
`--verify-reward-recovery` (64).

## 4. Contrôles et périphériques

Les entrées clavier/souris/tactile sont testées en logique headless. Cette
campagne n'a **pas** piloté manuellement la souris ou le clavier et n'a pas
testé de gamepad. Les boutons des écrans sont définis par des rectangles et
testés par `--verify-screens` (439 contrôles) et `--verify-ui-geometry` (69) ;
aucun clic humain n'a été effectué. La fiche de recette manuelle est dans
[`RECETTE.md`](RECETTE.md).

## 5. Performances et stabilité

Aucune mesure FPS, mémoire, CPU/GPU ou consommation n'a été instrumentée.
Les constats sont limités à :

- export release et lancements de validation sans crash, code 0 ;
- aucune erreur de script dans les lancements de validation ;
- **15 suites, 4 129 contrôles, 0 échec** dans les rapports du
  18 décembre 2026 (détail dans [`TECHNICAL.md`](../TECHNICAL.md) §4) ;
- audit des 128 niveaux : **128/128**, 1 408 contrôles, sortie propre ;
- comparaison visuelle stricte : **11/11**, `ok` et `rawOk`, 9 écarts connus
  bornés (coins vifs sur hangar, carte, trophées, atelier et menu principal, panneau
  boutique rétréci et bouton restaurer masqué, bouton langue FR encadré,
  boutons inertes masqués et retour encadré dans records, HUD `level1`, et
  planètes de fond redessinées sur une base commune dans les décors de carte,
  trophées, boutique, réglages, atelier et jeu ; `winroom` et `details` restent
  sous les seuils),
  garde-fou automatique `tools/check_visual_guard.py` ;
- `--verify-game`, `--verify-audio` et `--verify-enemies` libèrent leurs
  contrôleurs et effets (voir TECHNICAL §4 pour les sorties exactes) ;
- un lancement headless normal laisse encore 2 instances ObjectDB et
  1 ressource à la sortie ;
- pas de mesure de fuite sur une session longue.

## 6. Limitations propres à Windows

- exécutable non signé : SmartScreen peut avertir ;
- pas de test longue durée, de changement interactif de résolution ni de
  débranchement de périphérique ;
- pas de mesure de performance ;
- pas de test multi-profils Windows ;
- la session humaine complète de [`RECETTE.md`](RECETTE.md) reste à jouer ;
- l'état déverrouillé d'un trophée n'a pas été capturé sur le profil réel,
  bien que `--verify-screens` couvre la sélection de `WINNER`.
