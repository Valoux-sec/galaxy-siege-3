# Étape 10 — revisite critique et consolidation finale

**Version consolidée : `0.10.0-step10`** — Godot 4.7.2.stable — 1er décembre 2026.

> **Document historique de l'étape 10.** Les compteurs de cette étape sont un
> instantané daté ; l'état courant (20 décembre 2026 : 15 suites, 5 039
> contrôles, `details`/`records` livrés avec historique économique, reset
> final, modules 11–20, exports release séparés, rôles d'ennemis renforcés,
> boss à trois paliers en phase 3 et rééquilibrage économique) est dans
> `TECHNICAL.md` et `docs/audit/`.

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

Couverture : 20 types × niveaux 1 à 20 (3 pour 55/57, 1 pour 56), soit **347 modules** et 1298 couches.
Les types 55 (`ATOMIC BOMB`) et 57 (`SUPPORT CALL`) n'existent qu'aux niveaux
1-3 (`priceByLevel`). Le type 30 (`ROCKET`) conserve le châssis et le boîtier
fourni ; le boîtier sert de sur-module et tourne avec la roquette chargée :
quatre couches par module. Le type 50 (`Homemade gun`) est fabriqué : l'atelier en montre 20 niveaux
(limite du laboratoire) avec `R = niveau, G = B = 1`, donc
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
  `module-lab.png` (2000 × 1700, les 20 colonnes et toutes les lignes visibles
  à l'échelle 1:1, sans défilement) et `module-lab-report.json` ; en
  `--headless`, le rapport est écrit et l'image sautée (pas de renderer) ;
- `--module-lab --capture-ui=…` pour une capture de la fenêtre réelle
  (grille entière ajustée à la fenêtre, aperçu ×3 à droite) ; la génération y
  est synchrone, sinon la capture tombait au milieu des lignes encore vides ;
- `--verify-modules` : contrôle headless (`docs/renders/modules/verify-report.json`) ;
- `scenes/fuel_preview_capture.tscn` : capture reproductible 1280 × 720 de
  l'aperçu ×3 FUEL aux niveaux 1 et 10, image générée dans
  `docs/renders/modules/`.

Le rapport du rendu exige la génération terminée, 20 types, 347 modules, 1298
couches et aucun art manquant ; `--verify-modules` va plus loin : 20 types
ayant chacun des modules, niveaux exacts par type (1-3 pour 55 et 57, 1 pour
56, 1-38 pour 50, 1-20 sinon), **chaque couche avec une texture non nulle**, puis le rapport de
l'écran lui-même (59 contrôles : survol, clic, case vide, sortie, libellés
d'aperçu, alignement du châssis sur le niveau du vaisseau et vue complète
20 colonnes × 20 lignes ; les entrées sont envoyées au signal `gui_input` de
la grille, sans souris système). Résultat : `ok: true`, 347 modules, 1298
couches, 0 art manquant ; image de contrôle inspectée (toutes les lignes
remplies, colonnes N1 à N20 visibles, cases alignées, aperçu ×3 correct).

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

- largeur visible **60 px** (échelle 0,04753), bouche à 45,75 px, arrière à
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
  0,04753, pivot **x = 365**, bouche 45,75 px, arrière −14,25 px, hauteur
  visible 30,3 px (le carter est un peu plus haut que les autres) ;
- niveau 5 : zone utile **1263 × 615** (x 65..1328, y 49..664), échelle
  0,04753, pivot **x = 366**, bouche 45,70 px, arrière −14,30 px, hauteur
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
`ModuleT_rocket` (24 px) ; ici le boîtier fait 32 × 30 px (10 px de marge) et
la roquette 30 px (30 × 8 à 30 × 9 selon le niveau, 30/32 du boîtier), centrée
entre les pinces. Elle reste bien visible sans dépasser du boîtier.

`HangarAssets.rocket_art()` charge le PNG du niveau 1 à 10 et réutilise le
niveau 10 pour les niveaux 11 à 20, comme les dix trames d'origine. La flamme
des niveaux 2 à 10 est un calque HD séparé (`roquette_flamme.png`), dessiné
derrière le projectile par `GameView` et ancré sur la tuyère réelle
(`rocket_tail_anchor()`, qui tient compte des pointes arrière des niveaux 6 à
9) ; le niveau 1 fourni n'en a pas. Les `.import` des roquettes, des boîtiers
et de la flamme sont versionnés (exception dans `.gitignore`).

Contrôles : `--verify-game` **1001 / 1001** (roquettes et boîtiers HD distincts
aux niveaux 1 à 10, même silhouette de pince que le niveau 1, niveau 11 =
niveau 10, flamme séparée, ancrage tuyère, nez vert à droite, corps rouge,
fond transparent, liseré vert aux niveaux 2 à 9 et or au niveau 10, tailles
de module 30 × 8 à 30 × 9, roquette contenue dans le boîtier) ; `--verify-modules` **51 / 51** (347 modules,
1005 couches, 0 art manquant) ; `--render-game` **30 captures, 0 échec**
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
  de 1166×1130 / 970×970 (coins arrondis) à 1040×1000, rapport exact 52:50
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

Contrôles : `--verify-game` **1001 / 1001** (châssis 1 à 10 conformes à leur
source réduite à 156×150 avec mipmaps — niveau 1 `base.png` comparé pixel à
pixel à sa source comme les niveaux 2 à 10 —, module fabriqué type 50
niveau 37 = châssis 10, coque alien 1024×1024 réduite à 159×159) ;
`--verify-modules` **51 / 51** (347 modules, 1005 couches, 0 art manquant, dont
3 contrôles d'alignement du châssis sur le niveau du vaisseau, § 2.17) ;
`--verify-hangar-ui` **395 / 395** ; `--verify-ship` **211 / 211** ;
`--verify-screens` **541 / 541** ; `--verify-generators` **93 / 93** ;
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
`python tools/check_docs.py` passent (15 suites, 4 422 contrôles). Planches de
contrôle 1040×1000, 156×150 et 52×50 inspectées ; `module-lab.png`, les aperçus
carburant et les captures `game`, `craft` et `hangar-default` inspectées.

### 2.17 Atelier des modules aligné sur le niveau du vaisseau (18 décembre 2026)

Demande : « dans l'atelier des modules, le châssis suit le niveau du module
alors que le hangar et le jeu utilisent le niveau du vaisseau : un module
niveau 10 apparaît en blanc dans l'atelier mais en bleu nuit en jeu. Aligne
l'atelier sur le niveau du vaisseau (et corrige au passage le sous-titre qui
parle de "cellule Module_base" au lieu de GA_cell). »

