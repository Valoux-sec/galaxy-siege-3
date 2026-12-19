# Étape 6 — Progression, carte et économie

> Journal historique. Les commandes ci-dessous utilisent `$GODOT` ; définissez-le
> avec `GODOT="${GODOT:-godot}"` ou le chemin complet du binaire console.
> Les compteurs de tests cités sont ceux de l'étape, pas ceux des suites actuelles.

Cette étape reconstruit la carte des 128 niveaux, la progression persistante et
l'économie du jeu à partir des scripts et des données extraits de l'APK. Le
projet reste en Godot 4.7.2, en 820 × 480, et les étapes 1 à 5 restent
utilisables.

## 1. Sources analysées

Les comportements implémentés viennent des fichiers suivants :

| Sujet | Source APK | Règle reprise |
| --- | --- | --- |
| Carte | `gameObjects/scenes/MapScene.as`, `LevelSelector.as` | fenêtre 9 × 5, étoiles centrales et leurres, liens, pan, sélection, boutons OK/info/annuler |
| Noms | `Galaxy.as`, `Random.as` | graine `x*17 + y*1825 + 266226`, générateur de noms et frames d'étoile |
| Progression | `GameplayScene.as` | `completeLevel`, `recalcMaxCompletedLeve`, `maxCompleted >= niveau - 1`, `triesCounter` |
| Sauvegarde | `Hangar.as` | cristaux, R/G/B, port, ingénieurs, niveau courant/terminé, max terminé, score, essais |
| Récompenses | `LevelCongrats.as`, `AwardRecord.as` | deux choix de module, un seul retenu, cristaux crédités à la validation |
| Économie | `ShopItem.as`, `Acceptor.as`, `Resource.as` | prix catalogue, revente à 50 %, ressources R/G/B, conteneurs, port et ingénieurs |
| Textes | `Data/texts.json` | `DANGER`, `COMPLETED`, `G_PLACE`, `NOCRYSTALS`, `LEVEL_D`, noms de galaxies |

`Data/levels.json` fournit les 128 niveaux, `unlockRule`, les récompenses
calculées, les valeurs économiques, les déblocages initiaux et le schéma de
sauvegarde. Aucune monnaie, récompense ou transaction supplémentaire n'a été
ajoutée.

## 2. Carte

### Structure reconstruite

`scripts/progression/map_model.gd` reconstruit `MapScene.rebuildMap` :

- une fenêtre de 9 colonnes (`shiftX - 4` à `shiftX + 4`) et 5 lignes ;
- l'étoile centrale de chaque colonne est calculée par
  `hash(x) * 3 % 5 - 2` ;
- le niveau 0 force sa ligne centrale à 0, comme `MapScene.as` ;
- `setXY` utilise `410 + colonne*210 + g%140 - 70` et
  `240 + ligne*120 + offset + g%40 - 20` ;
- les leurres et décorations sont exclus des liens de progression ;
- les liens relient deux étoiles du même X à Y adjacents, ou deux étoiles
  centrales à X adjacents.

Chaque niveau possède un nom déterministe généré par les listes `GALAXY_S`,
`GALAXY_E`, `GALAXY_GL` et `GALAXY_SO`. Les libellés de carte affichent
`danger N` et la position `square X:Y`, avec les textes extraits.

### Navigation

- La carte s'ouvre au niveau courant du profil.
- Le vaisseau est placé sur le niveau courant ; le vaisseau statique de la
  scène extraite est masqué pour éviter un doublon fixe.
- Un clic sélectionne une étoile. La carte se déplace en la faisant glisser
  (souris ou tactile) : elle suit le doigt, poursuit sur son élan et reste
  là où le joueur la relâche, en traversant plusieurs colonnes si le geste est
  long. Les flèches gauche/droite et la molette déplacent d'une colonne ; le
  focus clavier est acquis dès l'ouverture de la carte. Échap/Annuler recentre
  la vue sur la planète courante avant de quitter la carte.
- À chaque ouverture ou réouverture du menu, la vue repart de la planète où
  le joueur est arrivé (niveau courant), et non de la dernière position
  consultée. Elle la cadre au centre quand les bords de la carte le permettent
  et la garde visible aux extrémités.
