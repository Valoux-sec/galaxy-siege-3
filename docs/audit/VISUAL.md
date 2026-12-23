# Rapport de comparaison visuelle

Version **0.10.0**. Cette comparaison mesure la reproduction
**statique** de symboles et de scènes ; elle ne prouve pas le comportement
d'un écran ni le rendu d'une animation en jeu.

## 1. Ce qui a été comparé

`tools/compare_renders.py` compare, pour les 11 scènes de `Data/scenes.json`,
la référence courante d'une route applicative (`docs/renders/reference/`) et
son rendu Godot 820 × 480. La mesure publiée dans
`docs/renders/compare/report.json` compare les instantanés versionnés
`docs/renders/screens/` avec
`python tools/compare_renders.py --strict --threshold-pct 0.2 --force`
(image entière). `docs/renders/screens/` contient les instantanés exacts des
routes produits par `--render-screens` : chaque PNG est identique au rendu
frais. Les références `hangar`, `mainMenu`, `mapScene`, `trophyRoom`, `shop`,
`winroom`, `craft`, `recordsRoom`, `details`, `level1` et `settings`
conservent l'état visuel d'origine ou d'avant les changements ; `settings`
garde la référence sans bouton langue. Les références des écrans à décor SWF
(`mapScene`, `trophyRoom`, `shop`, `settings`, `craft`, `level1`) gardent aussi
les anciennes planètes de fond `Space_p1/p2/p3`, remplacées par des planètes
redessinées sur une base commune, puis régénérées par IA le 20 décembre 2026 (images originales inspirées de Space Arena, voir `docs/ART-INSPIRATION-APK.md`). Les références `mapScene` et `details` gardent aussi les anciennes planètes `Pic_mapStar`, régénérées par IA le 19 décembre 2026. `farm` et `modules` sont rendus sans référence et ne sont pas comparés.
L'ancien `records-1920x1080.png`, hors table et sans rendu frais, a été retiré.
Les anciens jeux `viewer/` et `godot/` restent disponibles localement pour la
comparaison de design (`viewer/` n'est pas versionné), avec `--references` et
`--godot` explicites.

**Limite capitale :** les images `docs/renders/screens/*.png` sont des rendus
SubViewport des **routes applicatives**, pas des captures d'une session
réelle. Elles prouvent la stabilité des symboles et de leur composition,
pas le comportement d'un écran ni une animation. Toutes les routes comparées
sont couvertes ; `--verify-screens` vérifie en plus leur structure.

## 1.1 Télégraphes des rôles (19 décembre 2026)

Captures de contrôle en jeu avec les quatre rôles en cours de télégraphe
(`docs/renders/game/telegraph-roles-20x9.png`, 1600 × 720, et
`telegraph-roles-21x9.png`, 2520 × 1080) : rapide (ruée jaune), résistant
(coup lourd orange), distance (visée rose) et soutien (soin vert), plus un
allié blessé dans la zone de soin. Constats et ajustements :

- les télégraphes sont désormais dessinés **après** le vaisseau, les
  boucliers, les ressources et les effets : leurs traits, anneaux et réticules
  restent visibles au-dessus de la coque (avant, le réticule de visée et les
  traits étaient masqués par les modules et le bouclier) ;
- le réticule de visée se place sur le module ciblé au lieu de prolonger le
  trait à 360 px au-delà de la cible ;
- contour sombre sous les traits, anneaux et arcs de progression pour rester
  lisible sur les rochers clairs ;
- remplissage du cercle de soin allégé (rayon réel de 170 px conservé) pour ne
  pas masquer les alliés ni les autres télégraphes ;
- télégraphe du rapide porté de 26 à 32 images (environ 0,53 s à 60 i/s) pour
  laisser un temps de réaction équitable sur mobile ; résistant et distance
  restent à 42 images, soutien à 48 images.

Contrôle automatisé : `--verify-enemies` (903 contrôles, 0 échec). Aucune
mesure de latence tactile réelle sur téléphone n'a été faite.

### Télégraphes et paliers du boss (phase 3, 19 décembre 2026)

- `GameView` ajoute des pips de palier et une surbrillance dorée du cœur
  pendant la vulnérabilité, ainsi que des zones de télégraphe vectorielles
  (orbe, nova, déluge) avec remplissage discret, contour sombre et anneau de
  progression, sous le vaisseau et les effets comme les télégraphes des rôles.
- Les impacts de zone et les faisceaux/rayons sont atténués pendant la pause
  de vulnérabilité (faisceaux, rayons, parties et bras réellement figés) ;
  aucun nouvel asset n'est ajouté et les rendus par défaut du boss dormant
  restent inchangés.
- Vérification headless (`--verify-enemies` : 31 contrôles dédiés — 9 renforts,
  16 paliers/télégraphes/vulnérabilité/récompense, 6 paliers 2 et 3 ;
  `--verify-game` : 2 contrôles de récompense/rapport) et audit comportemental
  des 128 niveaux (paliers 2 et 3, 3 zones 46 images, vulnérabilité 72 images
  avec armes figées, reprise, victoire projectile et récompense base + 2) ;
  aucune capture visuelle dédiée à ces zones n'a été relue dans cette passe,
  la lisibilité en main reste à confirmer.


## 1.2 Grappins niveaux 2 et 3 (19 décembre 2026, flamme au repos retirée le 20 décembre 2026)

Captures de contrôle : `docs/renders/game/grabber-drones-2-3.png` (planche
1720 × 954 de huit recadrages sur le vaisseau, extraits de captures 820 × 480
en mode rendu reproductible). Chaque ligne montre le même état à deux images
différentes : 24/28 au repos, sans flamme, et 32/37 avec un cristal tenu et la
flamme en vol.

- **Nouveaux drones HD** : `assets/sprites/grabber2.png` et
  `assets/sprites/grabber3.png` (264 × 264, taille logique 33 × 33, échelle 1)
  remplacent le petit sprite `Ship_droid_1` (animation 107) aux niveaux 2 et 3.
  Un drone au niveau 2, deux aux offsets `(-6, 9)` et `(6, -9)` au niveau 3,
  comme Taker2. Le corps reprend l'armure beige, l'œil rouge et le contour
  sombre du niveau 1 ; le niveau 3 ajoute des renforts acier, des liserés or,
  des voyants cyan et un aileron dorsal doré.
- **Invisibilité corrigée** : `grabber_claw_scale` renvoyait l'échelle de la
  pince du niveau 1 (50 / 1107 ≈ 0,045) pour les niveaux 2-3. Le drone de
  33 px logiques était donc dessiné à environ 1,5 px pendant la sortie et la
  prise, puis recouvert par le cristal : il semblait disparaître. Les drones
  utilisent maintenant l'échelle 1 (33 px logiques, soit 33 px de large) ;
  les tests verrouillent `display_size × échelle ≥ 30 px`.
- **Flamme animée en vol seulement** : `assets/sprites/grabber_flamme.png`
  (602 × 353, dessinée 24 × 12 px logiques, buse au bord droit) n'est plus un
  calque des couches statiques. Sa longueur suit
  `HangarAssets.grabber_flame_scale_x(frame, phase)`, cycle déterministe de
  24 images piloté par `state.time_frames`, avec un décalage par drone du
  niveau 3 et un léger balancement. Elle est ancrée sur la tuyère (le bord
  droit reste collé à la sortie) et n'est dessinée que lorsque le drone quitte
  le module, transporte le cristal ou revient (`_draw_grabbers`) ; au repos,
  le drone est dessiné par sa couche statique sans flamme, dans le hangar, la
  boutique, l'atelier, le lab et en jeu (`_draw_module`, `draw_layers`). La
  flamme du moteur du vaisseau dans le hangar reste animée par `flame_clock`
  (figée en mode rendu).
- **Pas de flamme à l'arrêt (20 décembre 2026)** : demande « Les drônes qui
  sont les grabbers de niveau 2 et 3 ne doivent pas avoir de flammes à
  l'arrêt ». `_add_grabber` ne crée plus de couche de flamme (1005 → 1002
  couches) ; `PLAN_FLAME` et la branche de flamme au repos de `_draw_module`
  sont retirés, `draw_layers` perd son paramètre `flame_frame`. La flamme
  reste dessinée par `_draw_grabbers` uniquement quand la phase du drone
  n'est pas `idle`.