- **Châssis** : `ModuleLabData.fill_row(row, ship_level)` passe le niveau
  global du vaisseau à `HangarAssets.module_layers()` au lieu du niveau du
  module. `ModuleLab` lit ce niveau dans le profil sauvegardé
  (`ShipState.PROFILE_PATH`, comme le hangar et la partie) au démarrage ;
  sans profil, en test, en capture ou en rendu, il reste à 1. `setup(params)`
  accepte `state` (niveau du vaisseau transmis) ou `renderMode` (niveau 1
  figé) et recharge les couches de tous les modules ;
  `module_lab_renderer.gd` et `fuel_preview_capture.gd` passent `renderMode`
  avant d'ajouter la scène.
- **Textes** : le sous-titre affiche « dessin identique au hangar (case
  GA_cell + couches module_layers) · châssis : niveau du vaisseau (NIV. N) »
  et la fiche « Châssis : niveau du vaisseau (NIV. N) » ; `report()` publie
  `shipLevel`. La note § 2.9 qui citait la case `Module_base` est corrigée en
  `GA_cell`.
- **Contrôles** : `--verify-modules` **51 / 51** (trois nouveaux contrôles :
  châssis du niveau 1 par défaut sur le LASER niveau 10 ; un `state` au
  niveau 10 qui applique le châssis 10, met à jour fiche et sous-titre, puis
  `renderMode` qui ramène le châssis au niveau 1 ; relecture par
  `_load_ship_level(path)` d'un profil sauvegardé isolé (NIV. 10) et repli à 1
  sans profil).
- **Rendus et documentation** : `--render-modules=docs/renders/modules`
  régénéré (tous les châssis au niveau 1, `shipLevel: 1` dans
  `module-lab-report.json`), aperçus carburant régénérés
  (`scenes/fuel_preview_capture.tscn`), `--render-screens` puis
  `python tools/compare_renders.py --strict --threshold-pct 0.2` → 11/11 OK
  (métriques inchangées sauf `level1` 7,823 / 16,279 %, dérive d'animation de
  la capture), `python tools/check_visual_guard.py` et `--self-test` OK ;
  compteurs `TECHNICAL.md`, `COMPARAISON`, `STEP10`, `audit/*` mis à jour
  (15 suites, 4 422 contrôles) ; `check_counters.py` et `check_docs.py`
  passent.
- **Relecture du 18 décembre 2026** : `setup()` se limite à `state` et
  `renderMode` (options `shipLevel` et `savePath` retirées), `audit()` ne prend
  plus de niveau, `_load_ship_level(path)` est testable sans toucher au profil
  réel et le libellé du châssis est partagé. Toujours 51 / 51 contrôles.

### 2.18 Refonte tactile, analyse du vaisseau et objectifs de carrière (19 décembre 2026)

La refonte complète ajoute le pilotage tactile configurable et persisté (joystick libre, fixe ou dynamique, position, taille, opacité, sensibilité, gaucher, zone fixe 112 px, anneau et flèche de direction, mode effets réduits), la pause tactile à 8 réglages dont les vibrations facultatives, la migration de sauvegarde v1 → v2, le monitoring FPS/CPU/mémoire réservé aux builds de développement (F3), l'analyse du vaisseau dans le hangar (DPS, puissance, résistance, bouclier, vitesse, autonomie), les synergies réelles entre modules adjacents, l'aperçu avant/après au glisser-déposer, les animations d'installation et de démontage, les télégraphes des rayons du boss et le panneau CAREER GOALS de l'écran Records. Les 263 clés UI EN/FR/RU sont couvertes ; les suites passent à 15 suites et 4 418 contrôles (`--verify-game` 1035, `--verify-ship` 223, `--verify-hangar-ui` 415, `--verify-screens` 559, `--verify-enemies` 801). Les rendus `docs/renders/screens`, `docs/renders/game` (30 captures, 0 écart) et la comparaison 11/11 sont régénérés le 19 décembre 2026.

### 2.19 Environnements de niveau : astéroïdes, turbulence, gravité (19 décembre 2026)

La passe ajoute trois environnements de niveau distincts, attribués de façon
déterministe hors tutoriel (niveaux 0 à 2 neutres) en cycle strict
astéroïdes → turbulence → gravité : 42, 42 et 41 niveaux, trois niveaux
consécutifs toujours distincts. La Faille, les tests de boss isolés
(`environments_enabled = false`) et les niveaux neutres gardent l'ancien
comportement.

