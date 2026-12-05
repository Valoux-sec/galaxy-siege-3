# Étape 3 — Vaisseau, grille de modules et hangar

> Journal historique. Les commandes ci-dessous utilisent `$GODOT` ; définissez-le
> avec `GODOT="${GODOT:-godot}"` ou le chemin complet du binaire console.

Statut : **terminée, testée et rendue**. Le hangar Godot reprend la grille
9 × 5, les 17 types de modules, le stock initial et les règles de validation du
code AS3 décompilé. Les interactions souris et les événements tactiles sont
branchés sur le même noyau ; la sauvegarde JSON et l'import/export du format
AS3 `SHIP` sont opérationnels.

Cette étape s'arrête volontairement avant la boucle de combat, les ennemis, les
vagues, les boss, la progression globale et l'économie complète.

## 1. Résultat

| Livrable | État | Preuve |
| --- | --- | --- |
| Grille 9 × 5 | fonctionnelle | `ShipGrid`, 160 contrôles noyau |
| Placement / déplacement / retrait | fonctionnels | `ShipState`, tests noyau et UI |
| 17 types de modules | chargés | `Data/ship_modules.json`, catalogue |
| Hangar Godot | rendu | `docs/renders/hangar/hangar-default.png` |
| Interactions souris | fonctionnelles | `hangar_interaction_tests.gd`, 129 contrôles |
| Architecture tactile | préparée | `InputEventScreenTouch` / `InputEventScreenDrag` |
| Sauvegarde / rechargement | fonctionnels | `ShipState.save_to_file` / `load_from_file` |
| Tests automatisés | OK | `--verify-ship`, `--verify-hangar-ui` |
| Captures comparatives | OK | planche et rapport ci-dessous |
| Documentation | ce fichier | — |

![Hangar par défaut](renders/hangar/hangar-default.png)

Captures produites :

- `docs/renders/hangar/hangar-default.png` — configuration de départ ;
- `docs/renders/hangar/hangar-demo.png` — dix modules, armes et bouclier ;
- `docs/renders/hangar/hangar-catalogue.png` — les 17 types, port 45 ;
- `docs/renders/hangar/hangar-interactive.png` — capture de la route `hangar`
  dans une fenêtre 1280 × 720 (scène 820 × 480 centrée) ;
- `docs/renders/hangar/comparison.png` — planche référence + trois rendus ;
- `docs/renders/hangar/reference-zones.png` — zones runtime absentes de la
  référence statique ;
- `docs/renders/hangar/comparison-report.json` — mesures pixel par pixel ;
- `docs/renders/hangar/hangar-render-report.json` — résumé des trois états ;
- `docs/renders/hangar/verify-report.json` — tests du noyau ;
- `docs/renders/hangar/hangar-ui-report.json` — tests d'intégration UI.

## 2. Sources AS3 analysées

| Fichier | Éléments utilisés |
| --- | --- |
| `apk-work/decompiled/scripts/scripts/gameObjects/scenes/Hangar.as` | `p`, `portSize`, `cellIsUnlocked`, `renewPort`, `shipIsWrong`, `initModules`, `onShowHangar`, `descModule`, `saveHangar` |
| `apk-work/decompiled/scripts/scripts/gameObjects/Ship.as` | `rebuildLinks`, `reclacStats`, `TOTAL_FUEL`, `TOTAL_CAPACITY`, `TOTAL_CABINS`, liens/ailes/moteurs |
| `apk-work/decompiled/scripts/scripts/gameObjects/Acceptor.as` | `accept`, `detach`, `realignAll`, `isSingle`, `rect` 50 × 50, `playerStore` |
| `apk-work/decompiled/scripts/scripts/gameObjects/Module.as` | les 17 types, `getNew`, `save`/`load`, `getTitle`, `getDescText`, visuels |
| `apk-work/decompiled/scripts/scripts/Node.as` | grille `init(9,5)`, voisinage, codes de liens |
| `apk-work/decompiled/scripts/scripts/gameObjects/Gun.as` | seeds visuelles par type d'arme |
| `apk-work/decompiled/scripts/scripts/gameObjects/DescriptionFrame.as` | panneau de description et lignes de statistiques |
| `apk-work/extract/data/binaryData/5_scenes_xml$f6e4eeb8d3542f419db7ddb86f0dfa1a1515526845.bin` | positions de scène : `portLayer` (478, 160), `shipContainer` (278, 110), `defaultAcceptor` (100, 190), `descFrame` (179, 433) |
| `Data/modules.json`, `docs/module_stats.json`, `Data/ship_modules.json` | types, niveaux, prix, provenance des statistiques |