- La sélection et la description restent celles de la dernière planète
  cliquée pendant le défilement, comme `descFrame` dans `MapScene.as`.
- Le bouton vert (OK) n'est actif que pour une étoile disponible ; le bouton
  d'information n'apparaît pas pour une étoile terminée ; le bouton rouge
  annule le déplacement, puis quitte la carte si la fenêtre est déjà sur le
  niveau courant.
- Les boutons masqués ne répondent plus aux clics dans leur ancienne zone.
- La sélection par défaut est l'étoile centrale courante, sinon la première
  étoile centrale disponible. Les branches restent cliquables si elles sont
  disponibles, mais ne servent pas de sélection par défaut, comme
  `MapScene.availableLevel`.
- Une validation écrit le niveau courant, sauvegarde et ouvre le `hangar`,
  qui lance `game` avec ce niveau ; la fin de partie revient au hangar.

Captures : `docs/renders/progress/map-start.png`, `map-parallax.png`,
`map-level30.png`, `map-level100.png`, `map-final.png`.

## 3. Progression

`scripts/progression/progress_rules.gd` et `scripts/ship/ship_state.gd`
appliquent les règles suivantes :

- clé de niveau `x:y`, avec `xyToLevelNum(x, y) = x` ;
- disponibilité : niveau non terminé et
  `maxCompletedLevelNum >= level_x - 1` ;
- `maxCompleted` ne recule jamais ;
- `completeLevel` est idempotent : une deuxième validation n'ajoute pas de
  doublon ;
- la règle initiale du jeu est conservée : avec `maxCompleted = 0`, les
  niveaux 0 et 1 sont disponibles ;
- `currentLevel` est mis à jour au lancement, ce qui déplace le marqueur de la
  carte et le nom de planète du hangar ;
- le nombre d'essais est incrémenté au lancement (`GameplayScene.triesCounter++`)
  et remis à zéro après une victoire ;
- le score cumulatif est ajouté au profil à la sortie du niveau.

Le niveau 127 terminé laisse la carte sur « cleared » et ne débloque plus
d'étoile centrale. La `winroom` n'est pas encore routée ; ce point est listé
dans les limites.

## 4. Économie

### Cristaux et récompenses

- Une victoire appelle `completeLevel` avant l'affichage du panneau.
- `LevelCongrats` est reproduit par deux propositions de modules ; le joueur
  n'en choisit qu'une.
- Les cristaux de récompense valent
  `16 + g%8 + niveau + niveau/10` avec la graine du niveau, et ne sont
  crédités qu'à la validation du panneau (ou à la sortie d'une victoire, pour
  ne pas perdre la transaction). C'est un équilibrage volontaire : environ
  1,6× la formule d'origine, pour acheter les améliorations sans attendre
  plusieurs victoires.
- Le tirage des améliorations reproduit `AwardRecord` : liste triée par
  fortune croissante, tirage biaisé carré, second type différent du premier.
  L'arrondi hors tableau est borné au dernier élément au lieu de provoquer
  l'erreur AS3.
- Équilibrage volontaire du grappin : ses niveaux 4 à 10 sont désormais
  proposés (le catalogue contient leurs statistiques). À la première victoire
  d'un niveau sur deux, `auto_unlock_grabber` débloque le niveau suivant du
  grappin (il reste à acheter) sans consommer une des deux propositions
  aléatoires ; le panneau de victoire l'annonce et les deux tirages restent
  disponibles pour les autres types. L'APK plafonnait le grappin au niveau 3
  et ne le proposait qu'à partir du niveau 7.

### Boutique et revente

- Les modules sont regroupés `WEAPONS`, `SERVICES`, `PREMIUM`, aux prix du
  catalogue.
- Un clic sélectionne une carte et l'annonce dans le panneau de description
  (prix, PV, dégâts, portée, recharge) ; le bouton `ACHETER` de la carte achète,
  comme le `buyButton` de `ShopItem.as`. Le prix exact est débité et le module
  est ajouté au stock.