- Le cristal tenu reste dessiné au-dessus du drone (x = 15 pour les niveaux
  2-3), donc derrière les mâchoires avant ; le corps et les ailes restent
  visibles autour et derrière lui.

Contrôles automatisés après la passe : `--verify-game` (1166 contrôles,
0 échec ; il vérifie aussi qu'aucune couche statique de grappin n'est une
flamme, que `draw_layers` n'en dessine aucune au repos et que `_draw_grabbers`
ne dessine rien pour un drone au repos puis la flamme et le drone en vol),
`--verify-hangar-ui` (456 contrôles, 0 échec), `--verify-modules` (59
contrôles, 0 échec ; 1002 couches) et `--verify-screens` (681 contrôles,
0 échec). Aucune validation sur téléphone réel n'a été faite.

### Aimant du grappin niveau 4 (20 décembre 2026)

La capture de référence `docs/renders/game/grabber-magnet-level4.png` (32e
capture de jeu, figée dans `baseline/`) montre un vaisseau cabine / grappin
niveau 4 / réservoir avec un cristal à portée. L'aimant est dessiné une seule
fois dans la case du module, sans pince, sans fil ni tige vers le cristal ; le
rapport `render-report.json` mesure un module de niveau 4, une seule couche
d'aimant à l'offset (0, 0), aucune entrée de pince, l'ancrage du module après
translation et un cristal rapproché de 30 px en 12 mises à jour (46 px restants
pour un rayon de 300). Contrôle : `--render-game=docs/renders/game` (32
captures, 0 écart) ; comparaison pixel 0/32.