La source de vérité pour les niveaux est explicitement séparée :

- **niveau 1** : valeur certaine, issue des tables d'origine ;
- **niveaux 2 à 10** : valeurs calculées avec la **variante B** du RNG AS3
  (débordement uint), marquées `calculated: true` dans
  `Data/ship_modules.json` et dans le rapport du catalogue.

Aucune statistique arbitraire n'a été ajoutée pour « compléter » un niveau.

## 3. Mécanique de la grille

### 3.1 Géométrie

- 9 colonnes × 5 lignes, 45 cases.
- Une case fait 50 × 50 pixels.
- Origine des centres : `(278, 110)`, soit `x = 278 + 50 × colonne`,
  `y = 110 + 50 × ligne`.
- Rectangle de la grille : `(253, 85, 450, 250)`.
- `portLayer` original : `(478, 160)` ; les cellules y sont positionnées de
  `-200` à `+200` en x et de `+150` à `-50` en y, ce qui redonne exactement
  l'origine `(278, 110)`.

### 3.2 Ordre des cases et déblocage

`PORT_ORDER` reprend le tableau statique `Hangar.p` :

```text
44 42 40 38 37 39 41 43 45
35 28 26 24 22 23 25 27 36
33 20 14  8  3  9 15 21 34
31 18 12  6  2  7 13 19 32
29 16 10  4  1  5 11 17 30
```

`cellIsUnlocked(colonne, ligne)` est reproduit par
`PORT_ORDER[ligne][colonne] <= port_size`. La valeur par défaut est
`portSize = 13`, qui ouvre les 13 cases du bas :

```text
ligne 2 : 3 cases
ligne 3 : 5 cases
ligne 4 : 5 cases
```

`portSize` peut monter jusqu'à 45. Les cases verrouillées restent visibles et
ne peuvent recevoir aucun module. Le catalogue de démonstration utilise 45
uniquement pour montrer les 17 types ; ce n'est pas une configuration de jeu.

### 3.3 Modules sur une ou plusieurs cases

Le code AS3 confirme que **tous les modules du jeu occupent une seule case** :

- chaque `Acceptor` du port a un `rect` de 50 × 50 et `isSingle = true` ;
- `Module.getNew(type, level, x, y)` place l'instance sur un seul accepteur ;
- `Module.size = 2` (le sprite peut déborder du cadre 64 × 64) n'est **pas**
  une empreinte de grille ;
- aucun `Acceptor` rectangulaire ni aucune rotation supplémentaire n'est
  proposé par le hangar d'origine.

Le noyau Godot est néanmoins générique : `ShipGrid` accepte une empreinte
rectangulaire, des rotations par multiples de 90° et une liste
`allowed_rotations`. La fixture `TEST_BULKHEAD_2X1` vérifie ce chemin avec une
empreinte 2 × 1 et une rotation 90° ; elle n'est jamais exposée au joueur.

### 3.4 Règles de validation

Les règles sont centralisées dans `ShipState`, jamais dans le rendu :

1. la case cible doit exister dans la grille ;
2. toutes les cases de l'empreinte doivent être dans les limites ;
3. la rotation doit appartenir à `allowed_rotations` ;
4. aucune case ne doit être occupée par un autre module ;
5. toutes les cases doivent être débloquées pour le `portSize` courant ;
6. le vaisseau doit conserver **au moins une cabine**, **du carburant > 0** et
   **une capacité > 0**.

La sixième règle reprend `Hangar.shipIsWrong()`. La **connexité n'est pas une
règle de validation** dans l'original : `shipIsWrong()` ne teste que cabine,
carburant et capacité. `ShipState.is_ship_connected()` existe uniquement comme
diagnostic visuel et n'est pas appelé pour accepter ou refuser un placement.

## 4. Catalogue des 17 types

`Data/ship_modules.json` contient le catalogue généré depuis les données
d'origine. Les prix et statistiques du niveau 1 sont certains ; les niveaux
suivants restent marqués calculés.