- Glisser une carte dans l'inventaire achète aussi ; un dépôt hors de
  l'inventaire est refusé avec un message.
- Les modules premium restent visibles mais ne sont pas achetables : le
  service IAP de l'APK n'est pas reproductible localement.
- La revente se fait vers le panneau rouge `VENDRE` du décor : glisser un
  module de l'inventaire jusque sur la zone. Elle vaut `floor(prix/2 + 0,6)` ;
  les modules premium ne sont pas revendables. Un module placé ne peut être
  vendu que si le vaisseau reste valide. L'inventaire liste tout ce que le
  joueur possède et marque d'un point bleu les modules équipés.
- Dès qu'un module d'inventaire est sélectionné, sa description et le panneau
  `VENDRE` annoncent le montant exact de la revente ; pendant le glissement,
  le panneau passe à « Relâchez ici » pour confirmer la cible. Pour un module
  premium ou vital, la description annonce la raison du refus et le panneau
  affiche « Vente impossible » au lieu d'inviter à un geste refusé. Dans le
  hangar, la cible `VENDRE` reste visible à vide et affiche `BLOQUÉ` pour un
  module qui ne peut pas être revendu.

### Ressources et conteneurs

- `res_R`, `res_G`, `res_B` incrémentent les cristaux correspondants.
- `res_cont` ajoute un conteneur de module de niveau `niveau/3 + 1`.
- `res_aust` ajoute le conteneur pilote `-20` (port +1) et `res_enginer` le
  conteneur ingénieur `-30` (ingénieur +1).
- Une caisse de boss est garantie sur chaque planète neuve, plus 28 % de chance
  d'une seconde après le niveau 1. Les ressources restant au sol sont figées
  dans `levelResources` à chaque retrait ou dépôt, niveau 0 compris : une
  sauvegarde/relecture restaure exactement cet instantané sans en régénérer.
  Une planète terminée ne reçoit plus de caisse garantie, mais conserve le
  tirage aléatoire d'origine. Aucun conteneur n'est crédité rétroactivement à
  un ancien profil.
- `res_C` n'a aucune branche dans `Resource.as` ; il est crédité en cristaux
  ordinaires par `GameScreen._apply_loot`, à la victoire ou au retour.
- À la victoire, les matériaux encore sur la planète (cristaux, R/G/B,
  conteneurs, pilotes, ingénieurs) sont ajoutés au butin, en plus de ceux
  chargés dans les grappins ; le carburant restant n'est pas conservé car il
  est propre au niveau. L'APK sauvegardait ces restes pour une reprise, mais
  ne les créditait pas.
- Le compteur `resources_stored` est décrémenté quand un grappin détruit
  relâche son chargement, puis les restes sont recomptés à la victoire. Le
  total est aussi conservé dans la récompense en attente pour rester exact
  après un redémarrage avant le choix. Une récompense en attente créée avant
  l'ajout de ce champ reste chargeable, mais son panneau affiche 0 : l'ancien
  total ne peut pas être reconstitué.
- Les conteneurs sont ouverts depuis le hangar par un bouton
  `CONTENEURS xN` ; un conteneur de module utilise le tirage d'amélioration,
  faute de type explicite dans les données de conteneur.
- À l'entrée du hangar, dès qu'un conteneur attend, un popup modal centré
  (`scripts/hangar/container_popup.gd`) recouvre l'écran et oblige à ouvrir
  chaque conteneur : caisse secouée, couvercle qui bascule, faisceau,
  étincelles et carte de récompense. Échap, le retour et la navigation
  restent bloqués tant que le popup est actif ; un refus (port complet,
  aucune amélioration) propose un bouton PLUS TARD. Le popup n'apparaît
  jamais en mode rendu.
- Le port est borné à 45 et le déblocage `BUILD45` est enregistré.
- Les drapeaux `SAVE20`, `BUILD45` et `UPGRADE20` sont conservés dans le
  profil ; ils ne disposent pas encore d'écran de trophées.

## 5. Sauvegarde

