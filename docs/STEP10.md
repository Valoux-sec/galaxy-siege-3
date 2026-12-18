# Étape 10 — revisite critique et consolidation finale

**Version consolidée : `0.10.0-step10`** — Godot 4.7.2.stable — 1er décembre 2026.

> **Document historique de l'étape 10.** Les compteurs de cette étape sont un
> instantané daté ; l'état courant (18 décembre 2026 : 15 suites, 4 129
> contrôles, `details`/`records` livrés, reset final, modules 11–20, exports
> release séparés) est dans `TECHNICAL.md` et `docs/audit/`.

## 1. Objet et méthode

Cette étape ne part pas du principe que les validations précédentes étaient
complètes. Le projet a été relu dans son ensemble, puis confronté à nouveau à
trois sources :

1. les classes ActionScript décompilées et les JSON extraits de l'APK ;
2. les scènes originales rendues par `SceneView` et les captures réelles ;
3. les suites Godot et les binaires Windows/Android effectivement produits.

La revisite a privilégié les questions qui n'avaient pas reçu de réponse
précise : écrans réellement routés, conditions exactes des trophées, lecture
transactionnelle d'une sauvegarde, retour entre écrans, état après la fin du
jeu et contenu réel des exports.

**Verdict :** la version Windows 0.10.0 est consolidée au niveau testé. La
version Android est construite et contrôlée statiquement, mais **toujours pas
exécutée** sur appareil ou émulateur. La reproduction n'est pas déclarée
intégralement fidèle : les différences restantes sont listées au § 5.

## 2. Découvertes et corrections

### 2.1 Écrans originaux réellement absents

Les symboles `mainMenu`, `trophyRoom` et `winroom` existaient déjà dans les
données et les textures, mais aucune route ne les affichait. Ils sont
désormais construits à partir de la scène extraite, avec une couche
interactive qui reprend les rectangles de `Data/scenes.json` :

- `scenes/main_menu.tscn` — décor et logo originaux, quatre boutons
  (Continuer, Trophées, Réglages, Records ; le bouton « Plus de jeux » d'origine
  est retiré), niveau courant affiché ;
- `scenes/trophies.tscn` — cinq trophées, verrous, compteurs, flèches de
  défilement et panneau de description ;
- `scenes/winroom.tscn` — félicitations, « Galaxy is saved », remerciement et
  bouton de fermeture.

Le démarrage normal passe maintenant par `main_menu`, comme `MainMenu.as`.
Les options `--main-menu`, `--trophies` et `--winroom` permettent de les
vérifier directement. Le retour du hangar mène au menu au lieu de fermer
l'application.

### 2.2 Trophées : conditions et compteurs

`SAVE20` était validé au premier sauvetage de ressource. C'était faux :
`Resource.as` appelle `AchievementButton.giveIt("SAVE20")` à chaque ressource
sauvegardée et `Data/scenes.json` fixe `countToGive=10`. Le profil conserve
maintenant un compteur `achievementCounts`, et le trophée n'est validé qu'au
dixième sauvetage.

`KILL3BOSS` (cible 3), `WINNER` et les autres trophées utilisent la même
règle de seuil et de compteur figé. `KILL3BOSS` est validé à la victoire de
niveau ; l'AS3 le valide dans `AlienHeart.onDie`, et chaque niveau reconstruit
a effectivement un cœur comme objectif unique, donc le comportement de jeu
normal est équivalent. `WINNER` est validé à l'ouverture de `winroom`.

### 2.3 Sauvegarde transactionnelle

`ShipState.from_dict()` construisait directement l'état courant : un module
invalide rencontré au milieu de la liste pouvait laisser un profil
partiellement chargé. La lecture construit désormais un candidat complet,
valide les modules, les coordonnées, les emplacements et les identifiants,
puis adopte le candidat seulement en cas de succès. Un échec ne modifie plus
le profil en mémoire.

La récupération `.bak` persistante et la réécriture atomique de l'étape 9 sont
conservées. Les tests couvrent un module de type inconnu, une cellule
invalide, un JSON invalide et le maintien de l'état antérieur.

### 2.4 Navigation et petits défauts

- `Router.history` est plafonné à 32 entrées pour éviter une croissance
  indéfinie pendant les changements d'écran répétés.
- `SettingsScreen` accepte `returnRoute` : ouvert depuis le menu, il y
  retourne ; ouvert depuis le hangar, il revient au hangar.
- Le bouton retour du hangar sauvegarde puis ouvre le menu principal.
- L'annulation d'un glisser de conteneur remet aussi `_container_down` à faux,
  ce qui évite un état d'appui collant après une interruption.
- `SceneView` peut masquer un nœud par chemin hiérarchique. C'était nécessaire
  car `trophyRoom` réutilise le nom `container` à deux niveaux : masquer la
  rangée de trophées sans effacer le fond de la `DescriptionPane`.

### 2.5 Ce qui a été examiné

- **`GameplayScene.reset()` / `winroom`** : le `WinRoom.as` original appelle
  `GameplayScene.reset()`, qui vide la progression de partie et recharge un
  hangar neuf ; les trophées permanents survivent. La reconstruction applique
  désormais ce reset après `WINNER`, sauvegarde immédiatement le profil neuf
  et conserve les trophées (voir le registre de l'étape 10).
- **`KILL3BOSS`** n'est pas branché sur un signal `boss_destroyed` distinct ;
  il est validé au gain, ce qui revient au même tant que le cœur est
  l'objectif de chaque niveau. La dépendance exacte à l'événement est notée
  dans le registre.
- **`details` et `recordsRoom`** sont partiels (route et scène présentes, fiche et records locaux incomplets) ; `craft` est décrit ci-dessous.
- **IAP**, classement Google Play et paquets de cristaux restent hors
  périmètre ; les niveaux 11–20 des armes sont désormais calculés et proposés,
  avec des valeurs à valider sur appareil.
- Les animations de notification de trophée (toile d'étoiles, défilement
  automatique, `showAnimationSound`) ne sont pas rejouées ; l'écran et les
  interactions de base le sont.

### 2.6 Champ de force des boucliers (3 décembre 2026)

Le joueur a confirmé le comportement perçu en jeu : le **rond entier** du
bouclier (types 20/40) bloque les tirs et les renvoie, et pas seulement
quand un tir vise le module. `GameProjectile` intercepte donc tout projectile
ennemi qui entre dans le disque, le place sur le cercle, inverse sa vitesse
vers l'extérieur et le laisse s'éloigner ; le bouclier encaisse les dégâts par
son propre `ShipModuleTarget` (réduction des cabines 2 comprise), ce qui
consomme ses PV et déclenche l'arc `shield_f` du côté de l'attaquant ainsi que
le son d'impact. Un tir déjà renvoyé n'est plus bloqué, et un tir qui passe à
côté du rond touche normalement son module. Le rayon est celui du rendu
(`shield_field_radius`), donc l'écran ne peut pas afficher un champ plus petit
ou plus grand que la zone réellement bloquante.

Les rayons et faisceaux de la base alien (`BossController`) sont eux aussi
arrêtés sur le cercle : `_shield_blocking` coupe l'extrémité dessinée au point
d'entrée et c'est le bouclier qui encaisse. Les aliens accrocheurs
(`AlienSpy`) ne sont pas des projectiles et ne sont pas interceptés.

Contrôles après ce correctif : `--verify-game` **300 / 300**, `--verify-enemies`
**884 / 884** et `--verify-ship` **160 / 160**, 0 échec. Le tableau du § 3 reste la photo
du 1er décembre (216 et 247 contrôles).

### 2.7 Écran atelier `craft` (3 décembre 2026)

La route `craft` était déclarée depuis l'étape 1 mais sa scène n'existait pas :
le bouton `Btn_craft` du hangar ne menait nulle part. L'écran est maintenant
construit sur la scène extraite (`Data/scenes.json`, 91 nœuds) :

- `scenes/craft.tscn` + `scripts/craft/craft_screen.gd` — décor `craft`,
  musique 13, sauvegarde du profil et retour au hangar. La scène est
  `isScrollable` : ses données portent le décalage de la dernière session
  (`x=-275, y=101`), que `SceneView.set_root_position_override()` remet à
  l'origine pour afficher l'atelier entier. L'option `--craft` ouvre l'écran
  directement.
- `scripts/craft/craft_overlay.gd` — les trois cristaux de la colonne droite
  (`addG/R/B`, 685 × 139/232/325) ajoutent, les cristaux alloués sur la
  plateforme (`removeG/R/B`, 299/375/450 × 322) retirent, boutons OK et
  retour d'origine. `crystallsG/R/B` (686 × 161/254/347) donnent les
  cristaux restants, `crystallsGa/Ra/Ba` (300/375/450 × 332) les alloués,
  `ingeners R+G+B/engineers`, messages `NEED_RC/NEED_GC/NEED_BC` et alerte
  d'ingénieurs. Le survol cerne le bouton (les états `over` des `MButton`
  ne sont pas animés).
