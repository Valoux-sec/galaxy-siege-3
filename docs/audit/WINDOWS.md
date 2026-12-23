# Rapport de tests Windows

Version **0.10.0-step10**, Godot 4.7.2.stable, Windows x86_64. État au
**20 décembre 2026** (build Windows release du 20 décembre 2026).

## 1. Conditions

- Exécutable courant : `GalaxySiege3.exe` à la racine du projet, build release
  du 20 décembre 2026 (correctifs du 16 au 20 décembre, rapport de combat,
  records, chargement vidéo, châssis régénérés et refonte de l'écran de fin de
  mission), PCK embarqué, `FileVersion` et `ProductVersion`
  `0.10.0.0`, taille 214 417 168 o, SHA-256
  `91415dd37a9be330b0e987e4f741fae3a85f27cfa7756f8f73f2a58e5ba94ecc`.
- Preset : `Windows Desktop Release` (`[preset.3]`), qui exclut les scripts de
  test et les renderers/outils de développement ; le preset `Windows Desktop`
  reste le build de développement.
- Profil isolé pour les essais manuels : `%LOCALAPPDATA%\Temp\...` via la
  variable `APPDATA`, pour ne pas utiliser la sauvegarde réelle.
- Les captures versionnées dans `docs/audit/captures/` et `docs/renders/`
  proviennent des passes CLI antérieures ; elles n'ont pas été recapturées en
  fenêtre sur le binaire du 20 décembre.

## 2. Passe release du 20 décembre 2026

| Test | Commande / condition | Résultat |
| --- | --- | --- |
| Export Windows release | `--export-release "Windows Desktop Release" ./GalaxySiege3.exe` | code 0, PCK embarqué |
| Version moteur | `GalaxySiege3.exe --headless --version` | code 0, `4.7.2.stable.official.ed1daf0bf` |
| Données | `GalaxySiege3.exe --headless -- --verify-data` | code 0, `DATA_REPORT ok=true`, 12 JSON, 0 référence non résolue |
| Démarrage | `GalaxySiege3.exe --headless --quit-after 30` | code 0, données chargées, aucune erreur de script |
| Contenu PCK | table des 3 244 entrées du PCK embarqué | 0 test `*_tests.gd`, 0 `level_audit`, renderer, scène de rendu/démo, batch ou banc de dev |
| Signature | `Get-AuthenticodeSignature` | `NotSigned` (aucun certificat fourni) |
| Versions fichier | `VersionInfo` | `FileVersion=0.10.0.0`, `ProductVersion=0.10.0.0` |

Lors du lancement headless de contrôle du 20 décembre 2026, la sortie ne
signale ni instance ObjectDB ni ressource restante ; aucune erreur de script
n'apparaît et le code de sortie est 0. Les passes antérieures signalaient
2 instances ObjectDB et 1 ressource en fin de lancement normal. Aucun
lancement graphique du nouvel exe n'a été fait lors de cette passe ; les
contrôles visuels restent ceux de l'éditeur et des captures.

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

L'écran de chargement vidéo a été ajouté après le build du 16 décembre 2026 et
vérifié en éditeur le 17 décembre 2026 (capture `--loading --capture-ui`,
passage automatique au menu à la fin de la vidéo (signal `finished` ou délai
de secours)) ; la suite courante `--verify-screens` compte 689 contrôles. La vidéo
`assets/video/loading.ogv` a été retirée des sources le 21 décembre 2026
(asset commercial) : les sources courantes affichent le titre en fondu pendant
2 s puis ouvrent le menu, avec saut facultatif. Le `GalaxySiege3.exe`
réexporté le 20 décembre 2026 l'embarque encore (artefact historique ; un
nouvel export ne la contient plus).

Au lancement normal, la fenêtre s'ouvre agrandie sur ordinateur ; les modes
CLI et les captures conservent leur résolution. Les captures des neuf écrans à
1280×720 et du menu aux trois résolutions ont été inspectées lors de la passe
antérieure. Le stage 820×480 remplit toute la largeur sur les formats proches
du 16:9 ; sur 800×600 (4:3), les bandes restent en haut et en bas. Aucun
débordement de bouton n'avait été observé. Ces captures ne remplacent pas une
nouvelle inspection du binaire du 20 décembre.