Le profil unifié est écrit dans `user://galaxy_siege_ship.json` avec
`"schema": "gs3.ship/1"` et `"saveVersion": 3` (les sauvegardes versions 1 et 2 sont migrées automatiquement au chargement par `ShipState.migrate_save`). Il contient :

- cristaux, cristaux R/G/B, ingénieurs, port, modules et stock ;
- niveau courant, niveau terminé, `maxCompleted`, table des niveaux terminés ;
- modules débloqués, conteneurs, achievements, essais, score et RNG de
  récompense.

Écriture :

1. sérialisation complète dans un fichier `.tmp` ;
2. flush et fermeture ;
3. ancien fichier déplacé en `.bak` ;
4. `.tmp` renommé en fichier principal ;
5. `.bak` conservé comme secours.

Au chargement, le fichier principal est lu en priorité ; s'il manque ou s'il
est invalide, `.bak` est essayé. Une sauvegarde illisible ne remplace pas
l'état déjà chargé. Le test `save-validation` vérifie le refus d'un JSON
invalide, et le test `save` vérifie la reprise depuis `.bak`.

Le format est compatible avec les sauvegardes de l'étape 5 : les champs de
progression absents prennent leurs valeurs par défaut. Il s'agit du format
interne du projet, pas d'une copie octet pour octet des `Settings` Android
(`SHIP`, `playerStore`, etc.).

## 6. Interface

- `scenes/map.tscn` superpose le décor `mapScene` extrait et `MapOverlay`.
- `scenes/shop.tscn` superpose le décor `shop` extrait et `ShopOverlay`.
- Le hangar reçoit les boutons carte/boutique, la vente du module sélectionné,
  le nom de planète avec son numéro et l'ouverture des conteneurs.
- Le HUD du hangar est redessiné en vectoriel (panneaux, compteurs, boutons,
  icônes et fiche de module) ; le portrait de pilote et les cadres statiques du
  SWF sont masqués. La cible `VENDRE` est déplacée au-dessus des commandes
  pour ne plus les recouvrir.
- Le panneau de victoire affiche les ressources, les cristaux, la récompense
  et les deux choix de module ; il a été agrandi pour éviter le chevauchement
  avec « Cœur alien détruit ».
- Les captures de jeu ont été régénérées ; `victory.png` montre le panneau
  complet.

Captures : `docs/renders/progress/shop.png`, `docs/renders/game/victory.png`.

## 7. Tests exécutés

```bash
"$GODOT" --headless --path . -- --verify-progress
"$GODOT" --headless --path . -- --verify-data
"$GODOT" --headless --path . -- --verify-ship
"$GODOT" --headless --path . -- --verify-hangar-ui
"$GODOT" --headless --path . -- --verify-game
"$GODOT" --headless --path . -- --verify-enemies
"$GODOT" --headless --path . -- --verify-generators
"$GODOT" --headless --path . -- --verify-map-nav
```

Résultats :

| Suite | Résultat |
| --- | --- |
| `verify-progress` | **267 contrôles, 0 échec**, 19 cas |
| `verify-data` | 12 fichiers JSON valides, 0 erreur |
| `verify-ship` | 191 contrôles, 0 échec |
| `verify-hangar-ui` | 120 contrôles, 0 échec |
| `verify-game` | 398 contrôles, 0 échec |
| `verify-enemies` | 884 contrôles, 0 échec |
| `verify-generators` | 72 contrôles, 0 échec |
| `verify-map-nav` | 106 contrôles, 0 échec |

Ces chiffres sont l'instantané des tests de l'étape 6 ; les suites actuelles totalisent 2 639 contrôles (voir `TECHNICAL.md`).

`verify-progress` couvre notamment :

- la disponibilité initiale, les 128 niveaux et le niveau final ;
- la carte 9 × 5, les 9 étoiles centrales, les liens et le déterminisme ;
- les 128 noms générés ;
- les 128 récompenses en cristaux comparées aux données ;
- les deux tirages de récompense et leurs limites ;
- l'achat, le refus sans cristaux, le prix exact et la revente ;
- les ressources, conteneurs, port et ingénieurs ;
- l'écriture atomique, la relecture, les compteurs et la reprise `.bak`.