- L'aperçu reprend `updateModule()` : `Module.getNew(50, R+G+B−2, …, R+1,
  95+25G, B, 5+2(R+G+B), 4(R+G+B))` à alpha 0,5 au-dessus de la plateforme,
  cercle de portée et `DescriptionFrame` : panneau `UI_descriptinPanel` à
  (259, 414), portrait `UI_eng_portr` à (44, 402) échelle 1, titre
  `<nom> (level N)`, quatre lignes `txt1..4` (prix, PV, dégâts, portée) aux
  quatre coins du panneau et `txt5` pour la recharge. Le type 50 conserve le
  `delay` de 90 frames de `Module.updateView`, soit `Recharge : 1.50 s`.
  Les messages (`FlyText`) s'affichent au-dessus du bouton cliqué.
- `ShipState.craft_preview()` / `craft_module()` portent les formules et les
  contrôles : `NEED_R*` pour une couleur manquante, limite d'ingénieurs,
  cristaux disponibles, module type 50 rangé dans le stock, cristaux débités
  et répartition remise à zéro. `ModuleCatalog.make_module()` accepte
  désormais un type 50 de niveau supérieur à 10 (jusqu'à 37), sans quoi la
  fabrication et la relecture d'une sauvegarde échouaient au-delà de douze
  cristaux.
- Le bouton atelier du hangar (`labBtn`, `Btn_craft` à 654,388) n'apparaît que
  si `engineers > 3` (`Hangar.labIsVisible`), y compris après l'ouverture d'un
  conteneur d'ingénieur ; il ouvre `craft` avec l'état courant.

La limite `max(1,R) + max(1,G) + max(1,B) < engineers` est celle de
`CraftRoom.canIncrease`, évaluée **avant** l'incrément : une couleur encore à
zéro est toujours ajoutable (elle ne change pas la somme `max(1,·)`) et la
distribution atteignable plafonne à `R+G+B == engineers`. La fabrication
refuse au-delà, ainsi que les cristaux manquants, et un `+` grisé (plus de
cristal de cette couleur) ne fait plus rien.

Contrôles à l'étape 10 : `--verify-progress` **217 / 217** (cas `craft`, 37 contrôles,
 dont une fabrication de niveau 37 relue depuis une sauvegarde),
`--verify-hangar-ui` **134 / 134** (répartition, limite, alerte, aperçu,
fabrication, cristaux épuisés, commandes, description et compteur dans
l'écran, bouton du hangar masqué/visible, route `craft`) et
`--verify-screens` **32 / 32** (route, scène, écran, état conservé, panneau
de stock coupé masqué). Captures locales de l'écran vide et de
l'aperçu inspectées : machine, cristaux des deux colonnes, panneau de
description, boutons OK/retour, `showCrystalsShop` intacts et compteurs
alignés sur la scène.

Mise en page : le panneau de stock `defaultAcceptor` (x=-127, coupé par le
bord gauche) est masqué, le panneau de description est remonté de 20 px pour
que son bord bas reste dans le stage, et le compteur d'ingénieurs est décalé
à x=520 pour ne pas passer sous ce panneau.

Écarts assumés : la fabrication est immédiate (le module rejoint le stock au
clic sur OK) au lieu de rejouer les ~200 frames de rayons et flashs de
`CraftRoom.update()` ; les animations `animR/G/B`, `t1/t2`, `lh/rh` et
`flash1/2` ne sont pas rejouées. La confirmation de fabrication est un
`FlyText` (« Homemade gun · niveau N → stock ») au-dessus de OK, alors que
l'AS3 envoie le module vers `defaultAcceptor` sans texte ; l'alerte
d'ingénieurs (`enginersAlert`) devient un flash orange du compteur. L'anneau de portée `circle` (huit
`Help_circle_g` sans position dans les données extraites) est masqué et
redessiné en arc continu, avec un rayon borné à 150 px pour rester dans le
stage (la portée exacte reste affichée dans la description), au lieu d'être
mis à l'échelle par `circle.scale = range / 125`. Les trois `showCrystalsShop`
(603 × 122/208/308, achat de cristaux intégré à la plateforme) ne sont pas
portés : ils répondent par « Boutique de cristaux non disponible ». Le
module fabriqué rejoint directement le stock, sans l'animation de vol vers
`defaultAcceptor` (le clip `A` à 477,400).

### 2.8 Origine du tir des tourelles laser (3 décembre 2026)

Signalement en jeu : « quand un laser est tiré d'une tourelle, l'animation de
l'origine du tir n'est pas bien placée ». Le feu de bouche `Bullet_shoot`
(texture 87) était bien créé au point de sortie du canon, mais ce point était
faux pour les niveaux supérieurs, et le canon lui-même ne pointait plus au bon
endroit dans son cadre :

- `TextureGenerator` appliquait l'échelle de niveau de la base
  (`1 + min(level, 11) × 0,06`) **autour de l'origine du symbole**. Dans
  `Player.generateGun`, c'est l'enfant `body` qui est mis à l'échelle, autour
  de **son** point d'enregistrement (32,32 pour une texture 64 × 64, relevé
  dans le SVG de frame). L'art dérivait donc vers le bas-droite à chaque
  niveau : 3,8 px au niveau 2, 9,6 px au niveau 5, 21 px au niveau 11.
- Le balayage du point de sortie se fait sur la ligne médiane du canevas
  (`height / 2`). Au niveau 5, l'art décalé sortait de cette ligne : aucun
  pixel trouvé, `_scan_bounds` renvoyait (−1,−1) et le repli prenait
  `right = width − 1`, soit un point de sortie de **31 px** (le bord de la
  texture) au lieu de ~16 px (le bout du canon). Le feu apparaissait 15 px
  devant la tourelle, en plein vide, sur les six lasers de niveau 4-5 du
  profil.

Correctif : `bodyOrigin` est extrait par `tools/build_generator_assets.py` et
stocké dans `Data/generator_parts.json` ; `_place_base()` place la base à
`bodyOrigin + (origin − bodyOrigin) × bodyScale`, pour `_generate_turret`
(armes **et** modules) comme pour `generate_rocket`. L'art reste centré à
tous les niveaux, la ligne médiane traverse de nouveau le canon et
`shootPoint` retombe sur son extrémité (38,8 → 23,8 px pour un laser de
niveau 5, 21,36 → 19,36 au niveau 1) ; la roquette n'est plus rognée par le
canevas à partir du niveau 5. Effet de bord voulu : le contenu généré des
réservoirs et boucliers se replace aussi (6,7 px au niveau 3, jusqu'à 22 px
au niveau 10 pour une base de module à 7 % par niveau), centré dans son
cadre comme dans l'AS3.

Deux écarts du feu de bouche ont été corrigés dans la même passe :
`Gun.updtaeView` place `fire` à `midX = 3` (l'AS3 n'appelle jamais
`getMidpointFromTexture`, le décalage n'est donc jamais écrasé) et
`Gun.shoot` donne au canon une impulsion de recul `−min(8, √dégâts)` —
`−1` pour la roquette ; sa couche `rocket` (enfant `rocket` en (0,0) dans
`Gun.as`, marquée par `HangarAssets._add_rocket_child`) ne subit pas
`midX`, contrairement à sa tourelle 34. Le port dessine désormais ce recul
(`GameGun.recoil` appliqué à la couche `weapon` de `GameView._draw_module`,
le feu restant au point de sortie statique) et n'ajoute plus le facteur
`1,15` inventé à l'étape 7 sur le feu laser. Les deux ailerons de roquette
étaient en outre dessinés avec les `scaleY` inversés haut/bas par rapport à
`Player.generateRocket` : ils sont maintenant miroités du bon côté
(`down_y`/`up_y`).

Contrôles : `--verify-game` **300 / 300** (17 contrôles ajoutés : canon laser
centré aux niveaux 5/11, canon laser généré aux niveaux 1/5/11, point de
sortie exact aux niveaux 1/5/11, feu de bouche sur l'art au niveau 5,
décalage de 3 px du feu, recul puis retour du canon, impulsion plasma
proportionnelle aux dégâts, recul fixe de la roquette et couche roquette
non reculée, tourelles laser/plasma/roquette en jeu, roquettes générées aux
niveaux 1/5/11), `--verify-progress` **217 / 217**,
`--verify-hangar-ui` **62 / 62**, `--verify-screens` **26 / 26**,
`--verify-ship` **160 / 160**, `--verify-generators` **72 / 72** et le jeu de
validation régénéré (72 PNG, `validation-report.json` sans échec ; les
valeurs de `STEP2` §8.2 sont à jour). Captures locales du vaisseau réel
avant/après inspectées (laser de niveau 5 du profil, tir vertical) : canon
recentré dans son cadre et feu posé sur le bout du canon.

### 2.9 Atelier d'inspection des modules (4 décembre 2026)

Demande : « une scène dans un truc à part où je vois absolument tous les
modules pour voir s'ils sont bien mis ». Nouvelle scène
`scenes/module_lab.tscn` (route `modules`, option `--module-lab`), hors du
parcours de jeu.

Elle affiche **tous les modules du catalogue** en une grille, un type par
ligne et un niveau par colonne, et les dessine exactement comme le hangar :
`HangarAssets.module_layers()` + `layer_pose()` (rotation −90° de
`Module.getNew`, offsets des couches compris), avec derrière chaque module la
case `GA_cell` (texture 69) à l'échelle 1:1 et à l'alpha 0,78 du hangar —
la référence de placement du hangar. Le châssis de chaque module suit le niveau
global du vaisseau (profil sauvegardé, niveau 1 sans profil et en rendu), comme
dans le hangar et la partie (§ 2.17). La colonne de droite agrandit le module
survolé (×3, damier, croix de centrage) avec son nom localisé, son type, ses niveaux disponibles, son
nombre de couches et la taille d'art réellement dessinée.

Couverture : 17 types × niveaux 1 à 10, soit **156 modules** et 459 couches.
Les types 55 (`ATOMIC BOMB`) et 57 (`SUPPORT CALL`) n'existent qu'aux niveaux
1-3 (`priceByLevel`). Le type 30 (`ROCKET`) conserve le châssis et le boîtier
fourni ; le boîtier sert de sur-module et tourne avec la roquette chargée :
quatre couches par module. Le type 50 (`Homemade gun`) est fabriqué : l'atelier
montre ses dix premiers niveaux avec `R = niveau, G = B = 1`, donc
`Module.getNew(50, R + G + B − 2)` ; au-delà l'échelle de base sature
(niveau 11) et seuls les détails varient avec les statistiques, une
énumération exhaustive des allocations n'aurait donc pas de fin.

L'énumération, la génération et le contrôle vivent dans
`scripts/viewer/module_lab_data.gd` (partagés par la scène, le rendu et les
tests) ; la composition des couches est `HangarAssets.draw_layers()`, appelée
aussi par le hangar et l'atelier de craft pour qu'ils ne divergent pas.

Commandes :

- `godot --path . -- --module-lab` (ou `Router.goto("modules")`) ;
- `godot --path . -- --render-modules=docs/renders/modules` : capture
  `module-lab.png` (1280 × 1420, toutes les lignes visibles dans un
  SubViewport plus haut que la fenêtre) et `module-lab-report.json` ; en
  `--headless`, le rapport est écrit et l'image sautée (pas de renderer) ;
- `--module-lab --capture-ui=…` pour une capture de la fenêtre réelle
  (1280 × 720, grille défilante) ; la génération y est synchrone, sinon la
  capture tombait au milieu des lignes encore vides ;
- `--verify-modules` : contrôle headless (`docs/renders/modules/verify-report.json`) ;
- `scenes/fuel_preview_capture.tscn` : capture reproductible 1280 × 720 de
  l'aperçu ×3 FUEL aux niveaux 1 et 10, image générée dans
  `docs/renders/modules/`.

Le rapport du rendu exige la génération terminée, 17 types, 156 modules, 459
couches et aucun art manquant ; `--verify-modules` va plus loin : 17 types
ayant chacun des modules, niveaux exacts par type (1-3 pour 55 et 57, 1-10
sinon), **chaque couche avec une texture non nulle**, puis le rapport de
l'écran lui-même (45 contrôles : survol, clic, case vide, sortie et libellés
d'aperçu ; les entrées sont envoyées au signal `gui_input` de la grille,
sans souris système). Résultat : `ok: true`,
156 modules, 459 couches, 0 art manquant ; image de contrôle inspectée
(toutes les lignes remplies, cases alignées, aperçu ×3 correct).

![Atelier des modules](renders/modules/module-lab.png)

Fichiers : `scripts/viewer/module_lab.gd`, `scenes/module_lab.tscn`,
`scripts/viewer/module_lab_renderer.gd`, `scripts/viewer/module_lab_data.gd`,
`scripts/viewer/module_lab_tests.gd`, `scripts/viewer/fuel_preview_capture.gd`,
`scenes/fuel_preview_capture.tscn`, `docs/renders/modules/` ; `app.gd`
(`--module-lab`, `--render-modules`, `--verify-modules`), `router.gd` (route
`modules`), `main.gd` (mode rendu, suite, ouverture), `hangar_assets.gd`
(`draw_layers`).

### 2.10 Tourelle LASER niveau 1 HD (4 décembre 2026)

Demande : « J't'ai mis newmodelelaserniveau1hd.png pour le remplacer au
niveau 1 des tourelles, adapte les animations, sa position et les tirs ainsi
que l'origine du tir ». Le LASER du joueur (type 15) garde son canon généré
aux niveaux 6 à 10 ; les niveaux 1 à 5 reçoivent chacun le PNG fourni
(§ 2.12 à § 2.14)
(`assets/sprites/newmodelelaserniveau1hd.png`, 746 × 373, zone dense
699 × 327, 703 × 367 avec le halo).

Le modèle est une couche `weapon` unique, dessinée à la place du canon
`TextureGenerator` :

- largeur visible ramenée à **60 px** (échelle 0,08535), soit environ 31 px
  avec le halo. Le carter fait environ 26 px et tient dans la cellule de
  50 px ; le canon de 46 px dépasse volontairement, comme les canons générés
  de niveau élevé ;
- pivot source à **x = 196**, au centre de masse du carter (mesuré sur l'art),
  et non au centre du PNG qui contient tout le canon à droite. Le décalage de
  couche résultant est `(15,11 ; 0,21)` px : le carter tourne autour du module,
  le canon dépasse de 46,0 px et la crosse recule de 14,0 px ;
- `HangarAssets.gun_metrics()` renvoie ce `midPoint` et ce `shootPoint`
  mesurés sur les pixels opaques, donc `GameGun` place la bouche et le feu de
  bouche (3 px devant) au bout du nouveau canon. La rotation de visée, le recul
  `GameGun.recoil` et l'échelle de la couche restent les mécanismes existants ;
  aucun autre type ni niveau n'est modifié ;
- le LASER HD ne reprend pas le pré-roulement de trois pas de `Bullet.as` :
  son centre est avancé de `demi-longueur - 1 pas`, donc le premier pas de
  simulation de 10 px place exactement la queue du trait (long de 21,6 px)
  sur la bouche, au lieu des 19 px de vide laissés par l'ancien décalage. Le
  calcul suit l'échelle du projectile, donc reste valable si les dégâts font
  varier la longueur du trait. Les LASER des niveaux 6 à 10 gardent le
  comportement d'origine ; les niveaux 2 à 5 suivent la même règle que le
  niveau 1 avec leur propre art (§ 2.12 à § 2.14) ;
- le même `module_layers()` alimente le hangar, la boutique, l'atelier de
  craft, l'atelier des modules, les icônes de récompense et la vue en vol,
  donc le remplacement est identique partout. Les icônes de récompense
  appliquent désormais aussi l'offset de couche, sans quoi le canon HD
  dépassait de leur cadre, et n'affichent plus la barre de PV statique comme
  la boutique et la vue en vol ;
- le PNG est lu directement en développement et via la texture importée dans
  un export, comme `base.png` et `cockpit.png`. Son fichier `.import` est
  explicitement livré avec lui (exception dans `.gitignore`) pour qu'un
  checkout propre dispose de la texture sans repasser par l'éditeur.

Contrôles : `--verify-game` (contrôles ajoutés : chargement du PNG, largeur
visible, pivot, couche et échelle, bouche mesurée sur l'art et sur un bord
visible indépendant, point de sortie runtime, feu de bouche, non-régression
des LASER 6 et 10 et des autres armes, pré-avance d'un pas, orientation et
queue du trait sur la bouche après le premier pas),
`--verify-hangar-ui`
**120 / 120**, `--verify-modules` **45 / 45**, `--verify-enemies`
**884 / 884** et `--verify-screens` **27 / 27**. Le pivot x = 196 a été
vérifié sur un agrandissement du PNG avec repère (carter centré, canon à
l'avant) ; aucune capture de partie réelle avec un tir joueur actif n'a été
produite, le renderer nécessitant une fenêtre.
### 2.11 Modules à bouton : bombe atomique, réparation, appel support (4 décembre 2026)

Les trois modules du catalogue qui portent un bouton (`special.button`) étaient
rendus mais inutilisables : le bouton restait une image, et aucun effet n'était
branché. Ils sont maintenant fonctionnels, en suivant les trois chemins AS3 :

- **ATOMIC BOMB (55)** — `mod_nuke` appelle `NuclearExplode.explode()`.
  `NuclearBlast` reprend l'onde de l'objet `nuclear`/`nuclear2` :
  `100 + phase x 20` px sur 20 frames (niveau 1) ou 32 frames (niveau 2),
  `damage = 1` ou `2` appliqué **à chaque frame** à toute unité hostile dans le
disque, avec recul `direction x damage / size`. L'objet `nuclear3` n'existe pas
dans les données extraites : le niveau 3 prolonge la série à 44 frames et
3 dégâts. L'anneau creuse le terrain comme `Galaxy.clearTile` (échantillonnage
`5 / phase` rad, recalcul des autotiles autour du cratère). Le son est le 26.
- **REPAIR MODULE (56)** — `mod_heal` appelle `ShipWave.spawnWave
  ("eff_healWave")`. `RepairWave` part du module, avance de 5 px par frame et
  soigne chaque module vivant une fois de `min(HP, HP actuel + HP / 2)`, puis
  pose l'éclair `eff_e` (texture 159) sur le module atteint. Le son de l'objet
  (`sound = 38`) est joué une fois. Aucun module n'est sursoigné.
- **SUPPORT CALL (57)** — `mod_call` appelle `GameplayScene.callSupport()`.
  `SupportWing` reprend la formation de `supportShip_1/2/3` : un bouclier 40 et
  quatre tourelles ALIENGUN 35 aux quatre points cardinaux, de niveau 3, 8 ou
  10 selon le niveau du module appelant. Elle
  entre par le bas, se place au-dessus du vaisseau (décalage gauche, centre ou
  droite selon le niveau du module), tire automatiquement sur les ennemis à
  portée, puis repart au bout de 25 s. Le son est le 56. Comme dans l'AS3, les
  aliens ne ciblent pas les modules du support : la formation est invulnérable.

Le bouton lui-même reprend `Module.addBtn` : texture 155/158/160 centrée sur le
module, pastille de niveau `mod_btnlvl2/3` pour les niveaux 2-3, et **usage
unique** — `Module.buttonPressed` retire le bouton, le module et ses PV
restent. `GameScreen._begin_pointer` teste le bouton en coordonnées monde avant
de convertir le clic en ordre de déplacement : appuyer sur une bombe ne fait pas
bouger le vaisseau. Les sons déclenchés hors pas de jeu passent par une file
`queued_audio`, consommée au début du pas suivant.

Écarts assumés : le niveau 3 de la bombe est une extrapolation de la série
(l'objet `nuclear3` est absent) ; la trajectoire du vaisseau support est une
approche guidée (entrée par le bas, tenue au-dessus du vaisseau, sortie
verticale) au lieu des timelines `supportShip_1/2/3` ; la formation est
ramenée à cinq modules (les deux ROCKET du niveau 2, la seconde escouade et
les tourelles de niveau 16 du niveau 3 sont omises, le catalogue plafonnant
les niveaux à 10) ; le champ du bouclier du
support est dessiné mais n'intercepte pas les tirs, comme dans l'original où
les aliens ne le visent pas. Les particules `nuclear` (124/125) sont
approximées par l'anneau, le cœur et les arcs dessinés.

Contrôles : `--verify-game` **374 / 374** (34 contrôles pour les trois modules :
clic sur le bouton et clic à côté, couche d'art, consommation et
non-réutilisation, dégâts/recul/onde de la bombe, soin plafonné et fin de vague
de réparation, formation de cinq modules, tirs automatiques et retrait du
support, cratère dans le terrain), `--verify-audio` **85 / 85** (26, 38 et 56 passent de
`confirmed-unreachable`/`uncertain` à `confirmed`). Les autres suites restent
vertes (détail au § 3 et dans `docs/TECHNICAL.md`).

> **Mise à jour Riffle (6 décembre 2026)** : le Riffle niveaux 1 à 5 a
> désormais ses propres tourelles (`riffle1.png` à `riffle5.png`) ; les cinq
> tourelles laser décrites ici restent réservées au Laser. La géométrie est
> commune (`HD_TURRET_*`, `uses_hd_turret_art`, `hd_turret_override_metrics`) :
> 60 px visibles, bouche ~46 px et arrière ~-14 px, avec un pivot propre à
> chaque PNG (239 px sur les Riffle 1024×1024). Les compteurs 480/480 sont
> ceux de l'étape 10, la suite courante en compte 597.

### 2.12 Tourelle LASER niveau 2 (5 décembre 2026)

Demande : « Ok, je t'ai mis laserniveau2.png, intègre le comme le premier laser
mais ça sera le niveau 2 cette fois-ci ». Le niveau 2 du LASER (type 15)
reçoit le PNG fourni (`assets/sprites/laserniveau2.png`, 1440 × 720) avec le
même mécanisme que le niveau 1 : une couche `weapon` unique à la place du canon
`TextureGenerator`, partagée par le hangar, la boutique, l'atelier de craft,
l'atelier des modules, les icônes de récompense et la vue en vol.

- largeur visible ramenée à **60 px** (échelle 0,04573), même règle que le
  niveau 1 : le carter tient dans la cellule de 50 px et le canon de 45,7 px
  dépasse, comme les canons générés de niveau élevé. L'art est plus détaillé
  mais garde l'empreinte du niveau 1 : bouche à 45,73 px, arrière à −14,27 px,
  hauteur visible 29,2 px ;
- pivot source à **x = 378**, centre de masse du carter mesuré sur l'art (même
  méthode que le x = 196 du niveau 1), d'où un décalage de couche de
  `(15,64 ; 0,87)` px : le carter tourne autour du module, le canon dépasse de
  45,7 px et la crosse recule de 14,3 px ;
- le PNG contient un petit trait blanc isolé au bord droit et un halo quasi
  transparent : `get_used_rect` irait jusqu'à x = 1440 et la bouche serait
  mesurée 62 px source trop loin. La géométrie du niveau 2 écarte donc les
  colonnes et lignes qui portent moins de 8 pixels opaques
  (`HD_TURRET_DENSE_MIN_PIXELS`) ; le niveau 1 garde son `get_used_rect` d'origine ;
- `gun_metrics()` et la couche de dessin passent par
  `uses_hd_turret_art()` et `hd_turret_override_metrics()` : niveaux 1 à 5
  fournis, niveaux 6 à 10 générés. Le hangar, les icônes et la vue en vol ne
  peuvent pas diverger ;
- le projectile du niveau 2 aligne lui aussi la queue du trait sur la bouche
  réelle (`ProjectileSystem`), au lieu du pré-roulement de trois pas de
  `Bullet.as` ; les niveaux 6 à 10 gardent ce pré-roulement.

Contrôles : `--verify-game` **480 / 480**. Les cas « tourelle laser niveau 2 »
à « niveau 5 » comptent 19 contrôles chacun (chargement du PNG, bornes de
l'art, hauteur visible de ~30 px, pivot, bouche et arrière, bouche mesurée
indépendamment sur un bord opaque, couche et échelle, bornes identiques via la
texture importée, point de sortie runtime, queue du trait sur la bouche après
un pas, cinq images distinctes et canon généré du niveau 6) ; le cas du niveau 1
vérifie désormais que les niveaux 6 et 10 gardent leur canon et leur
pré-roulement. Le PNG et son `.import` sont versionnés avec
le code (exception dans `.gitignore`), comme ceux du niveau 1 ; sans l'art, le
niveau 2 retomberait sur son canon généré.

### 2.13 Tourelle LASER niveau 3 (5 décembre 2026)

Demande : « je t'ai mis une tourelle de niveau 3 aussi ( laser ) ». Le niveau 3
du LASER reçoit `assets/sprites/laserniveau3.png` (1440 × 720) par le même
chemin que les niveaux 1 et 2. Le tableau `HD_TURRET_OVERRIDES` remplace les
constantes séparées : chaque niveau y déclare son PNG, sa largeur visible, son
pivot et l'usage du rectangle dense, et les caches de texture et de métriques
sont indexés par niveau. Les cinq tourelles partagent donc un seul mécanisme,
et le niveau 3 n'a demandé aucune branche supplémentaire.

- largeur visible **60 px** (échelle 0,04751), bouche à 45,75 px, arrière à
  −14,25 px, hauteur visible 29,2 px : la même empreinte que les niveaux 1 et
  2, avec une zone utile un peu plus étroite que celle du niveau 2
  (1263 × 615 contre 1312 × 638, x 97..1360, y 25..640) ;
- pivot source à **x = 397**, choisi pour retrouver exactement cette empreinte
  (canon de 45,75 px et crosse de −14,25 px, comme les deux niveaux précédents),
  d'où un décalage de couche de `(15,34 ; 1,31)` px ;
- aucun pixel isolé dans ce PNG : le rectangle dense retrouve les bornes de
  l'art (le filtre reste appliqué, sans effet ici) ;
- `gun_metrics()`, les icônes, le hangar et la vue en vol passent toujours par
  `uses_hd_turret_art()` / `hd_turret_override_metrics()`, donc seul le niveau
  3 change ; son projectile aligne aussi la queue du trait sur la bouche réelle.

Contrôles : `--verify-game` **480 / 480**, dont un cas « tourelle laser niveau
3 » de 19 contrôles (chargement, bornes de l'art, hauteur visible, pivot, bouche et
arrière, mesure indépendante du bord, couche et échelle, point de sortie,
queue du trait après un pas, et bornes identiques via la texture importée —
chemin export `CompressedTexture2D` → `get_image()` → rectangle dense). Les cas
des niveaux 2 à 5 partagent le même contrôle paramétré : il vérifie que les
cinq tourelles ont chacune leur art et que le niveau 6 garde son canon généré.
Le PNG et son `.import` sont versionnés (exception dans `.gitignore`).

### 2.14 Tourelles LASER niveaux 4 et 5 (5 décembre 2026)

Demande : « Je t'ai mis les tourelles 4 et 5 ». Les deux PNG
(`laserniveau4.png` et `laserniveau5.png`, 1376 × 768) rejoignent le tableau
`HD_TURRET_OVERRIDES` ; aucune branche nouvelle n'a été nécessaire.

- niveau 4 : zone utile **1263 × 638** (x 65..1328, y 26..664), échelle
  0,04751, pivot **x = 365**, bouche 45,75 px, arrière −14,25 px, hauteur
  visible 30,3 px (le carter est un peu plus haut que les autres) ;
- niveau 5 : zone utile **1263 × 615** (x 65..1328, y 49..664), échelle
  0,04751, pivot **x = 366**, bouche 45,70 px, arrière −14,30 px, hauteur
  visible 29,2 px ;
- les deux PNG n'ont pas de pixel isolé ; le rectangle dense retrouve leurs
  bornes exactes, sans décalage. Les pivots sont choisis pour conserver
  l'empreinte des niveaux 1 à 3 (canon ~45,7 px, crosse ~−14,3 px) ;
- les cinq niveaux fournis partagent les mêmes fonctions (`hd_turret_art_texture`,
  `hd_turret_art_metrics`), les mêmes caches et le même alignement de faisceau.

Contrôles : `--verify-game` **480 / 480**. Les cas « tourelle laser niveau 2 »
à « niveau 5 » utilisent un contrôle paramétré unique (19 contrôles chacun :
bornes, hauteur visible, pivot, bouche, mesure indépendante, couche, texture
importée, tir, queue du trait, cinq images distinctes et canon généré du
niveau 6) ; le cas
du niveau 1 reste détaillé à part. Les PNG et leurs `.import` sont versionnés
(exception dans `.gitignore`).

### 2.15 Roquettes et boîtiers de roquette HD niveaux 1 à 10 (17 décembre 2026)

Demandes : « Les roquettes y'a que le premier module qui est bien, les autres
n'ont pas de version refaite en HD » et « Tu sais qu'il y a aussi
module_roquette qui doit s'améliorer avec la roquette ». Les neuf PNG HD
`assets/sprites/roquette_niveau2.png` à `roquette_niveau10.png` rejoignent
celui du niveau 1. Chaque roquette est un PNG HD distinct au style vectoriel :
même corps rouge, même nez et mêmes ailerons verts, même tuyère grise et mêmes
contours noirs, avec des détails progressifs (ailerons, blindages, pods,
boosts, cœur vert, bandes dorées au niveau 10). Chaque PNG fait 1024 × 1024 et
contient une roquette de 996 px de large, recadrée au chargement comme le
niveau 1.

Le boîtier `module_roquette` suit aussi le niveau : `roquette_base.png` reste
celui du niveau 1 ; `roquette_base2.png` à `roquette_base10.png` reprennent la
même silhouette de pince autour de la roquette, avec seulement un liseré vert
aux niveaux 2 à 9 et un liseré or au niveau 10, sans plaques ni évents.
`HangarAssets.rocket_base_art(level)` les charge et
`module_layers()` les utilise pour le type 30 ; les niveaux 11 à 20
réutilisent le niveau 10. La roquette chargée est réduite pour tenir dans le
boîtier : dans l'original, `Module_rock` (20 px de long) est plus court que
`ModuleT_rocket` (24 px) ; ici le boîtier fait 34 px de long et la roquette
28 px (28 × 7 à 28 × 9 selon le niveau), centrée entre les pinces. Elle ne
dépasse plus du boîtier.

`HangarAssets.rocket_art()` charge le PNG du niveau 1 à 10 et réutilise le
niveau 10 pour les niveaux 11 à 20, comme les dix trames d'origine. La flamme
des niveaux 2 à 10 est un calque HD séparé (`roquette_flamme.png`), dessiné
derrière le projectile par `GameView` et ancré sur la tuyère réelle
(`rocket_tail_anchor()`, qui tient compte des pointes arrière des niveaux 6 à
9) ; le niveau 1 fourni n'en a pas. Les `.import` des roquettes, des boîtiers
et de la flamme sont versionnés (exception dans `.gitignore`).

Contrôles : `--verify-game` **920 / 920** (roquettes et boîtiers HD distincts
aux niveaux 1 à 10, même silhouette de pince que le niveau 1, niveau 11 =
niveau 10, flamme séparée, ancrage tuyère, nez vert à droite, corps rouge,
fond transparent, liseré vert aux niveaux 2 à 9 et or au niveau 10, tailles
de module 28 × 7 à 28 × 9, roquette contenue dans le boîtier) ; `--verify-modules` **45 / 45** (156 modules,
459 couches, 0 art manquant) ; `--render-game` **30 captures, 0 échec**
(nouvelles captures `weapon-rocket-level10.png`,
`weapon-rocket-level10-flight.png` et `weapon-rocket-level7-flight.png`,
écart golden 0,0000) ;
`--render-modules=docs/renders/modules` régénéré (`module-lab.png` montre les
dix roquettes et leurs boîtiers HD). Captures temporaires de vol aux niveaux
2, 5 et 10 comparées à la roquette du niveau 1 : orientation, échelle, tuyère
et flamme alignées.

### 2.16 Châssis de modules régénérés à coins vifs (18 décembre 2026)

Demande : « regénère tout dans le même style corrige tout, fais que ce soit
bien carré, améliore le rendu ». Les onze châssis (`base.png`,
`baseniveau2.png` à `baseniveau10.png`, `basealien.png`) sont redessinés par
un générateur reproductible, `tools/build_module_bases.py` (Python,
numpy/PIL, même principe que `tools/build_background_planets.py`).

- **Style commun** : plaque carrée pleine à coins vifs (90°, aucun arrondi ni
  cercle, plaque entièrement opaque — alpha 255 partout, contrôlé par le
  générateur à chaque rendu), bordure sombre épaisse, biseaux clairs en haut à
  gauche, deux ou trois tons par élément, boulons carrés, rails à voyants
  carrés et liserés en L sur les bords extérieurs des blocs de coin.
- **Corrections de l'analyse** : `base.png` et `baseniveau2..10.png` passent
  de 1164×1130 / 970×970 (coins arrondis) à 1040×1000, rapport exact 52:50
  (52:50 × 20) ; l'ensemble des sources pèse environ 0,4 Mo au lieu de
  ~41 Mo. Le palier blanc des niveaux 6 à 10 (luminance du cadre
  190–203/255, ~90 % de la surface) est remplacé par de l'acier et du cyan
  sur plaque sombre : luminance du cadre mesurée de 39/255 (niveau 1) à
  54/255 (niveau 5), 55 à 69/255 (niveaux 6 à 9), 58/255 (niveau 10 sombre
  à armure or et cœur cyan). Niveaux 1 à 5 : bleu nuit et orange à partir du
  niveau 2, comme l'original. La bascule 5→6 devient douce (54 → 55/255) et
  chaque palier ajoute ou allonge voyants, liserés et évents.
- **Coque alien** : `basealien.png` reste 1024×1024 ; carapace carrée prune,
  blocs-crocs osseux aux quatre coins, crocs carrés sur les bords, yeux rouges
  carrés en haut et en bas, gueule sombre à membranes rouges.
- **Code** : `_base_override_texture()` réduit `base.png` à 156×150 (LANCZOS
  puis mipmaps) comme les châssis 2 à 10, au lieu de garder la source pleine
  résolution avec mipmaps ; la géométrie dessinée reste 52×50. Le sous-titre
  de l'atelier des modules nomme la bonne case (`GA_cell`) ; le châssis de
  l'atelier est aligné sur le niveau du vaisseau au § 2.17.
- **Documentation et écarts connus** : inventaire (tailles 1040×1000),
  `TECHNICAL.md` (§ 2 et § 4.2), `Data/render_screens.json` (raisons et
  plafonds de `hangar`, `shop` et `level1`), tableau `VISUAL.md` (`hangar`
  2,686 / 4,731 %, plafonds 3,50 ; 5,90 % ; `shop` 9,149 / 16,981 %,
  10,10 ; 18,20 % ; `level1` 7,823 / 16,279 %, 8,60 ; 17,50 %),
  `COMPARAISON-ORIGINAL-RECONSTRUCTION.md` et `audit/RELEASE.md`.

Contrôles : `--verify-game` **961 / 961** (châssis 1 à 10 conformes à leur
source réduite à 156×150 avec mipmaps — niveau 1 `base.png` comparé pixel à
pixel à sa source comme les niveaux 2 à 10 —, module fabriqué type 50
niveau 37 = châssis 10, coque alien 1024×1024 réduite à 159×159) ;
`--verify-modules` **48 / 48** (156 modules, 459 couches, 0 art manquant, dont
3 contrôles d'alignement du châssis sur le niveau du vaisseau, § 2.17) ;
`--verify-hangar-ui` **354 / 354** ; `--verify-ship` **194 / 194** ;
`--verify-screens` **439 / 439** ; `--verify-generators` **93 / 93** ;
deux générations successives donnent des PNG identiques (SHA-256) et le
générateur refuse toute plaque non opaque ;
`--render-modules=docs/renders/modules` régénéré (`module-lab.png`, 1280×1420 ;
`fuel-preview-1280x720.png` et `fuel-preview-level10-1280x720.png` par
`scenes/fuel_preview_capture.tscn`) ; `--render-hangar=docs/renders/hangar`
régénéré ; `--render-screens` (13 écrans) puis
`python tools/compare_renders.py --strict --threshold-pct 0.2` → 11/11 OK,
`python tools/check_visual_guard.py` et `--self-test` OK (le dépassement simulé
se calcule désormais depuis les plafonds publiés, au lieu de valeurs codées en
dur devenues caduques) ; `--render-game=docs/renders/game` **30 captures,
0 échec**, références `baseline/` figées, `golden-report.json` `ok: true`, écart
maximal 0,0000 ; `bash tools/capture_responsive.sh` régénéré (mobile, tablette,
bureau et boutique 35 modules, code 0) ; `python tools/check_counters.py` et
`python tools/check_docs.py` passent (15 suites, 4 129 contrôles). Planches de
contrôle 1040×1000, 156×150 et 52×50 inspectées ; `module-lab.png`, les aperçus
carburant et les captures `game`, `craft` et `hangar-default` inspectées.

### 2.17 Atelier des modules aligné sur le niveau du vaisseau (18 décembre 2026)

Demande : « dans l'atelier des modules, le châssis suit le niveau du module
alors que le hangar et le jeu utilisent le niveau du vaisseau : un module
niveau 10 apparaît en blanc dans l'atelier mais en bleu nuit en jeu. Aligne
l'atelier sur le niveau du vaisseau (et corrige au passage le sous-titre qui
parle de "cellule Module_base" au lieu de GA_cell). »

- **Châssis** : `ModuleLabData.fill_row(row, ship_level)` et
  `ModuleLabData.audit(catalog, ship_level)` passent le niveau global du
  vaisseau à `HangarAssets.module_layers()` au lieu du niveau du module.
  `ModuleLab` lit ce niveau dans le profil sauvegardé
  (`ShipState.PROFILE_PATH`, comme le hangar et la partie) au démarrage ;
  sans profil, en test, en capture ou en rendu, il reste à 1. `setup(params)`
  accepte `state` (rendu d'écrans), `shipLevel`, `savePath` ou `renderMode` et
  recharge les couches de tous les modules ; `fuel_preview_capture.gd` fige le
  niveau à 1 avant d'ajouter la scène.
- **Textes** : le sous-titre affiche « dessin identique au hangar (case
  GA_cell + couches module_layers) · châssis : niveau du vaisseau (NIV. N) »
  et la fiche « Châssis : niveau du vaisseau (NIV. N) » ; `report()` publie
  `shipLevel`. La note § 2.9 qui citait la case `Module_base` est corrigée en
  `GA_cell`.
- **Contrôles** : `--verify-modules` **48 / 48** (trois nouveaux contrôles :
  châssis du niveau 1 par défaut sur le LASER niveau 10 ;
  `setup({"shipLevel": 10})` qui applique le châssis 10 et met à jour fiche et
  sous-titre ; relecture du niveau depuis un profil sauvegardé ou un `state`
  transmis par le routeur).
- **Rendus et documentation** : `--render-modules=docs/renders/modules`
  régénéré (tous les châssis au niveau 1, `shipLevel: 1` dans
  `module-lab-report.json`), aperçus carburant régénérés
  (`scenes/fuel_preview_capture.tscn`), `--render-screens` puis
  `python tools/compare_renders.py --strict --threshold-pct 0.2` → 11/11 OK
  (métriques inchangées sauf `level1` 7,823 / 16,279 %, dérive d'animation de
  la capture), `python tools/check_visual_guard.py` et `--self-test` OK ;
  compteurs `TECHNICAL.md`, `COMPARAISON`, `STEP10`, `audit/*` mis à jour
  (15 suites, 4 129 contrôles) ; `check_counters.py` et `check_docs.py`
  passent.

## 3. Vérifications réellement exécutées

Photo du 1er décembre, avant les étapes 7 à 10 ; les chiffres courants sont
dans les notes des § 2.6 à 2.9 et dans `docs/TECHNICAL.md` (§ 4).

| Contrôle | Résultat |
| --- | ---: |
| `--verify-data` | 12 JSON, 0 référence non résolue |
| `--verify-ship` | 160 / 160 |
| `--verify-hangar-ui` | 26 / 26 |
| `--verify-game` | 216 / 216 |
| `--verify-enemies` | 247 / 247 |
| `--verify-audio` | 84 / 84 |
| `--verify-generators` | 72 / 72 |
| `--verify-progress` | 149 / 149 |
| `--verify-screens` | 18 / 18 |
| **Total logique** | **972 / 972, 0 échec** |
| `--audit-levels` | **128 / 128 niveaux, 0 échec** |
| Audit agrégé des niveaux | **1 408 contrôles** (`128 × 11`) |
| Comparaison statique | **11 / 11 scènes** sous les seuils |
| Windows 0.10.0 | exe lancé, menu par défaut, 8 routes capturées |
| Résolutions Windows | 1280×720, 800×600, 1920×1080 |
| Android | Photo du 1er décembre : APK/AAB construits et contrôlés statiquement ; **aucune exécution** ; voir `audit/RELEASE.md` pour l'APK courant |

Les cinq erreurs `Parse JSON failed` de `--verify-progress` sont produites par
les tests de corruption et attendues. Les avertissements ObjectDB de
`--verify-game` (212), `--verify-audio` (52) et `--verify-screens` (6)
proviennent des fixtures de test ; l'audit des 128 niveaux se termine sans
fuite.

### Captures inspectées

- `docs/renders/step10/main-menu.png`
- `docs/renders/step10/trophies.png`
- `docs/renders/step10/winroom.png`
- captures versionnées du binaire dans `docs/audit/captures/step10/` : menu aux
  trois résolutions, démarrage par défaut, hangar, carte, boutique, réglages,
  jeu, trophées et `winroom`.

Les captures montrent le menu complet, les quatre boutons, les cinq trophées
(dont quatre visibles et le cinquième accessible par défilement), le panneau
de description et l'écran final. L'état **déverrouillé** d'un trophée n'a pas
été capturé sur le profil réel ; il est couvert par `--verify-screens`
(`WINNER` sélectionné) mais pas par une capture.

## 4. Versions consolidées

Le tableau ci-dessous est le **build historique du 1er décembre 2026**. Le
build de maintenance courant (Windows, 5 décembre 2026), sa taille et son
SHA-256 sont dans [`docs/audit/RELEASE.md`](audit/RELEASE.md). `build/` n'est
pas versionné.

| Artefact | Taille | SHA-256 |
| --- | ---: | --- |
| `build/windows/GalaxySiege3.exe` | 120 953 976 o | `79b7905b517ba05848b88580f851d333ade426652337aa115e1c0e464c232964` |
| `build/android/GalaxySiege3-0.10.0.apk` | 161 775 388 o | `ad56fee1caf8a7eea4ef1780ac9b9ff16c550d9acabb6f72966c22b831e73b1e` |
| `build/android/GalaxySiege3-0.10.0.aab` | 64 030 157 o | `faa42be14f5a3ed406e6de83eb95e485dfe034ff8c06617e02260d64aac9d86d` |

Version Windows `0.10.0.0` vérifiée dans les propriétés du fichier. APK :
`versionName 0.10.0`, `versionCode 1000`, `minSdk 24`, `targetSdk 36`,
architectures `arm64-v8a` et `armeabi-v7a`. L'APK contient 804 textures
`.ctex`, le `Data/levels.json` source et aucun dossier de documentation,
`build`, `apk-work`, `android` ou secret.

L'APK et l'AAB sont signés avec la clé de **test**
`CN=Galaxy Siege 3 Reconstruction, OU=Build, O=MyPlayYard, C=FR`
(SHA-256 `dc8e639f25d4a91b1c48bd94be5a59339c57f8e4bf4d1036e4e84ad376a41b30`).
Ce n'est pas une identité de production Google Play.

À la date de cette étape, les anciennes versions 0.9.0 étaient conservées
(`GalaxySiege3-0.9.0.exe`, `GalaxySiege3-0.9.0.apk`, `GalaxySiege3-0.9.0.aab`).
Elles ne sont plus présentes dans le dossier courant ; voir
[`audit/RELEASE.md`](audit/RELEASE.md) pour l'état des artefacts.

## 5. Différences restantes avec l'original

### Différences fonctionnelles

1. `details` et `recordsRoom` restent partiels ; `mainMenu`, `trophyRoom`,
   `winroom` et `craft` sont portés.
2. Le `reset` final de `GameplayScene` est désormais appliqué par `winroom` (profil neuf sauvegardé, trophées conservés).
3. IAP, paquets de cristaux, publicité récompensée et classement Google Play
   sont absents ou remplacés par une explication honnête.
4. Les niveaux 11–20 des armes 10/15/30 sont désormais proposés ; les valeurs sont calculées depuis le modèle AS3 et restent à valider sur appareil.
5. Les animations de trophée (auto-défilement, étoiles, son de révélation) et
   les notifications Android ne sont pas reproduites.
6. Le sélecteur de langue EN/FR/RU est présent dans les réglages et dans le tutoriel, et la langue suit la locale système au premier lancement ; la couverture des libellés reste partielle.
7. Le retour depuis `winroom` va au hangar ; l'original ferme les scènes et
   réinitialise la partie.
8. La carte se parcourt par pas, pas par défilement continu.
9. Les récompenses de fin de niveau sont choisies dans une interface
   reconstruite, pas dans le panneau exact de l'APK.

### Approximations de fidélité

10. Terrain procédural Godot (fBm) différent du Perlin Flash exact.
11. RNG AS3 : la variante de débordement uint reste A/B, non confirmée par
    une exécution de référence.
12. Intérieurs de boss, certaines frames et trajectoires de faisceaux/rayons
    sont reconstruits à partir des données, pas comparés à une vidéo.
13. `GlowFilter` Flash est approximé par shader.
14. Trois textures sans sprite et une animation sans sprite restent des
    avertissements de données non bloquants.
15. L'atelier (`craft`) ajoute le module au stock dès le clic sur OK : les
    ~200 frames de rayons et flashs de `CraftRoom.update()` ne sont pas
    rejouées, pas plus que `animR/G/B` et `t1/t2`.

### Validation impossible dans cet environnement

- Android réel : `adb devices` est vide, aucun émulateur utilisable et
  `HypervisorPresent=False`. Tactile, paysage, pause/reprise, bouton Retour,
  mémoire, chauffe et performances ne sont pas testés.
- Aucune vidéo originale de gameplay : timings, difficulté et trajectoires ne
  peuvent pas être comparés temporellement.
- Aucune écoute intégrale des 62 MP3 ; 2 sons restent incomplets (1, 41), 39 incertain et 62 inutilisé ; 58/60/61 sont joués selon `niveau % 3`.
- Pas de session humaine complète ni de 128 parties manuelles.
- Pas de profilage FPS/mémoire Windows ou Android.

## 6. Non-régression et rollback

Les suites listées au § 3 ont été exécutées après les dernières corrections de
code, avant les exports. Les nouveaux écrans ont ensuite été vérifiés dans le
binaire Windows 0.10.0, et les paquets Android ont été contrôlés par `aapt`,
`apksigner`, `bundletool` et `jarsigner`.

Le détail des contrôles et des commandes est dans
[`audit/STEP10-REGRESSION.md`](audit/STEP10-REGRESSION.md). Le registre des
découvertes est dans
[`audit/STEP10-REGISTRY.md`](audit/STEP10-REGISTRY.md).

## 7. Conclusion

La reconstruction dispose maintenant de ses trois écrans manquants les plus
visibles, de trophées correctement comptés et d'une lecture de sauvegarde
transactionnelle. Elle reste une **reconstruction Windows jouable et
testée**, avec une version Android **construite mais non validée en
exécution**, et une parité imparfaite sur les écrans secondaires, l'IAP, les
modules avancés et les animations de récompense.

La version `0.10.0-step10` est la référence stable de cette phase. Elle ne
doit pas être présentée comme un portage Android validé ni comme une copie
pixel-perfect de l'APK original.