## 1.3 Tourelles 60/61/62 redessinées (20 décembre 2026)

Demande : « RailGun Scatter Canon Et Testla Coil que tu as généré sont très
moches, applique toi », puis « C'est une vue de haut qu'il faut, pas une vue de
côté ». Les neuf PNG `assets/sprites/railgun_tier{1,2,3}.png`,
`scatter_tier{1,2,3}.png` et `tesla_tier{1,2,3}.png` sont régénérés en **vue de
dessus** (orthographique, canon vers la droite) avec
le modèle d'image Gemini via l'outil de génération d'images, sur fond vert
chroma retiré localement (détourage alpha, désaturation du vert, réduction
LANCZOS) : 512 px de large, 211 à 305 px de haut. Rendu cel-shaded à contour
sombre épais, blindage à dégradés, rivets et lueurs internes, dans le style
des tourelles HD fournies (`laser6..10.png`, `riffle5.png`). Les trois paliers
(niveaux 1-7, 8-14, 15-20) alourdissent la silhouette :

- **Railgun** : coque blindée bleu acier, optique cyan ronde, double rail à
  canal d'énergie cyan et nœuds en losange, colliers de renfort ; palier 2 :
  seconde optique à l'arrière ; palier 3 : lunette et colliers dorés, second
  cœur cyan arrière.
- **Scatter Cannon** : coque d'acier sombre à plaques orange, cœur-fourneau
  orange derrière une grille, bande de danger, barillet arrière à cartouches,
  canons parallèles à bouches évasées et évents orange : deux, trois puis
  quatre canons ; bagues et plaques dorées au palier 3.
- **Tesla Coil** : coque indigo et violette, optique violette, bobines de
  cuivre, condensateurs arrière, diapason à pointes cuivrées ou dorées autour
  d'un orbe violet avec arcs électriques cyan-blanc ; palier 2 : deux
  condensateurs et prises plus larges ; palier 3 : ornements dorés, second
  condensateur et orbe agrandi.

Géométrie en jeu inchangée : `HangarAssets._hd_turret_metrics` cale la largeur
visible sur 60 px et la bouche à 46 px du pivot ; la hauteur visible passe de
23,6 à 31,1 px selon la famille et le palier (contrôle `--verify-game` : 22 à
34 px). Le rendu `docs/renders/modules/module-lab.png` (2000 × 1700) montre les
lignes RAILGUN, SCATTER CANNON et TESLA COIL du niveau 1 à 20 ;
`docs/renders/hangar/hangar-catalogue.png` et `docs/renders/game/level30-catalog.png`
(avec sa baseline) montrent le vaisseau catalogue avec le nouvel art. Art
original généré par IA : aucun pixel des APK n'est réutilisé. La chaîne de
détourage et de recadrage est archivée dans
`tools/postprocess_extension_turrets.py` avec les prompts des neuf rendus ;
l'ancien générateur procédural `tools/build_extension_turrets.py` est supprimé.