- **Astéroïdes** : première annonce à 360 frames, puis 90 frames de télégraphe
  (couloir pointillé et balise sur le bord d'entrée) et 480 frames d'attente
  avant l'annonce suivante (cycle de 570 frames, première entrée à 450) ;
  1–2 rochers de rayon 12–20 px (1 ou 2 PV, plafond 8) naissent hors du cadre
  820 et des marges 20:9 puis traversent le terrain à 2,2–2,9 px/frame. Un impact retire `round(5 × intensité)` PV au
  module touché ; un tir allié non laser/arc/rail détruit le rocher, les tirs
  ennemis le traversent.
- **Turbulence** : calme initial 240 frames puis 300, annonce de 90 frames avec
  quatre flèches dans le sens de la rafale (8 directions), rafale de 180 frames
  qui pousse le vaisseau de `direction × 0,0045 × intensité` par frame.
- **Gravité** : deux puits alignés sur le centre du monde (rayon 230 px,
  centres à 34 % et 68 % de la hauteur) attirent le vaisseau de
  `0,005 × intensité` par frame dans leur rayon ; intensité bornée de 0,75 à
  1,25 selon le niveau.
- **Rendu et HUD mobiles** : aucun nouvel asset, aucun voile plein écran ;
  `GameView` dessine polygones, arcs et lignes, les repères et télégraphes
  restent visibles dans les profils faible, moyen et élevé (traînées de rafale
  5/8/12, détails des rochers et anneaux au-dessus du profil faible). Le HUD
  ajoute un badge coin haut gauche (icône, nom, état, alerte pulsée y compris
  pendant une vague active) et une annonce centrée 240 frames ; le pointeur
  d'objectif glisse sous le badge. Douze libellés EN/FR/RU rejoignent
  `Data/ui_texts.json` (283 clés).
- **Contrôles** : `--verify-game` passe à **1075 / 1075** (39 contrôles dédiés :
  attribution, timings exacts, plafond, impact, tir allié/ennemi, départ hors
  cadre 20:9, poussée, attraction (centre du puits compris), budget mobile,
  libellés EN/FR/RU bornés) ; `--verify-screens`
  reste à **559 / 559** en auditant le HUD des trois environnements et les
  états calme/rafale/rochers actifs dans les trois langues ;
  `python tools/check_counters.py` et `python tools/check_docs.py` passent
  (15 suites, 4 829 contrôles).
  Limites : aucun test sur appareil réel, aucune capture visuelle regardée dans
  cette passe ; l'intensité et le ressenti ne sont pas validés par une session
  humaine.

### 2.20 Rôles d'ennemis télégraphiés et équilibrage (19 décembre 2026)

La passe ajoute quatre rôles d'ennemis (`alien_fast`, `alien_tank`,
`alien_ranged`, `alien_support`) qui remplacent une partie des aliens de leur
taille, selon une assignation déterministe par taille et ordinal de spawn
(`EnemyLevelConfig.role_for_spawn`) sans consommer le RNG AS3 des vagues. Le
niveau 0 reste neutre ; le rapide apparaît dès le niveau 2, la distance dès le
niveau 3, le résistant au niveau 5 et le soutien au niveau 6.

- **Rapide** : PV ×0,8, vitesse ×1,45, ruée télégraphiée de 32 images puis
  dash kamikaze de 22 images ; **résistant** : PV ×1,6, blindage 20 %,
  vitesse ×0,65, coup lourd télégraphié de 42 images ; **à distance** : portée
  150–280 px, visée télégraphiée de 42 images avant le tir homing ;
  **soutien** : inoffensif, pulsation télégraphiée de 48 images, soin de 20 %
  des PV maximaux dans 170 px, recharge 300 images.
- **Rendu** : `GameView` dessine marqueurs, arcs de progression et lignes de
  visée en primitives vectorielles, sans nouvel asset ; événements
  `enemy_telegraph`, `enemy_heal` et `enemy_spawned.role`.
- **Audit et matrice** : `--audit-levels` reste 128/128 (1 408 contrôles) et
  ajoute `roleCounts`/`roleTotal` ; `tools/balance_matrix.py` ajoute les poids
  0,15/0,70/0,25/0,35 au score de charge et une section Rôles (15 231 rapides,
  1 446 résistants, 3 332 distances, 3 305 soutiens ; 127 niveaux avec au moins
  un rôle, 75 avec les quatre), puis régénère `docs/BALANCE-MATRIX.md`,
  `docs/balance-matrix.csv` et `docs/balance-matrix.json`.