| Type | Clé | Niveau 1 (données certaines) | Remarque |
| ---: | --- | --- | --- |
| 0 | `CABIN` | prix 45, PV 25 | cabine de départ |
| 1 | `CABIN_1` | prix 5, PV 7 | premium, cadence +1 |
| 2 | `CABIN_2` | prix 5, PV 8 | premium, bouclier +1 |
| 3 | `CABIN_3` | prix 5, PV 6 | premium, vitesse × 1,3 |
| 5 | `FUEL` | prix 3, carburant 5, PV 4 | réservoir |
| 10 | `RIFFLE` | prix 3, PV 12, dégâts 1, portée 135, cadence 90, 2 balles | arme de base |
| 15 | `LASER` | prix 5, PV 5, dégâts 1, portée 210, cadence 90 | arme |
| 20 | `SHIELD` | prix 5, PV 25, portée 40 | bouclier |
| 25 | `GRABBER` | prix 8, PV 5, capacité 6, portée 90 | collecteur |
| 30 | `ROCKET` | prix 7, PV 5, dégâts 6, portée 150, cadence 250 | lance-roquettes |
| 35 | `ALIENGUN` | prix 14, PV 10, dégâts 2, portée 180, cadence 90, 2 balles | arme alien |
| 36 | `PLASMA` | prix 14, PV 20, dégâts 10, portée 220, cadence 70, 2 balles | premium |
| 40 | `SHIELD2` | prix 90, PV 600, portée 80 | bouclier lourd |
| 50 | `CRAFTED` | aucune valeur fixe | les statistiques viennent du module fabriqué |
| 55 | `NUKE` | prix 100/300/600, PV 20 | bouton spécial |
| 56 | `HEAL` | prix `50 × (int(niveau²)/2 + 1)`, PV 15 | bouton spécial |
| 57 | `CALL` | prix 100/300/600, PV 10 × niveau | bouton spécial |

Le type 50 conserve les champs `damage`, `range`, `bulletsCount`, `HP` et
`price` du module fabriqué. Le portage du calcul `HEAL` force la division
flottante comme AS3 (`Number`) : pour le niveau 1, le prix vaut 75 et non 50.

### 4.1 État initial

`ShipState.create_default()` reproduit `Hangar.initModules()` :

- stock : `RIFFLE` niveau 1 et `GRABBER` niveau 1 ;
- vaisseau : `CABIN` en `(4,2)`, `GRABBER` en `(4,3)`, `FUEL` en `(4,4)` ;
- port : 13 cases ouvertes.

Les modules premium et les modules spéciaux ne sont pas débloqués par cette
étape. La démonstration `--hangar-demo` et le catalogue sont des états de
visualisation, jamais une sauvegarde de progression.

## 5. Architecture

```text
Data/ship_modules.json          données de types/niveaux
scripts/ship/ship_module.gd     instance sérialisable
scripts/ship/module_catalog.gd  catalogue et fabrique de modules
scripts/ship/ship_grid.gd       géométrie, collisions, empreintes, rotations
scripts/ship/ship_state.gd      état, validation, sauvegarde, format AS3
scripts/ship/ship_tests.gd      tests noyau (160 contrôles)
scripts/hangar/hangar_assets.gd textures FFDec + générateurs étape 2
scripts/hangar/hangar_overlay.gd rendu de la grille et interactions
scripts/hangar/hangar_screen.gd écran, décor, chargement/sauvegarde
scripts/hangar/hangar_renderer.gd rendus hors écran reproductibles
scripts/hangar/hangar_interaction_tests.gd tests souris/tactile
scenes/hangar.tscn              scène routée
```

Séparation effective :

- **données** : `Data/ship_modules.json` et `ModuleCatalog` ;
- **état** : `ShipState` et `ShipModule` ;
- **validation** : `ShipGrid` + `ShipState.validate_ship` ;
- **interactions** : `HangarOverlay` ;
- **rendu** : `HangarOverlay._draw`, `HangarAssets`, `SceneView` ;
- **texte/UI** : `HangarOverlay._draw_description` et compteurs.

### 5.1 Sérialisation

Format natif (`user://galaxy_siege_ship.json` par défaut) :

```json
{
  "schema": "gs3.ship/1",
  "portSize": 13,
  "crystals": 0,
  "nextId": 6,
  "modules": [
    {
      "id": "m1",
      "type": 10,
      "level": 1,
      "location": "store",
      "cell": [-1, -1],
      "rotation": 0,
      "footprint": [1, 1],
      "stats": {},
      "price": 3,
      "nameKey": "RIFFLE",
      "premium": false,
      "crafted": {}
    }
  ]
}
```