### Kit de calques séparés (20 décembre 2026)

Le kit `assets/sprites/turrets/` sépare chaque tourelle en calques PNG
transparents indépendants sur le canevas exact de sa source : **A. statique**
(`turret_base.png`, 9 calques), **B. animable** (`turret_cannon.png`,
`turret_cannon_barrel1..N.png`, `turret_energy_core*.png`, 27 calques),
**C. effets visuels** (`turret_beam.png`, `turret_muzzle_glow*.png`,
`turret_vent_glow_barrel*.png`, `turret_energy_orb.png`,
`turret_lightning.png`, 21 calques), plus 10 effets partagés (flash de tir,
projectile, chargement par famille, explosion) de style cel-shaded assorti.
L'assemblage par `z` croissant redonne chaque PNG source au pixel près ; aucun
halo, éclair, lueur ni noyau n'est fusionné avec le socle. Planche :
`docs/renders/turrets/parts-sheet.png` ; documentation : `docs/TURRET-KIT.md`.

**Progression et intégration (20 décembre 2026)** : les améliorations sont
étalées sur les niveaux 1 à 20 par le manifeste v2 (déblocages `min_level` :
noyaux Railgun à 11 puis 19, l'optique avant du palier 3 gardant 2 noyaux
dès le niveau 15, canons Scatter 3 à 11 et 4 à 19 ; croissance
linéaire `scale_from` → 1,0 au niveau 20 des noyaux, lueurs, `beam`, orbe et
éclairs). Le kit est branché dans le hangar, le lab (1 298 couches,
`--verify-modules` 59/59) et le jeu (`scripts/game/turret_kit.gd` :
`HangarAssets._add_gun`, `GameView._draw_module` et `_draw_support_wings`,
rotation de visée, recul des canons et effets, pulsation déterministe, tri
`z` croissant du foyer Scatter derrière la grille et de l'orbe Tesla avant les
éclairs), avec repli sur l'ancien composite PNG par palier. Captures de contrôle inspectées
(tourelles 60/61/62 aux niveaux 1, 8, 11, 15, 17 et 19, combat avec rotation
et recul). Les dix effets partagés du manifeste sont aussi utilisés en jeu :
flash de bouche ancré sur la bouche, projectiles `rail_projectile`,
`scatter_projectile` et orbe `tesla_projectile` le long de l'éclair, anneau de
chargement `*_charge` à la bouche avant le tir, explosion commune sur les
impacts des tirs 60/61/62 (échelle `game_width / dense_rect[2]`, pivot sur
l'ancre) ; captures en jeu des trois familles relues (chargement, flashs,
projectiles, explosions d'impact), repli animation 87 et impacts VFX conservés.
`--render-game` passe sous le seuil de référence (écart maximal
0,14 % pour 0,20 % autorisé) ; `--verify-game` 1 184 contrôles.

## 1.4 Écran de fin de mission refondu (20 décembre 2026)

Les captures `docs/renders/game/victory.png`, `victory-single.png`,
`victory-boss.png` et `defeat.png` ont été relues en 820 × 480 puis figées dans
`baseline/`. La fenêtre sombre à coins vifs remplace l'ancien panneau compact :

- en-tête titre + secteur + durée + record, séparateur cyan animé et marques
  dorées aux coins ;
- colonne gauche : six tuiles de combat (durée, dégâts infligés et reçus,
  éliminations, tirs, précision `N/A` sans tir, meilleure arme et ses dégâts),
  trois objectifs à coche, modules vivants / total et ressources récupérées,
  puis statut de fin (cœur détruit ou grappin débloqué) ;
- colonne droite : récompenses en lignes lisibles (solde avant, butin, mission,
  objectifs, boss, solde final encadré en or) avec comptage animé, puis une ou
  deux cartes d'amélioration de 302 × 80 px ; chaque carte montre le nom réel
  de l'option, l'aperçu du module, le niveau avant → après, les statistiques
  avant/après, le prix et un badge d'état ; la carte sélectionnée a un cadre
  doré, un halo et des marques de coin, la carte disponible un badge vert, les
  états possédé / trop chère / indisponible ont leurs propres couleurs ; une
  carte possédée montre son prix et ses statistiques réels, une carte indisponible
  des tirets sans données inventées, les aides annoncent un déblocage après
  confirmation et le titre reste au singulier pour une liste mixte ;
- bouton primaire vert à coche, bordure dorée au survol, libellé
  CONFIRMER L'AMÉLIORATION (ou CONTINUER) et consigne au-dessus ; le HUD de
  combat est entièrement masqué par un voile sombre.

Contrôles : `--verify-game` 1 166 contrôles (dont 38 dédiés à la refonte et
aux neuf cas de mission), `--verify-reward-recovery` 70, `--verify-screens`
681 avec audit strict des libellés EN/FR/RU. `--render-game` produit 32
captures et `golden-report.json` donne 0 écart après la mise à jour des quatre
baselines. Aucun test sur téléphone réel n'a été fait ; le portrait 720 × 1280
est couvert par les tests de géométrie (bouton de 43,9 px physiques, cartes de
265 × 70 px), mais le jeu reste prévu en paysage.

## 2. Résultats

Seuils du rapport publié : `meanAbs ≤ 2,0` et `pctOver16 ≤ 0,2 %` sur
l'image entière (`strict: true`). `pctOver16` est le pourcentage de pixels
dont au moins un canal diffère de plus de 16/255.

Rapport régénéré le 23 décembre 2026 à partir des instantanés
`docs/renders/screens/`. Le 23 décembre 2026, le remplacement des 53 PNG de
boutons HD et de leur manifeste (`tools/build_original_buttons.py`) relève les
plafonds de `mapScene` (53,50 / 99,60 % pour 52,51 / 99,30 %), `trophyRoom`
(8,70 / 17,50 % pour 8,16 / 16,50 %), `settings` (11,50 / 39,50 % pour
11,14 / 38,34 %), `craft` (13,00 / 35,00 % pour 12,50 / 34,12 %),
`recordsRoom` (13,50 / 12,50 % pour 13,06 / 11,89 %) et `winroom`
(1,80 / 1,40 % pour 1,43 / 0,99 %, désormais écart connu) ; `shop`, `details`,
`level1`, `mainMenu` et `hangar` restent sous leurs plafonds. La référence `mainMenu` a été restaurée depuis l'état
d'avant la refonte à coins vifs du menu principal (elle n'est plus une copie du
rendu généré) et garde les anciens boutons rouges d'origine, le bouton
« Plus de jeux », retiré du menu le 18 décembre 2026 avec son icône d'origine,
ainsi que l'ancien vaisseau de la scène (animation 170), masqué le 18 décembre
2026 car le fond fourni contient déjà un vaisseau ; les boutons du menu ont été
redessinés en panneaux sombres à coins vifs avec icônes vectorielles le
18 décembre 2026. Les références `hangar`, `mapScene`, `trophyRoom`, `shop`,
`winroom`, `craft`, `recordsRoom`, `details`, `level1` et `settings` gardent
également l'état d'origine ou d'avant les changements. Les corrections des
écrans du 18 décembre 2026 (Scores, Boutique, Trophées, Menu, Réglages) sont
reflétées dans les rendus et les écarts connus, ainsi que les planètes de fond
`Space_p1/p2/p3` régénérées par IA le 20 décembre 2026 dans les décors SWF de
carte, trophées, boutique, réglages, atelier et jeu. Les planètes de carte et de fiche (`Pic_mapStar`) sont régénérées par IA le 19 décembre 2026 (images originales inspirées de Space Arena, voir `docs/ART-INSPIRATION-APK.md`) : les écarts connus de `mapScene` et `details` sont mis à jour et leurs références gardent les anciennes planètes à plat. Les lueurs d'ambiance ajoutées le 19 décembre 2026 (couche `background_glow.gd` : halos très légers des huit fonds statiques `mainMenu`, `details`, `hangar`, `shop`, `settings`, `records`, `winroom` et `craft`) sont éteintes à l'instant 0 et leur horloge est gelée en mode rendu : les instantanés et les métriques ne changent pas. Les bords du terrain de jeu (`Tiles_s1..s4`) sont d'abord lissés par `tools/smooth_terrain_tiles.py` (contours organiques continus, coins arrondis, lobes fondus dans le bord), puis les quatre atlas sont remplacés le 22 décembre 2026 par des créations originales de `tools/build_original_world_art.py` (masques d'autotile et motifs périodiques) ; la référence `level1` garde les anciens bords à coins à 90°. Les châssis de modules (`base.png`, `baseniveau2.png` à `baseniveau10.png`, `basealien.png`) sont régénérés à coins vifs par `tools/build_module_bases.py` le 18 décembre 2026 (paliers bleu nuit/orange, acier/cyan, or) ; les références `hangar`, `shop` et `level1` gardent les anciens châssis. Le bouton `CONFIGS` ajouté dans l'espace libre du hangar le 19 décembre 2026 explique l'écart de `hangar` (4,147 / 6,095 %, sous 4,40 / 6,50 %) ; la référence garde cet espace vide. Les boutons `Exporter` et `Importer la sauvegarde` ajoutés dans les réglages le 19 décembre 2026 expliquent l'écart de `settings` (5,537 / 13,035 %, sous 5,60 / 13,50 %) ; la référence garde la rangée d'origine sans ces boutons. Les planètes de fond `Space_p1/p2/p3` régénérées par IA le 20 décembre 2026 relèvent les plafonds de `craft` (4,80 / 10,00 %) et `level1` (alors 49,50 / 44,00 %). Le 22 décembre 2026, les sprites remplacés (3 par IA : vaisseau `base.png`, fond de hangar, fond du menu ; 33 procéduraux : 3 ennemis, 10 nébuleuses, 20 tourelles) relèvent les plafonds de `hangar` (16,00 / 42,00 %), `mapScene` (52,00 / 99,00 %), `shop` (11,00 / 20,50 %), `level1` (90,00 / 99,00 %), `mainMenu` (48,50 / 88,00 %) et `details` (36,50 / 80,00 %) ; les références gardent les sprites du SWF. Le 22 décembre 2026, le remplacement des tuiles `Tiles_s1..s4`, des décors d'étoiles `Space_StarB_pic`/`Space_StarF_pic` et des replis 1x des planètes `Space_p1..p3` par des créations originales (`tools/build_original_world_art.py`, `tools/build_background_planets.py`, captures `docs/renders/replacement/`) relève les plafonds de `shop` (13,90 / 35,00 % pour 13,512 / 34,073 %), `settings` (10,40 / 35,50 % pour 10,039 / 34,634 %), `craft` (9,00 / 30,50 % pour 8,681 / 29,765 %) et `trophyRoom` (6,60 / 17,00 % pour 6,287 / 16,143 %) ; `mapScene` 51,755 / 97,817 % (sous 52,00 / 99,00 %), `level1` 83,956 / 98,307 % (sous 90,00 / 99,00 %), `details` 35,370 / 78,140 %, `recordsRoom` 12,096 / 11,148 %, `mainMenu` 47,433 / 86,200 %, `hangar` 15,402 / 40,363 % et `winroom` 0,438 / 0,143 % restent sous leurs plafonds ou les seuils ; la comparaison donne 11/11 OK et les 36 captures de jeu sont régénérées avec leur baseline (`golden-report.json` OK). La carte du défi quotidien du portail `farm` n'est pas comparée (`farm` est rendu sans référence). L'atelier des modules aligne son châssis sur le niveau du vaisseau (niveau 1 dans les rendus) ; sa grille s'ajuste à la fenêtre pour montrer les 20 niveaux et les 20 types ensemble, et `modules/module-lab.png` (2000 × 1700) les rend tous à l'échelle 1:1. Le rendu force la
langue anglaise par défaut et les réglages audio par défaut sans les persister
(`_reset_preview_state` dans `screens_renderer.gd`), donc les images ne
dépendent pas du profil local.