- **Contrôles** : `--verify-enemies` passe à **856 / 856** lors de cette
  passe (46 contrôles dédiés : assignation, profils, télégraphes, dégâts,
  soin, déterminisme, neutralité du niveau 0 et intégration aux vagues), puis
  **881 / 881** après la phase 3, **890 / 890** après ses correctifs, **903 / 903** après la phase 4 ; `python tools/check_counters.py`,
  `python tools/check_docs.py` et `python tools/check_visual_guard.py` passent
  (15 suites, 4 829 contrôles à l'état courant ; instantané historique de la passe). Limites : aucun test sur appareil réel, aucune
  capture visuelle regardée dans cette passe ; le ressenti et l'équilibre fin
  ne sont pas validés par une session humaine.

### 2.21 Correctifs et perfectionnement du 19 décembre 2026

- **Audio** : pool de 16 voix globales, 3 voix par identifiant, vol de la plus
  ancienne, arrêt ciblé et annulation des effets différés ; `--verify-audio`
  123 contrôles.
- **Sauvegardes** : export/import avec empreinte `GS3-SAVE-1:...` et somme de contrôle tronquée
  SHA-256, décompression bornée, validation transactionnelle, écriture
  atomique et `.bak` ; boutons Exporter/Importer et statut localisé dans les
  réglages (329 clés UI EN/FR/RU) ; `--verify-ship` 272 contrôles,
  `--verify-screens` 653.
- **Cadrage mobile** : tests 21:9 ajoutés (écrans, partie, Faille, hangar,
  zones sûres simulées) ; `--verify-game` 1085, `--verify-farm` 185,
  `--verify-hangar-ui` 456.
- **Licences et exports** : `apk2-work/*`, `space-arena-assets/*` et
  `GalaxySiege3.exe` exclus des 5 presets ; outil
  `tools/check_export_hygiene.py` ; dépôt public et assets commerciaux encore
  présents dans `assets/` et l'historique, donc aucune version distribuable
  100 % libre. Total de la passe : 15 suites, **4 829 contrôles**, 0 échec.

### 2.22 Phase 3 — rôles renforcés et boss à paliers (19 décembre 2026)

- **Rôles d'ennemis distincts** : fureur sous 50 % des PV pour le rapide, le
  résistant et le tireur (vitesse ×1,25, cadence ×1,15, événement
  `enemy_enraged`) ; zigzag du rapide et récupération exposée 24 images
  (+25 % de dégâts subis) après une ruée manquée ; le tireur privilégie la
  cible la plus éloignée encore à portée et change de côté après son tir ; le
  soutien surcharge les alliés soignés (+15 % de vitesse et de cadence pendant
  90 images, `apply_overcharge`).
- **Boss à trois paliers** (`EnemyLevelConfig.BOSS_STAGES`) : `combat_stage`
  1 assaut (> 66 %), 2 pression (≤ 66 %), 3 dernier souffle (≤ 33 %), sans
  changer `BossController.phase` (0/2/3). Chaque palier déclenche 1/2/3 zones
  télégraphiées (rayon 64/68/72 px, télégraphe 54/50/46 images, impact 18),
  puis une vulnérabilité de 120/96/72 images : le cœur subit +50/+75/+100 % de
  dégâts et faisceaux, rayons, parties et bras sont réellement figés
  (`_pause_hazards()`). Rendu vectoriel (`GameView`) : pips de palier, halo
  doré de vulnérabilité, zones de télégraphe et anneaux de progression.
- **Récompense adaptée** : `rewardBonus = 4 + niveau/8 + 1 si ≥ 4 faisceaux +
  1 si rayons`, plus 1 cristal par palier franchi (0 à 2), créditée une seule
  fois avant `win()` (`claim_reward()`, `record_boss_reward()` gardé par
  `boss_reward_recorded`) ; `bossBonus` et `bossStages` sont conservés dans le
  rapport de combat et la récompense en attente. Bonus de base cumulé :
  1 587 cristaux (maximum 21 par niveau) ; récompenses effectives garanties
  cumulées : **12 972** cristaux contre **11 385** de base.
- **Vérification** : audit des 128 niveaux **128/128**, **2 048 contrôles**
  (`128 × 16`, 5 nouveaux par niveau : `rolesAssigned`, `bossPhases`,
  `bossTelegraphs`, `bossVulnerability`, `bossRewards`), avec sonde
  comportementale par niveau (franchissement réel des paliers 2 et 3, vague de
  3 zones télégraphiées 46 images, impact, vulnérabilité 72 images avec
  faisceaux/rayons/parties figés, reprise, victoire par projectile et
  récompense de base + 2) et publication de `bossStageSpecs` dans
  `levels.json` ; `--verify-enemies` **903 / 903** (+34 depuis la passe rôles,
  dont 31 dédiés : 9 renforts, 16 paliers, 6 paliers 2 et 3), `--verify-game`
  **1124 / 1124** (+2), total 15 suites **4 865 contrôles**, 0 échec ; matrice
  régénérée (paliers lus dans `levels.json`, bonus de base cumulé 1 587
  cristaux, maximum 21 par niveau, budget effectif 12 972 à cette passe).
  Limites : lisibilité et tempo non jugés en main, aucun test sur appareil
  réel.

### 2.23 Historique économique et rééquilibrage (19 décembre 2026)

- **Historique économique** : `ShipState` passe au schéma `saveVersion` 6
  avec `economyHistory` (100 entrées glissantes `{seq, kind, currency,
  amount, balance, detail}` pour `buy`, `sell`, `upgrade`, `craft`,
  `reward`, `farm`, `daily`, `gather`, `loot` et les monnaies `crystal`,
  `R`, `G`, `B` ; montants signés et solde après opération) ; migration
  v5 → v6, crédits via `credit_crystals()`, rollback transactionnel par
  `from_dict(before)`. L'écran records ajoute un bouton HISTORIQUE (masqué
  tant que l'historique est vide, donc rendu par défaut inchangé) et un
  panneau paginé de 7 entrées (totaux des gains par couleur, solde courant,
  PRÉCÉDENT/SUIVANT, Échap/B pour fermer), avec 18 libellés EN/FR/RU (347
  clés UI × 3 langues).
- **Équilibrage** : supplément tardif `+max(0, (niveau - 63) // 4)` dans
  `ProgressRules.level_reward` (+496 cristaux, niveaux 64 à 128 ; total des
  récompenses de niveau 11 881, budget effectif **13 468** = base 11 385 +
  supplément tardif 496 + bonus de boss 1 587) ; paliers cosmétiques du
  vaisseau `[0, 0, 80, 140, 200, 270, 360, 470, 600, 750, 930]` soit
  **3 800** cristaux (28,2 % du budget effectif, contre 5 250 = 40,5 %) ;
  `ProgressRules.roll_award` corrigé (HEAL 56, CALL 57 et NUKE 55 sont
  tirables, avec un seul `rng.g()`, une courbe étalée sur n² valeurs et le
  biais vers les petites fortunes conservé). PLASMA et cabines 1 à 3
  restent premium sans IAP. Le NUKE (55) passe aussi de maxLevel 2 à 3 (prix
  600) : son niveau 3, prévu par le catalogue, devient récompensable ;
  `credit_crystals()` refuse un type inconnu avant crédit et les séquences
  relues sont normalisées.
- **Vérification** : `--verify-ship` **310 / 310**, `--verify-progress`
  **371 / 371**, `--verify-screens` **682 / 682**, `--verify-farm` **191 / 191**,
  `--verify-crystal-return` **275 / 275**, `--verify-reward-recovery` **71 / 71**,
  `--verify-game` **1124 / 1124**, `--audit-levels` **128/128** (2 048
  contrôles), total 15 suites **5 039 contrôles**, 0 échec ; matrice
  régénérée (aucune récompense hors plage, budget effectif 13 468). Limites :
  pas de session jouée à la main ni de test Android réel.

### 2.24 Atelier des modules : les 347 modules visibles d'un coup (20 décembre 2026)

Demande : « Je veux voir tous les modules en même temps stp pour tous les
inspecter graphiquement ». Le rendu `module-lab.png` n'affichait que N1 à N10
(anomalie ANO-R41) : `CONTENT_MAX_WIDTH = 1240` plafonnait le contenu alors que
la grille mesure 1568 px, et la fenêtre 820 × 480 de `modules.png` n'en montrait
que quatre colonnes.

- **Vue complète dans la scène** : `ModuleLab` calcule l'échelle d'ajustement
  (`grid_scale_for`, `grid_fits`) pour que les 20 colonnes de niveaux et les
  20 lignes de types tiennent dans la fenêtre sans défilement : 1:1 quand la
  place suffit (rendu 2000 × 1700), réduite sinon (62 % en 1920 × 1080, 37 %
  en 1280 × 720). Dans l'arbre, un second passage (`_fit_actual`) reprend
  l'échelle sur la taille réelle du conteneur de défilement, donc sur la
  hauteur mesurée du titre, du sous-titre et du rapport. La grille garde ses
  coordonnées 1:1 pour le dessin, le survol et le clic ; seule une enveloppe
  `GridWrap` est mise à l'échelle et le contenu se resserre autour de la
  grille et de l'aperçu ×3, centré par les marges extensibles. Le libellé de
  rapport affiche l'échelle (`grille 100 %`).
- **Rendu et rapport** : `CONTENT_MAX_WIDTH` passe à 2000 px ; le rendu
  2000 × 1700 montre les 20 colonnes N1 à N20 et les 20 types à l'échelle 1:1.
  `report()` publie `gridColumns` (20), `gridRows` (20), `gridScale` (1.0) et
  `gridVisible`, et n'est vert que si la grille entière tient dans la zone
  réelle de défilement, sans barre de défilement.
- **Contrôles** : `--verify-modules` **59 / 59** (cas « vue complète », 8
  contrôles : grille 20 × 20, échelle 1:1 et colonnes visibles au rendu
  2000 × 1700, ajustement sans défilement en 1920 × 1080, 1280 × 720 et
  820 × 480, mise à l'échelle appliquée à la grille, rapport vert).
- **Rendus et documentation** : `--render-modules=docs/renders/modules`
  régénéré (`module-lab.png`, 2000 × 1700 ; rapport avec `gridVisible: true`),
  aperçus carburant régénérés (`scenes/fuel_preview_capture.tscn`),
  `docs/renders/screens/modules.png` régénéré ; ANO-R41 marquée résolue ;
  compteurs mis à jour (15 suites, 5 039 contrôles).

### 2.25 Grappins 2-3 : aucune flamme au repos (20 décembre 2026)

Demande : « Les drônes qui sont les grabbers de niveau 2 et 3 ne doivent pas
avoir de flammes à l'arrêt ».

- **Couches statiques sans flamme** : `HangarAssets._add_grabber` ne crée plus
  de couche `grabber_flame` pour les drones 2-3 ; les couches ne contiennent
  que le ou les drones (un au niveau 2, deux au niveau 3), soit 1002 couches
  au lieu de 1005. `HangarAssets.draw_layers` n'a plus de paramètre
  `flame_frame` ni d'animation de flamme ; hangar, boutique, atelier et lab
  dessinent donc les drones au repos sans flamme. `grabber_flame_offset`,
  `grabber_flame_layer_pose`, les clés `grabber_flame`/`flame_phase` et
  `GameView.PLAN_FLAME` sont supprimés.
- **Flamme en vol seulement** : `GameView._draw_grabber_flame` reste appelée
  par `_draw_grabbers` pour les niveaux 2-3, uniquement quand l'entrée du
  drone n'est plus `idle` (sortie, transport, retour) ; `_draw_module` ne
  dessine plus de flamme au repos. Le halo bleu passe par `_draw_flame_glow`
  pour rester testable sans rendu.
- **Contrôles** : `--verify-game` **1162 / 1162** (nouveau contrôle « drones
  2-3 : aucune flamme au repos, flamme en vol » : niveaux 2 et 3, 0 dessin au
  repos, une flamme et un drone dessinés par drone en vol ; couches statiques
  sans flamme et `draw_layers` sans flamme pour les niveaux 1 à 10),
  `--verify-modules` **59 / 59** (347 modules,
  1298 couches, 0 art manquant). Total 15 suites **5 039 contrôles**, 0 échec.
- **Rendus et documentation** : `docs/renders/modules/module-lab.png` et
  `module-lab-report.json` régénérés (ligne GRABBER N2/N3 sans flamme, 1298
  couches), aperçus carburant régénérés, planche de contrôle
  `docs/renders/game/grabber-drones-2-3.png` refaite (repos sans flamme,
  cristal tenu avec flamme) ; `docs/MODULE-TABLE.md`, `docs/audit/VISUAL.md`
  et `tools/compute_module_stats.py` mis à jour. `docs/renders/screens/modules.png`
    est identique au pixel près (grille trop réduite pour montrer la flamme).

### 2.26 Tourelles 60/61/62 redessinées : Railgun, Scatter Cannon, Tesla Coil (20 décembre 2026)

Demande : « RailGun Scatter Canon Et Testla Coil que tu as généré sont très
moches, applique toi », puis « C'est une vue de haut qu'il faut, pas une vue de
côté ».

- **Neuf PNG remplacés** : `assets/sprites/railgun_tier{1,2,3}.png`,
  `scatter_tier{1,2,3}.png` et `tesla_tier{1,2,3}.png` (512 px de large, 211 à
  305 px de haut, 1 070 Kio au total) sont régénérés en **vue de dessus**
  (orthographique, canon vers la droite) avec le modèle d'image Gemini via
  l'outil de génération d'images, sur fond vert chroma retiré localement
  (détourage alpha, désaturation du vert, réduction LANCZOS). Rendu cel-shaded
  à contour sombre épais, blindage à dégradés, rivets et lueurs internes,
  dans le style des tourelles HD fournies (`laser6..10.png`, `riffle5.png`).
  Chaque famille a trois paliers de plus en plus lourds (niveaux 1-7, 8-14,
  15-20) :
  - Railgun : coque blindée bleu acier, optique cyan ronde, double rail à
    canal d'énergie cyan et nœuds en losange, colliers de renfort ; palier 2 :
    seconde optique à l'arrière ; palier 3 : lunette et colliers dorés,
    second cœur cyan arrière ;
  - Scatter Cannon : coque d'acier sombre à plaques orange, cœur-fourneau
    orange derrière une grille, bande de danger, barillet arrière à cartouches,
    canons parallèles à bouches évasées et évents orange : deux, trois puis
    quatre canons ; bagues et plaques dorées au palier 3 ;
  - Tesla Coil : coque indigo et violette, optique violette, bobines de cuivre,
    condensateurs arrière, diapason à pointes cuivrées ou dorées autour d'un
    orbe violet avec arcs électriques cyan-blanc ; palier 2 : deux
    condensateurs et prises plus larges ; palier 3 : ornements dorés, second
    condensateur et orbe agrandi.
- **Provenance et géométrie** : art original généré par IA, aucun pixel des APK
  n'est réutilisé ; la chaîne est archivée dans
  `tools/postprocess_extension_turrets.py` (prompts des neuf rendus Gemini,
  détourage chroma, désaturation du vert, recadrage 512 px et hauteurs cibles ;
  sortie dans `assets/sprites/` depuis les rendus bruts `td_*.png`). L'ancien
  générateur procédural `tools/build_extension_turrets.py` est supprimé. La
  géométrie reste calculée sur les pixels opaques
  (`HangarAssets._hd_turret_metrics`) : 60 px de large, bouche à 46 px du pivot,
  hauteur visible 23,6 à 31,1 px.
- **Contrôles** : `--verify-game` **1162 / 1162** (le contrôle existant
  « tourelles 60/61/62 : bouche 46 px, largeur 60 px, hauteur 22-34 px »
  vérifie aussi la hauteur visible, sans nouveau contrôle), `--verify-modules`
  **59 / 59** (347 modules, 1298 couches, 0 art manquant).
- **Rendus et documentation** : `docs/renders/modules/module-lab.png` et
  `module-lab-report.json` régénérés (2000 × 1700 ; lignes RAILGUN, SCATTER
  CANNON et TESLA COIL du niveau 1 à 20) ; `docs/renders/hangar/hangar-catalogue.png`
  régénéré (les autres rendus du hangar et leurs rapports restent en l'état) ;
  `docs/renders/game/level30-catalog.png` et sa baseline régénérés (seule
  capture de jeu recopiée ; écart pixel 0,66 % avant mise à jour de la
  baseline) ; `docs/ASSET-INVENTORY.md` (dimensions des 9 PNG),
  `docs/audit/VISUAL.md` §1.3, `docs/TECHNICAL.md` et
  `docs/ART-INSPIRATION-APK.md` mis à jour ; `docs/APP-WEIGHT-REPORT.md`
  régénéré.

### 2.27 Kit de calques séparés des tourelles 60/61/62 : statique, animable, effets (20 décembre 2026)

Demande : concevoir les éléments graphiques des tourelles avec une séparation
absolue entre statique, animable et effets visuels, chaque composant en PNG
indépendant transparent, classé A / B / C, avec pivots cohérents et assemblage
programmatique (moteur 2D).

- **Kit livré** : `assets/sprites/turrets/` (61 PNG + `manifest.json`, 1,9 Mio)
  dérivé des 9 PNG sources sans les modifier. Chaque calque d'une tourelle
garde le canevas exact de sa source (512 × H) et l'assemblage par `z`
croissant redonne le PNG source **au pixel près** (assertion dans le script) :
  51 calques de tourelle, dont **9 statiques A** (`turret_base.png`),
  **21 animables B** (`turret_cannon.png`, `turret_energy_core*.png`) et
  **21 effets C** (`turret_beam.png`, `turret_muzzle_glow.png`,
  `turret_muzzle_glow_barrelN.png`, `turret_vent_glow_barrelN.png`,
  `turret_energy_orb.png`, `turret_lightning.png`).
- **Décomposition par famille** : Railgun = socle, canon, canal d'énergie cyan
  (entre les rails), lueur de bouche, 1 à 3 noyaux ; Scatter = socle avec grille
  fixe du foyer, feu du foyer derrière la grille (`z = 0`), canon, 2 à 4 lueurs
  de bouche/évent ; Tesla = socle, canon (bobines et fourche), noyau violet,
  orbe violet entre les branches et calque d'éclairs/halo cyan-blanc distincts,
  la fourche restant creuse sans l'orbe. Aucun halo, éclair, lueur ni noyau
  n'est fusionné avec le socle statique.
- **Effets partagés** : 10 PNG détourés (fond vert chroma) générés par Gemini
  le 20 décembre 2026 : flash de tir, projectile et anneaux de chargement par
  famille (Railgun cyan, Scatter orange, Tesla violet) et explosion commune ;
  canevas 256×256 (320×160 pour les projectiles), ancrage bouche ou centre,
  `game_width`, échelle et pivot dans le manifeste. Les dix rendus bruts
  (`fx_*.png`, 7,9 Mio) sont archivés dans `docs/art-sources/turrets-fx/` ;
  les prompts et la chaîne de détourage sont dans `tools/build_turret_kit.py`.
- **Manifeste et géométrie** : `assets/sprites/turrets/manifest.json` donne
  pour chaque tourelle les catégories A/B/C, rôles, `z`, pivots, boîtes,
  pixels opaques et la géométrie de jeu calquée sur
  `HangarAssets._hd_turret_metrics` (`scale = 60 / largeur_dense`,
  `game_pivot_x`, `game_center_y`, `game_rear` −14, bouche 46 px) ; pivots des
  noyaux, axe du canon, `muzzle_point`, `tip_point`, `orb_point` pour Tesla.
- **Planche et documentation** : `docs/renders/turrets/parts-sheet.png` (les 9
  tourelles assemblées puis chaque calque par `z` croissant) ;
  `docs/TURRET-KIT.md` (classement, tableaux des calques et effets, recette
  d'assemblage Godot, reconstruction) ; `docs/TECHNICAL.md` § tourelles et
  `docs/audit/VISUAL.md` §1.3 complétés.
- **Contrôles** : `python tools/build_turret_kit.py --out <temp>` reconstruit
  depuis un dossier vide les 9 tourelles (assemblage exact 0 pixel d'écart) et
  les 10 effets depuis `docs/art-sources/turrets-fx/`, à l'identique du kit
  versionné ; un préflight refuse avant écriture toute sortie neuve dont un
  rendu brut manque. `tools/asset_weight_report.py` régénéré (1 500 fichiers,
  259,0 Mio, kit compris) ; `tools/check_docs.py` OK (15 suites,
  5 039 contrôles). Limites : zones cachées reconstruites (coque sombre, foyer
  éteint, fourche creuse), culasse du canon coupée sous le socle, résidus de
  masque bornés (6 px violets dans le canon Tesla tier 3, liserés cyan sombres
  aux logements de lentille Railgun tiers 2-3), kit non encore branché dans le
  jeu.

### 2.28 Kit de calques branché et améliorations très progressives (20 décembre 2026)

Demande : « fais que les améliorations soient progressives, je vois que tes
tourelles ont très rapidement 4 canons ou quoi, ça doit être très progressif ».

- **Progression portée par le manifeste v2** (`assets/sprites/turrets/manifest.json`,
  généré par `tools/build_turret_kit.py`) : paliers de coque inchangés
  (1-7, 8-14, 15-20) ; déblocages échelonnés `min_level` (Railgun :
  `energy_core_rear` à 11, `energy_core_left` à 19, l'optique avant
  `energy_core_front` portée par la coque tier 3 dès 15 → 1 noyau niv. 1-10,
  2 noyaux niv. 11-18, 3 noyaux niv. 19-20 ; Scatter : `cannon_barrel2` +
  `vent_glow_barrel2` à 11, `cannon_barrel4` +
  `muzzle_glow_barrel4` à 19 → 2 canons niv. 1-10, 3 niv. 11-18, 4 seulement
  niv. 19-20 ; Tesla : aucun déblocage) ; croissance linéaire `scale_from`
  (niveau 1) → 1,0 (niveau 20) : Railgun noyaux 0,90 et `beam` 0,94 ; Scatter
  foyer 0,86 et lueurs 0,92 ; Tesla noyau 0,90, orbe 0,82, éclairs 0,88.
  Section `progression` du manifeste (`unlocks`, `growth`, règles), compteurs
  `gated_layers` 6 et `growing_layers` 30. Scatter est découpé en
  `turret_cannon_barrel1..N.png` (un calque par canon, tri par centre de lueur
  le plus proche, anciens `scatter/tier*/turret_cannon.png` supprimés) : le
  kit compte 57 calques de tourelle (9 A, 27 B, 21 C) + 10 effets partagés,
  soit 67 PNG + manifeste, et l'assemblage reste exact au pixel près.
- **Moteur de calques** : `scripts/game/turret_kit.gd` (sans `class_name`) —
  `usable`, `has_kit`, `entry_for`, `tier_for_level`, `texture_for` (PNG disque
  puis `App.load_texture`, mipmaps), `level_scale`, `static_layers`,
  `draw(canvas, module, at, angle, frames, tint)` ; pulsation d'échelle et
  d'alpha déterministe depuis `time_frames` + `module.cell` ; offset
  `base + (Q − center) × s × (1 − k)` ; recul sur `cannon*`, `beam`,
  `muzzle_glow*`, `vent_glow*`, `energy_orb`, `lightning` (pas au socle ni aux
  `energy_core*`) ; `kick = clamp(-gun.recoil / 7, 0, 1)` amplifie lueurs,
  `beam`, orbe et éclairs sans toucher la pulsation des noyaux.
- **Branchement** : `HangarAssets._add_gun` ajoute les calques statiques du kit
  (champs `kit`, `kit_role`, `kit_barrel`, `kit_z`, `kit_min_level`) et
  `_new_turret_spec` passe par `TURRET_KIT.tier_for_level` ;
  `GameView._draw_module` (plan `PLAN_KIT = 16`, dessin unique au premier
  calque, angle `weapon_angle` si la tourelle tire sinon `art_rotation`) et
  `_draw_support_wings` (teinte alliée). Repli conservé : si le manifeste ou une
  texture manque, `static_layers()` renvoie `[]` et l'ancien composite
  `<famille>_tier<N>.png` est utilisé. `PLAN_KIT` et le manifeste sont inclus
  dans les cinq presets d'export (`export_presets.cfg`,
  `tools/check_export_hygiene.py`).
- **Effets de tir du kit (20 décembre 2026)** : les tourelles 60/61/62
  utilisent les dix effets partagés du manifeste avec ses ancres et largeurs
  (`TURRET_KIT.effect_*`, `draw_effect` : échelle = `game_width /
  dense_rect[2]`, pivot du canevas sur l'ancre `muzzle` ou `center`) :
  `GameEffect.create_shot_muzzle` crée le flash de bouche à
  `gun.muzzle_position()` (vie 0,16 s, croissance 16 %, repli animation 87) ;
  `GameView._draw_projectiles` dessine `rail_projectile` (tête du Railgun),
  `scatter_projectile` (plombs du Scatter) et fait avancer
  `tesla_projectile` sur l'éclair Tesla ; `GameView._draw_turret_charges` pose
  l'anneau `*_charge` à la bouche dans la moitié du cooldown précédant le tir
  (fenêtre 4 à 16 frames, pulsation déterministe) ; `GameEffect.create_weapon_hit`
  remplace l'impact par l'explosion commune (vie 0,30 s, croissance 35 %) sur
  les cibles du Railgun, les plombs du Scatter, les chaînes Tesla et les
  astéroïdes, les autres armes gardant les impacts VFX. Captures en jeu
  relues : anneaux de chargement, flashs et projectiles des trois familles,
  explosions d'impact du Railgun, du Scatter et du Tesla.
- **Contrôles** : `_test_turret_kit_progression` dans
  `scripts/game/game_tests.gd` (18 contrôles : déblocages aux bons niveaux,
  croissance linéaire et niveau 20 à l'échelle 1, recul des canons et effets
  mobiles sur les trois familles (socle et noyaux fixes), ordre de dessin
  (foyer Scatter derrière la grille, orbe Tesla avant les éclairs), pulsation
  des noyaux inchangée par le recul, repli sur le composite PNG quand une
  texture ou le manifeste manque ; effets : 10 clés et ancres, échelle et
  pivot dessinés, flash et repli 87, explosion des impacts réels 60/61/62) ;
  `--verify-game` **1184 / 1184**, `--verify-modules` **59 / 59** (1 298
  couches), `--verify-hangar-ui` **456 / 456**, total 15 suites **5 039
  contrôles**, 0 échec ; `tools/check_export_hygiene.py` OK (5/5 presets).
- **Rendus et documentation** : `docs/renders/modules/module-lab.png` et
  `module-lab-report.json` régénérés (1 298 couches), planche
  `docs/renders/turrets/parts-sheet.png` mise à jour ; captures de contrôle
  des tourelles 60/61/62 aux niveaux 1 à 19 et en combat (rotation, recul),
  puis des effets du kit en jeu (chargement, flashs, projectiles, explosions)
  inspectées ; `--render-game` passe sous le seuil de référence (écart maximal
  0,14 % pour 0,20 % autorisé) ; `docs/TURRET-KIT.md` (progression et
  intégration),   `docs/TECHNICAL.md`, `docs/audit/VISUAL.md`, compteurs et
  `docs/APP-WEIGHT-REPORT.md` mis à jour.

### 2.29 Roquettes launcher retravaillées : 20 roquettes et 20 boîtiers (21 décembre 2026)

Demande : « Retravaille graphiquement de manière précise et profonde tous les
modules de roquettes launcher ». Le kit précédent (dix roquettes, dix boîtiers
en pince, niveau 10 réutilisé aux niveaux 11 à 20) est remplacé par un kit
complet de **20 roquettes distinctes**, **20 boîtiers de lancement distincts**
et une **flamme plasma** commune, généré par `tools/build_rocket_launcher_kit.py`
(Python/PIL, supersampling ×2, sans aléa).

- **Roquettes** (`roquette_niveau1.png` à `roquette_niveau20.png`, 1024 × 1024) :
  pointées vers la droite, ogive rouge à coiffe blindée, coque rouge à
  panneaux, ailerons acier à liseré d'accent, ceintures, tuyère(s) à cœur
  lumineux. Trois paliers : orange (niveaux 1 à 7, une tuyère, lentille ambre,
  canards à 4, panneau de danger à 5, plaque à 6), cyan/acier (8 à 14, deux
  tuyères, double aileron, conduit cyan, ceintures cyan/or, noyau central à 10,
  boosters à 11, double canard à 13) et or/cyan (15 à 20, trois tuyères,
  coiffe et colonne dorsale or, chevrons, lames arrière à 16, lentille losange
  à 17). Taille recadrée de 882 × 198 à 958 × 320, hauteur chargée 30 × 7 à
  30 × 10 px. Tuyère unique centrée : le bord gauche recadré est à 3 px pour
  les 20 niveaux.
- **Boîtiers** (`roquette_base.png`, `roquette_base2.png` à
  `roquette_base20.png`, 1024 × 1024, contenu logique 32 × 30) : l'ancienne
  pince rouge/verte devient un **berceau blindé à rails** — bloc arrière à
  bande de choc, rails supérieur et inférieur symétriques à mâchoire avant et
  bec d'accent, canal central sombre à rails de guidage visible quand la
  roquette est partie, fentes, cellules d'énergie, panneau de danger, ergots
  dès le niveau 7, glyphe de palier (1 à 3 barres) sur la mâchoire et jauge de
  1 à 7 pips par palier sur le rail inférieur. Environ quatre-vingt-quinze
  pour cent du contenu utile est opaque (95,2 à 95,6 % selon le niveau), coins
  transparents ; chaque rail porte toutes ses cellules d'énergie (1 à 4),
  sans chevauchement avec le panneau de danger.
- **Flamme** (`roquette_flamme.png`, 512 × 256) : buse claire au bord droit,
  panache bleu à halo, cœur cyan clair, diamants de choc blancs. Toujours
  séparée des roquettes ; `GameView` l'ancre sur la tuyère
  (`ROCKET_TAIL_ANCHORS` passe à 20 entrées de 3,0) ; niveaux 2 à 20 seulement.
- **Branchement** : `HangarAssets.ROCKET_LEVEL_MAX = 20`, table d'ancrage à 20
  entrées, commentaires et docstrings alignés ; `module_layers()` garde les
  quatre couches du type 30 ; `.gitignore` versionne les 41 `.import`.
- **Tests** : `scripts/game/game_tests.gd` vérifie 20 roquettes et 20 boîtiers
  distincts, tailles 32 × 30, coins vides, canal sombre et rail acier, palettes
  par palier (orange 1-7, cyan 8-14, or/cyan 15-20), coque et ogive rouges,
  sources 1024 × 1024 uniques sans coupe, ancrages 20 × 3,0 confrontés à la
  première colonne opaque des PNG sources, palettes orange/or disjointes,
  flamme 512 × 256 à cœur clair, bornage au niveau 20 et couches du module.
- **Rendus et documentation** : planches `docs/renders/rockets/rocket-rockets.png`,
  `rocket-housings.png`, `rocket-modules.png`, `rocket-flight.png` et
  manifeste `rocket-kit.json` ; `docs/ROCKET-LAUNCHER-KIT.md` ; captures de jeu
  `weapon-rocket-level15(.png/-flight.png)` et `weapon-rocket-level20(...)`
  ajoutées, captures 7 et 10 mises à jour ; `--verify-game` **1189 / 1189**,
  `--verify-modules` **59 / 59** (1 298 couches), `--verify-hangar-ui`
  **456 / 456**, total 15 suites **5 064 contrôles**, 0 échec ;
  `--render-modules` et `--render-game` **36 captures, 0 échec** (références
  figées dans `docs/renders/game/baseline/`). Limite : aucun test sur appareil
  ni émulateur ; le kit est embarqué dans l'AAB 1009 réexporté le 21 décembre
  2026 (contrôles statiques OK).