`location` vaut `store` ou `ship`. Une sauvegarde est refusée si elle reconstruit
un module inconnu, une collision, une case verrouillée ou un vaisseau sans
cabine/carburant/capacité.

Le format AS3 `SHIP` est également disponible :

```text
type,level[,damage,range,bulletsCount,HP,price],cellX,cellY#...
```

Les champs supplémentaires ne sont émis que pour le type 50 (`CRAFTED`). Les
modules du stock ne font pas partie de cette chaîne, comme dans `Ship.save` ;
ils seront traités par la sauvegarde du hangar dans une étape ultérieure.

## 6. Hangar visuel

Le décor est celui de l'étape 1 (`SceneView`) : fond, planètes, cadre gauche,
boutons, indicateurs et zone de description. La couche interactive est dessinée
par-dessus, aux coordonnées extraites du XML de scène :

- grille : rectangle `(253, 85, 450, 250)` ;
- cases : textures FFDec 69/70, avec croix sur les cases verrouillées ;
- modules : textures FFDec pour cabines/liens/boutons, générateurs de l'étape
  2 pour carburant, boucliers et armes ;
- réacteurs : plaque 79 et flamme 119 sur les modules du bas, flamme animée à
  60 im/s (`engine.f.tl`) et collée à la buse ;
- stock : 3 colonnes de 50 px, origine x = 32 px dans le panneau visible,
  couche découpée à `STORE_HUD_RECT` pour qu'aucun module ne déborde ;
- description : titre, prix, PV, dégâts, portée, capacité, carburant, recharge ;
- cercle de portée : affiché pour un module sélectionné qui a une portée ;
- sélection : cadre 75, glisser-déposer, aperçu valide/invalide, flash rouge.

Les textes utilisent la police `Days` extraite du jeu
(`apk-work/extract/data/fonts/172_Days.ttf`). Les icônes de ressources,
boutons, cadre et panneau de description viennent du décor statique original.

### 6.1 Écarts visuels assumés

La référence `docs/renders/reference/hangar.png` est une capture du **viewer
statique de l'étape 1** : elle ne contient volontairement ni vaisseau, ni
grille, ni modules, ni stock. La comparaison pleine image mesure donc l'apport
runtime et ne peut pas être interprétée comme une régression du décor. Le
contrôle automatique porte sur les zones hors overlay :

| Configuration | Plein image, écart moyen | Hors overlay, écart moyen | Hors overlay > 16 |
| --- | ---: | ---: | ---: |
| `hangar-default` | 8,511 | 0,141 | 0,091 % |
| `hangar-demo` | 10,270 | 0,165 | 0,238 % |
| `hangar-catalogue` | 20,344 | 0,144 | 0,104 % |

Le décor hors overlay reste donc quasi identique à la référence (écart moyen
inférieur à 0,2 niveau 0–255). Les différences plein image sont attendues :
elles correspondent aux éléments runtime que la référence statique ne dessine
pas.

Écarts fonctionnels/visuels restants :

- les animations d'apparition (`ShipWave`, popup `DescriptionFrame`, pulsation
  de sélection) ne sont pas reproduites ; le panneau et le cadre sont statiques ;
- le son de sélection/placement n'est pas joué ;
- le survol et le glisser sont fonctionnels, mais les animations de module
  (`Module.updateView` frame par frame) ne sont pas jouées ; seule la flamme
  des réacteurs (`engine.f.tl`) tourne, à 60 im/s comme `MEngine.fps`, et se
  fige en mode rendu pour garder les captures reproductibles ;
- la corbeille originale qui revend un module à moitié prix est remplacée par
  un retour au stock, l'économie étant hors périmètre ;
- les boutons de navigation du décor (shop, labo, carte, launch) sont visibles
  mais ne sont pas câblés à une scène ultérieure ;
- la référence ne permet pas de valider l'aspect exact du vaisseau en jeu ;
  seule la géométrie runtime et les textures sont vérifiables ici.

## 7. Tests et validation

Commandes exécutées :