Chaque écart intentionnel est déclaré dans `knownDifferences` de
`Data/render_screens.json`, source unique lue par `tools/compare_renders.py`
et `scripts/menu/screens_renderer.gd`, avec une raison et deux plafonds,
`maxMeanAbs` et `maxPctOver16`. Un écart n'est accepté que s'il reste sous ses
deux plafonds ; sinon la comparaison échoue (`knownDifferenceExceeded`). Les
plafonds sont publiés dans le rapport (`knownDifferenceLimits`).

| Scène (route) | Écart absolu moyen | Pixels > 16 | Canal max | Plafonds (moy. ; >16) | État |
| --- | ---: | ---: | ---: | ---: | :---: |
| hangar (hangar) | 15,402 | 40,363 % | 250 | 16,00 ; 42,00 % | ÉCART CONNU BORNÉ |
| mapScene (map) | 52,507 | 99,301 % | 236 | 53,50 ; 99,60 % | ÉCART CONNU BORNÉ |
| trophyRoom (trophies) | 8,158 | 16,504 % | 255 | 8,70 ; 17,50 % | ÉCART CONNU BORNÉ |
| shop (shop) | 13,609 | 34,615 % | 255 | 13,90 ; 35,00 % | ÉCART CONNU BORNÉ |
| settings (settings) | 11,138 | 38,339 % | 233 | 11,50 ; 39,50 % | ÉCART CONNU BORNÉ |
| level1 (game) | 83,956 | 98,307 % | 248 | 90,00 ; 99,00 % | ÉCART CONNU BORNÉ |
| mainMenu (main_menu) | 47,433 | 86,200 % | 250 | 48,50 ; 88,00 % | ÉCART CONNU BORNÉ |
| winroom (winroom) | 1,435 | 0,988 % | 246 | 1,80 ; 1,40 % | ÉCART CONNU BORNÉ |
| details (details) | 35,945 | 78,739 % | 238 | 36,50 ; 80,00 % | ÉCART CONNU BORNÉ |
| recordsRoom (records) | 13,057 | 11,887 % | 255 | 13,50 ; 12,50 % | ÉCART CONNU BORNÉ |
| craft (craft) | 12,502 | 34,118 % | 255 | 13,00 ; 35,00 % | ÉCART CONNU BORNÉ |