Rendus :

```bash
"$GODOT" --path . -- --render-progress=docs/renders/progress
"$GODOT" --path . -- --render-game=docs/renders/game
```

Le renderer a produit 6 captures de progression et 11 captures de jeu, sans
échec. Les captures carte, parallaxe, boutique et victoire ont été inspectées
visuellement.

## 8. Limites et incertitudes

Ces points ne sont pas déterminables ou ne sont pas reproductibles localement,
et ne doivent pas être présentés comme validés :

1. **IAP** : les cartes premium et les paquets de cristaux de l'APK passent par
   Google/Apple. Les modules premium sont visibles mais non achetables ; les
   paquets de cristaux ne sont pas proposés (`crystalPacksExcluded`).
2. **Niveaux de modules > 10** : le catalogue Godot validé s'arrête à 10. Les
   récompenses originales `maxLevel = 20` sont donc plafonnées aux niveaux
   disponibles ; aucun niveau 11–20 n'est inventé.
3. **Conteneur de module** : `CONTAINERS` ne stocke pas le type du module.
   L'ouverture utilise le tirage `AwardRecord`; le type exact reste incertain.
4. **RNG AS3** : les variantes A/B du débordement uint ne sont pas confirmées
   sur appareil. Le test des modules signale toujours cet écart de référence.
5. **Interface** : les positions des nouveaux overlays sont calées sur les
   scènes extraites et les captures, mais ne sont pas un pixel-diff. La carte
   défile en continu et sa grille de fond suit le glissement avec le
   parallaxe de l'AS3 (`x_shift += xSpeed / -128`, soit un demi-pixel de
   grille par pixel de carte) ; le débattement vertical est borné à ±400 px,
   sans retour automatique au relâchement. Aux bords horizontaux, la carte et la
   grille s'arrêtent net, alors que `MScrollLayer` laissait un dépassement
   élastique dans l'AS3. Les captures au repos partent d'un décalage nul ;
   `map-parallax` fixe un décalage constant, indépendant du temps.
6. **Langues** : les textes EN/FR/RU sont disponibles dans les données ;
   l'interface de cette étape utilise le jeu de textes par défaut. Aucun
   sélecteur de langue n'a été ajouté.
7. **Trophées** : `SAVE20`, `BUILD45` et `UPGRADE20` sont enregistrés dans le
   profil, mais aucun écran de trophées n'est encore branché ; `KILL3BOSS` et
   `WINNER` restent à raccorder.
8. **Winroom** : le niveau 127 terminé revient sur la carte « cleared » ; la
   scène `winroom` et le reset original de fin de partie ne sont pas encore
   intégrés.
9. **Windows/Android** : la logique utilise `user://`, les entrées
   souris/tactile et le stage est agrandi uniformément comme dans
   `GameScreen`. Le dépôt ne contient toutefois pas de `export_presets.cfg` ;
   aucun export Windows ou Android n'a été produit ni lancé dans cet
   environnement. Les tests sont headless sous Windows.
10. **Tests d'interaction** : les règles et les transactions sont testées
    directement ; les clics réels sur tous les boutons de la carte et de la
    boutique n'ont pas été pilotés automatiquement. Les rendus confirment le
    dessin, pas chaque transition d'entrée.

## 9. Bilan

Fonctionnel :

- carte de 128 niveaux, navigation, états verrouillé/disponible/terminé ;
- progression et déblocage des niveaux centraux ;
- profil persistant, reprise après redémarrage et secours `.bak` ;
- récompenses, achats, revente, ressources, conteneurs et port ;
- routes `map` et `shop`, retours hangar/carte ;
- interface 820 × 480 avec les assets extraits.

Reste à faire avant de considérer la progression totalement identique à
l'original :

- IAP et restauration des achats premium ;
- niveaux de modules au-delà de 10 ;
- `winroom` et remise à zéro de fin de partie ;
- écran de trophées et raccordement de `KILL3BOSS`/`WINNER` ;
- validation sur un appareil Android et comparaison interactive complète.