## 2 bis. Passe du 19 décembre 2026, complétée le 20 décembre 2026

Les sources incluent aussi les correctifs ciblés du 20 décembre 2026 : winroom
et atelier 20:9, validation de sauvegarde renforcée, `RÉSIST.` limité à la
coque, cible du tutoriel hangar étape 1 sur le stock, espions et aliens moyens
dessinés au-dessus de la coque, cibles tactiles ≥32 px logiques, ducking modal
appelé, captures ennemies `spy`/`shield-rays`/`boss-destruction` fidèles,
plafond `ENEMY_CAP = 130` documenté et simulation/overrides régénérés
(60 overrides, plancher ×0,30, D max 35,21 → 5,33).

Les sources incluent la polyphonie audio (pool 16 voix, 3 par identifiant),
le code d'export/import de sauvegarde et ses boutons dans les réglages
(329 clés UI dans l'AAB, 386 dans les sources courantes), les tests 21:9 et les exclusions d'export (`apk2-work/*`,
`space-arena-assets/*`), ainsi que la phase 3 (rôles renforcés et boss à trois
paliers avec télégraphes, vulnérabilité et récompense adaptée), l'historique
économique (schéma v6, 100 entrées, panneau records paginé, 386 clés UI) et
le rééquilibrage (supplément tardif, paliers cosmétiques 3 800 cristaux,
`roll_award` corrigé) et la refonte de l'écran de fin de mission.
`GalaxySiege3.exe` a été réexporté le 20 décembre 2026 avec ces correctifs
(voir ci-dessus). Les 15 suites passent au
20 décembre 2026 avec **5 039 contrôles**, 0 échec ; aucune session humaine,
aucune écoute audio et aucun test Android réel n'ont été faits.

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
par `--verify-progress` (371 contrôles), `--verify-crystal-return` (275),
`--verify-reward-recovery` (71) et la migration v5 → v6 couverte par
`--verify-ship` (310).

## 4. Contrôles et périphériques

Les entrées clavier/souris/tactile sont testées en logique headless. Cette
campagne n'a **pas** piloté manuellement la souris ou le clavier et n'a pas
testé de gamepad. Les boutons des écrans sont définis par des rectangles et
testés par `--verify-screens` (689 contrôles) et `--verify-ui-geometry` (69) ;
aucun clic humain n'a été effectué. La fiche de recette manuelle est dans
[`RECETTE.md`](RECETTE.md).

## 5. Performances et stabilité

Aucune mesure FPS, mémoire, CPU/GPU ou consommation n'a été instrumentée.
Les constats sont limités à :

- export release et lancements de validation sans crash, code 0 ;
- aucune erreur de script dans les lancements de validation ;
- **15 suites, 5 039 contrôles, 0 échec** dans les rapports du
  20 décembre 2026 (détail dans [`TECHNICAL.md`](../TECHNICAL.md) §4) ;
- mise à jour du 23 décembre 2026 après les écritures atomiques UX/langue/
  audio et la pause audio d'application : **15 suites, 5 064 contrôles**,
  0 échec (`--verify-game` 1189, `--verify-screens` 689, `--verify-audio` 130) ;
- audit des 128 niveaux : **128/128**, 2 048 contrôles, sortie propre ;
- comparaison visuelle stricte : **11/11**, `ok` et `rawOk`, 9 écarts connus
  bornés (coins vifs sur hangar, carte, trophées, atelier et menu principal, panneau
  boutique rétréci et bouton restaurer masqué, bouton langue FR encadré,
  boutons inertes masqués et retour encadré dans records, HUD `level1`, et
  planètes de fond `Space_p1/p2/p3` régénérées par IA le 20 décembre 2026 dans les
  décors de carte, trophées, boutique, réglages, atelier et jeu ; `winroom` et `details` restent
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