```bash
GODOT="${GODOT:-godot}"

# Noyau : placements, collisions, limites, rotations, sauvegarde, 17 types
$GODOT --headless --path . -- --verify-ship

# Intégration des gestionnaires souris/tactiles
$GODOT --headless --path . -- --verify-hangar-ui

# Rendus du hangar (sans --headless : frame_post_draw requis)
$GODOT --path . -- --render-hangar=docs/renders/hangar

# Comparaison et planche
python tools/compare_hangar.py

# Non-régression étapes 1 et 2
$GODOT --headless --path . -- --verify-data
$GODOT --headless --path . -- --verify-generators
$GODOT --path . -- --render-all=docs/renders/godot
python tools/compare_renders.py
python tools/validate_generators.py
```

Résultats :

- noyau : **160 contrôles, 0 échec**, 10 catégories ;
- UI : **129 contrôles, 0 échec** (stock → grille, case verrouillée, collision,
  retour au stock, sélection, module obligatoire, déplacement, flammes des
  réacteurs animées puis figées en mode rendu) ;
- rendus : 5 configurations 820 × 480, 3/10/17 modules, toutes valides ; la
  capture `hangar-flame-pulse` reprend l'état de `hangar-default` avec la
  flamme figée à la frame 29 (385 pixels différents, boîte 29 × 25 autour du
  réacteur) ;
- étape 1 : 12 JSON OK, 11 scènes rendues, `compare_renders.py` OK ;
- étape 2 : 72 textures générées, `validate_generators.py` OK, seeds sensibles ;
- comparaison hangar : 3 configurations OK hors overlay.

Les tests noyau couvrent explicitement :

1. placement simple ;
2. placement 2 × 1 avec rotation (fixture) ;
3. déplacement d'un module ;
4. retrait vers le stock ;
5. collisions ;
6. placements hors grille ;
7. orientations autorisées/interdites ;
8. sauvegarde et rechargement ;
9. les 17 types ;
10. cas limites 9 × 5 et port 45.

La reproductibilité est vérifiée par les tests et par `--render-hangar` : deux
rendus successifs produisent des PNG identiques octet pour octet (aucun
aléatoire dans le rendu du hangar). En mode rendu, le temps du hangar est figé
(`time_frozen`) et la flamme peut être calée sur une frame précise
(`freeze_flame`) ; le renderer échoue si une capture n'est pas figée sur la
frame attendue, et `hangar-render-report.json` consigne la différence pixel
entre la pose de repos et la pulsation.

## 8. Incertitudes restantes

| Sujet | Incertitude | Méthode de vérification proposée |
| --- | --- | --- |
| Statistiques niveaux 2–10 | variante B du RNG AS3 non confirmée sur appareil | comparer les valeurs affichées dans l'APK original pour quelques modules et niveaux |
| Empreinte des modules | le code AS3 confirme 1 × 1, mais une future variante de contenu pourrait différer | vérifier chaque `Acceptor.rect` d'un build original |
| Rotations | aucune rotation proposée dans le hangar original | observer l'interface originale ; le noyau accepte déjà d'autres valeurs |
| Connexité | non requise par `shipIsWrong()` | ne pas l'ajouter sans preuve ; le diagnostic reste séparé |
| Description | contenu exact des lignes `getDescText()` à tous les niveaux | extraire les textes localisés et comparer au panneau original |
| Économie/corbeille | hors périmètre | étape ultérieure, avec les règles de `Acceptor.accept("trash")` |
| Animations/sons | flamme des réacteurs animée ; apparitions et sons non reproduits | relever les timings restants dans le SWF et les ajouter sans modifier le noyau |

## 9. Limites de l'étape

- Aucun combat, ennemi, vague, boss, niveau ou économie.
- Aucune boucle de progression ou de déblocage ; le stock initial est celui de
  `initModules()`.
- Aucun test sur appareil Android réel ; les événements tactiles sont branchés
  mais la mise à l'échelle finale de l'interface mobile appartient à une étape
  ultérieure.
- La référence visuelle ne contient pas le runtime : les captures comparent
  donc le décor et documentent les zones ajoutées.
- À l'étape 3, le bouton `LAUNCH` et les boutons de navigation étaient
  présents visuellement mais ne changeaient pas de scène. L'étape 4 câble
  désormais `LAUNCH` vers la route `game` ; les autres boutons restent hors
  périmètre.

## 10. Arrêt

L'étape 3 est terminée. La suite (étape 4 : boucle de combat, ennemis, vagues
et boss) ne doit pas être commencée sans validation explicite.