Le rapport `docs/renders/compare/report.json` indique `ok: true` et
`rawOk: true`, sans erreur, avec onze écarts connus bornés et documentés
(`hangar`, `mapScene`, `trophyRoom`, `shop`, `settings`, `craft`, `level1`,
`mainMenu`, `recordsRoom`, `details`, `winroom`). Le contrôle Godot
`--render-screens=build/renders --verify-screens-compare` sort en code 0 avec
tous les écrans comparés OK (écarts connus bornés acceptés). Le rapport porte
`tool`, `command`, `note`, `strict: true` et `godotDir: docs/renders/screens`.

Différences amplifiées disponibles pour chaque scène :
`docs/renders/compare/<scene>.diff.png`.

## 2.1 Garde-fou automatique

`python tools/check_visual_guard.py` (appelé par `tools/verify_all.sh`) échoue
si :

- le rapport `docs/renders/compare/report.json` manque ou dépasse l'âge maximal
  (24 h par défaut, option `--max-age-hours`) ;
- `ok` ou `rawOk` n'est pas vrai globalement ou pour une scène ;
- un écart dépasse les seuils sans être déclaré dans `knownDifferences`, ou un
  écart connu dépasse ses plafonds `maxMeanAbs` / `maxPctOver16`, ou ses
  plafonds publiés diffèrent de `Data/render_screens.json` ;
- les métriques publiées diffèrent de leur recalcul depuis `reference` et
  `rendered` (le garde-fou ne fait pas confiance au JSON seul) ;
- la référence d'un écart connu est identique au rendu généré (il faut
  restaurer une vraie référence) ;
- une scène de `Data/render_screens.json` manque, ou une scène inconnue
  apparaît, ou un chemin `reference`/`rendered` manque ou est plus récent que
  le rapport ;
- une zone ignorée apparaît hors des quatre scènes portrait connues
  (`hangar`, `mapScene`, `shop` et `level1`) ou son rectangle ne correspond pas
  aux zones connues ;
- la surface cumulée ignorée d'une scène dépasse **5 %** de l'image (environ
  4 % dans l'ancien jeu viewer).

Le rapport strict courant compare l'image entière : aucune zone n'est ignorée
(`0` zone), et le garde-fou passe. La commande
`python tools/check_visual_guard.py --self-test` (appelée par
`tools/verify_all.sh`) rejoue quatre tests négatifs :
hangar au-delà de ses plafonds, mainMenu hors seuil sans écart déclaré,
métriques falsifiées par rapport au recalcul des images, et référence
`mainMenu` copiée sur le rendu. Les tests négatifs historiques du garde-fou
(rapport absent, périmé, `rawOk` faux, zone interdite) ont été vérifiés le
15 décembre 2026 : code de sortie 1 dans les quatre cas. La comparaison Python
refuse de même un écart connu au-delà de son plafond
(`knownDifferenceExceeded`).

## 3. Captures applicatives réelles

Les routes Windows finales ont été capturées dans [`captures/`](captures/) :

- `windows-standalone-090.png` : hangar depuis un dossier vide, profil neuf ;
- `windows-hangar-090.png` : hangar avec le profil de validation ;
- `windows-game-090.png` : partie réelle au niveau 0 ;
- `windows-map-090.png` : carte ;
- `windows-shop-090.png` : boutique ;
- `windows-settings-090.png` : réglages ;
- `windows-fullscreen-090.png` : plein écran 1920 × 1080 ;
- `windows-800x600-090.png` et `windows-1920x1080-090.png` : résolutions ;
- `windows-valid-save-090.png` et `windows-corrupt-save-090.png` : sauvegarde.

Ces captures ont été inspectées visuellement : le hangar, la carte, la
boutique, les réglages et le jeu sont dessinés et non vides, avec les éléments
d'interface attendus. Elles ne constituent pas un pixel-diff : l'état du
profil, les modules installés, le niveau et les textes dynamiques diffèrent
légitimement des références de routes.

La capture mobile `docs/renders/responsive/mobile/shop-inventory-35.png`
(1600 × 720, 35 modules) vérifie la dernière page de l'inventaire : 23 modules
visibles, dernière rangée à trois cases remplies, flèches `<` active et `>`
inactive sous la grille, et aide « Drag a module to SELL » lisible. Elle a
révélé que `scenes/shop.tscn` gardait les flèches à y=286 (recouvrement de la
dernière rangée) ; la scène est maintenant alignée sur `Data/ui/shop.json`
(y=318) et un test de `--verify-progress` contrôle cet alignement ainsi que la
position des flèches sous la grille. La capture vérifie aussi que l'inventaire
mobile est collé à gauche, que la boutique ne suit plus de gouttière et que le
panneau d'information laisse un écart avec VENDRE ; l'icône blanche du décor
`trash` est masquée sans masquer son cadre rouge.

## 4. Animations, transitions et effets

Aucune séquence vidéo de l'APK original n'a été fournie. Les comparaisons
suivantes restent donc **non vérifiables** :

- durée et cadence des animations de vaisseau, aliens, boss et explosions ;
- transitions de scène et temps de fondu ;
- effets de glow, flashs, faisceaux et rayons ;
- animations de l'interface (survol, sélection, récompenses) ;
- positions exactes des particules et des modules générés au runtime.

Les assets et les rendus statiques sont présents, mais une image fixe ne
remplace pas une comparaison temporelle. Les rapports existants
`docs/renders/game/comparison-report.json` et
`docs/renders/enemies/comparison-report.json` indiquent explicitement
`comparableToGameplayVideo = false`.

## 5. Conclusion visuelle

La reproduction **statique** des routes est stable : les écarts intentionnels
sont bornés et publiés, et le garde-fou automatique rejette tout dépassement.
Cette mesure prouve l'absence de régression entre deux rendus, pas la fidélité
au jeu d'origine ; les anciens jeux `viewer/` et `godot/` restent la référence
de design. La fidélité **dynamique** et les animations ne sont pas démontrées.


