# Documentation technique — Galaxy Siege 3

Version `0.10.0-step10`, Godot 4.7.2.stable — documentation mise à jour le
15 décembre 2026.

## 1. Architecture

Le projet est une reconstruction Godot 4 d'un jeu Adobe AIR/Flash. Le SWF
n'est pas chargé à l'exécution : les données, sprites, sons et polices ont été
extraits puis réimportés.

```
project.godot
Data/                         données extraites (12 JSON) + render_screens.json
assets/
  audio/                      65 MP3
  sprites/decompiled/         766 PNG
  fonts/                      police Days One (OFL, accents)
scenes/                       scènes Godot (jeu et menus)
scripts/
  autoload/                   App, DataStore, Audio, Router
  menu/                       mainMenu, trophées, winroom
  ship/                       vaisseau, modules, catalogue, sauvegarde
  hangar/                     écran et rendu du hangar
  progression/                profil, carte, boutique, tests
  game/                       combat, armes, ennemis, boss, HUD
  audio/                      catalogue et gestion audio
  generators/                 génération procédurale de vaisseau/ennemis
  audit/                      outil d'audit des 128 niveaux
  settings/                   réglages
  ui/                         cadrage partagé des écrans
tools/                        extraction, rendus, comparaisons, exports
docs/                         documentation et rapports de validation
```

### Autoloads

| Autoload | Rôle |
| --- | --- |
| `App` | chemins, options CLI, chargement d'images/textures, version |
| `DataStore` | chargement et validation des 12 fichiers JSON, puis fusion des overlays `texts_fr.json` et `ui_texts.json` |
| `Localizer` | langue active EN/FR/RU, écran `language_select` au premier lancement (`select_language`), détection de la locale système par défaut, fichier `user://galaxy_siege_locale.json` |
| `Audio` | bus musique/SFX, catalogue, transitions |
| `Router` | route → `PackedScene`, transitions, historique borné à 32 |
| `UxState` | état UX persistant (tutoriel du hangar et modules déjà vus dans la boutique, `shop_seen`), fichier `user://galaxy_siege_ux.json` |

### Écrans routés

`loading` (vidéo de chargement), `language_select` (choix de langue au premier
lancement, avant l'accueil), `main_menu`, `hangar`, `map`, `shop`,
`settings`, `game`, `trophies`, `winroom`, `craft`, `details`
et `records`. `modules` est un laboratoire
d'inspection ; `viewer`, `render` et `generators` servent aux outils.
L'écran `details` utilise un décor HD reconstruit (nébuleuse, grille et
planètes HD) au lieu de la scène SWF d'origine. La nébuleuse suit la graine
du niveau, comme `PlanetDetails.onShow` → `bg.seed(SEED)` : le fond n'est plus
fixe, et deux graines différentes peuvent choisir deux nébuleuses
différentes. Le bouton info de la carte
l'ouvre sur la planète sélectionnée : nom généré, niveau de danger, vidéo
archivée, types d'ennemis présents (corps généré en palette d'archive, PV,
dégâts, rôle), pilotes et ingénieurs ; les compteurs à zéro sont masqués
comme les emplacements `aust` / `enginer` d'origine. Le grand corps est dessiné avec toutes
ses paires de bras : chaque paire reprend la chaîne complète `enemyHand_1..4`
de `Data/objects.json` (cou 42, main 40 avec la frame tirée par
`Galaxy.recreateTextures`, racine orbitale de rayon 20, échelle de la paire,
reflet `AlienPart.reflect`, transformations `MDisplayObject.recalcGlobals`),
les bras derrière le corps dans l'ordre des enfants d'`alien_B`.
`--verify-screens` contrôle le corps de chaque ligne (échelle associée à la
taille d'apparence 2/3/4, emprise réelle corps + bras bornée à la hauteur de
ligne pour ne pas chevaucher la ligne suivante) et compare les dessins des
bras du grand alien au gabarit brut et aux tirages AS3 au niveau 30, plus un
rendu synthétique des quatre variantes (plusieurs paires, `enemyHand_1` en
profondeur 3). Le contrôle multilingue de `--verify-screens` dessine tous les écrans localisés
(accueil, sélection de langue, hangar, carte, fiche, boutique, atelier, records,
trophées, réglages, victoire, HUD, Faille, portail, pause, tutoriel) par leur
vrai `_draw()` (victoire comprise via `GameUI._draw()`) et mesure la pause sur
ses vrais contrôles Godot (`Label`, `Button`, `PanelContainer`, tailles
minimales combinées) et vérifie le bouton pause du HUD, avec les textes réels EN/FR/RU de `Data/ui_texts.json`
(271 clés par langue), sur un canevas strict : largeur de texte non bornée
refusée, texte hors cadre ou tronqué refusé, collision de glyphes refusée, sans
seuil élargi ni locale ignorée. Il exige aussi que chaque écran diffère de
l'anglais en FR et RU et que les 271 clés soient couvertes dans chaque
langue, avec une recherche bornée par mots : textes émis par les scénarios
d'écran, et pour les six libellés d'aide ou de repli non affichés aujourd'hui
(`UI_SHOP_RELEASE_ON_SELL`, `UI_SHOP_EQUIPPED`, `UI_SHOP_DRAG_MODULE`,
`UI_SHOP_DROP_TO_BUY`, `UI_SHOP_PREMIUM_UNAVAILABLE_SHORT`,
`UI_SHOP_ERR_INVALID_SHIP`), dessin via leurs helpers réels
(`ShopSkin.draw_inventory_hint`, `ShopOverlay._drop_hint`,
`ShopSkin.draw_hint`). Le contrôle des cartes de la boutique vérifie aussi que
chaque carte visible dessine l'aperçu de son module à l'intérieur de la
vignette : `ShopSkin.paint_shop` transmet le peintre d'art à `paint_card`,
qui centre l'aperçu sous la pastille de niveau et au-dessus du nom.

Les planètes de la carte et de la fiche (`Pic_mapStar`) viennent d'un
ré-export 8× du SWF (`assets/sprites/hd/`). Les planètes de fond
(`Space_p1/p2/p3`, textures 28/29/30) sont redessinées par
`tools/build_background_planets.py` à partir d'une même base (bandes, nuages,
éclairage) déclinée en 3 palettes et variations (anneau doré, tempête, calotte
polaire, rotation), avec les mêmes tailles logiques ; `GameView` les dessine
avec leur couleur naturelle (alpha 0,70 à 0,84) sans l'ancienne teinte
aléatoire. Les apparences d'aliens affichées
en jeu sont composées à 5× (`TextureGenerator.ALIEN_APPEARANCE_SCALE`) :
corps HD et pièces (épines, yeux, mâchoires) redimensionnés nativement, puis
dessinés à leur empreinte logique. Cela couvre 1080p, 1440p et 4K sans
agrandir les sources (surplus d'environ 1,05 à 1,11×). La composition 8×
(`TextureGenerator.HD_ALIEN_SCALE`) reste réservée aux contrôles HD
(`--verify-generators`) ; le laboratoire des générateurs compose à 1×.

Les grands fonds fournis (accueil, hangar/portail Faille) sont rééchantillonnés
en 3× par `tools/upscale_hd_backdrops.py` (Lanczos + accentuation légère) :
`assets/sprites/hd/fonddujeu_hd.webp` (4128 × 2304) et
`backgroundhangar_hd.webp` (4032 × 2268), plus larges que le 4K. Ils sont
choisis dès que le stage dépasse 1,5×, avec mipmaps générées par
`App.load_mipmapped_texture()` ; la référence visuelle 820 × 480 garde les
sources d'origine. La vidéo de chargement est transcodée en 1920 × 1080
(Lanczos + accentuation) à partir de la copie 720p fournie ; la nébuleuse de
la fiche de planète garde les sources 4096 px sur bureau
(`DetailsBackdrop.NEBULA_SOURCE_MAX`, 2048 px sur mobile) et n'en garde qu'une
en cache (`NEBULA_CACHE_LIMIT = 1`). Le cache des fonds mipmappés est lui aussi
borné à une entrée (`App._mipmapped_cache`), car un seul décor est affiché à
la fois. Le fond de la winroom `BG_theend` (195) est ré-exporté en 5×
(4084 × 2425) pour couvrir le 4K.

La passe `tools/build_hd_sprites.py` ré-exporte le reste du SWF en HD
(153 textures, `assets/sprites/hd/manifest-sprites.json`) ; elle appelle
`tools/smooth_terrain_tiles.py` pour lisser les bords des quatre atlas de
terrain `Tiles_s1..s4`. `HangarAssets.texture()`
sert d'abord cette version ; `HangarAssets.display_size()` renvoie l'empreinte
logique de la frame pour que les écrans gardent leurs coordonnées d'origine.

Les tourelles sans PNG fourni (Riffle 6-20, ALIENGUN 6-10, Laser 11-20,
Plasma 1-10, Arme artisanale 1-38) suivent la même règle :
`TextureGenerator.generate_gun()` compose le corps et les détails à 8×
(`HD_GUN_SCALE`), puis la texture est dessinée à 64 px. Les pièces `_ship_detail_s` et `_alien_details1` sont ré-exportées par
`tools/build_hd_enemy_assets.py`.

Les roquettes (type 30) ont leur PNG HD aux niveaux 1 à 10
(`assets/sprites/roquette_niveau1.png` à `roquette_niveau10.png`), chargé par
`HangarAssets.rocket_art()` ; les niveaux 11 à 20 réutilisent le niveau 10,
comme les dix trames de l'original. Le boîtier `module_roquette` suit le
niveau : `roquette_base.png` au niveau 1, `roquette_base2.png` à
`roquette_base10.png` aux niveaux 2 à 10 (même silhouette de pince que le
niveau 1, liseré vert aux niveaux 2 à 9, liseré or au niveau 10, sans plaques
ni évents), niveau 10 réutilisé au-delà, chargé par
`HangarAssets.rocket_base_art(level)`. La roquette chargée sur le module est
réduite à 30 px de long (30 × 8 à 30 × 9) dans un boîtier de 32 × 30 px
(10 px de marge de chaque côté), soit 30/32 de sa longueur : elle reste bien
visible entre les pinces sans les dépasser (l'original utilisait 20/24,
`Module_rock` 20 px sur `ModuleT_rocket` 24 px). La flamme des niveaux 2 à 10
est un calque HD séparé
(`assets/sprites/roquette_flamme.png`), dessiné derrière le projectile par
`GameView` et ancré sur la tuyère réelle (`rocket_tail_anchor()`) ; le niveau
1 fourni n'en a pas.

La couleur du tir suit celle de la tourelle (`GameShipModule.shot_frame_for`) :
Laser 1-5 rouge (trame 0 de `Bullet_1`), Laser 6-20 bleu (feu de bouche bleu
et faisceau cyan/bleu), Riffle rouge-orangé (trame 0), ALIENGUN rouge
(trame 0), Plasma vert (trame 5) et arme artisanale violette (trame 2). Le feu
de bouche garde la même famille (trame 0 rouge-orangé, trame 1 bleu).

Le démarrage normal lit la vidéo de chargement (`assets/video/loading.ogv`,
convertie du `loading.mp4` fourni car Godot 4.7 ne lit que Theora/Ogg) pendant
**2 secondes** (`LoadingScreen.LOADING_DURATION_SECONDS`), puis ouvre
`main_menu` automatiquement, sans action utilisateur. Le nom du jeu
« Galaxy Siege: Reborn » apparaît en fondu au milieu de l'écran (label TTF,
alpha 0 → 1 entre 0,15 et 0,90 s) et le son de la vidéo s'éteint sur les
0,25 dernières secondes. La durée de 2 s est la seule condition de sortie
automatique : le signal `finished`, reçu trop tôt ou absent, ne bloque ni ne
raccourcit l'écran. Un clic, un appui tactile, une touche, un bouton de joypad
ou Retour permet seulement de passer plus tôt, après 0,35 s. Conversion
reproductible :
`ffmpeg -i S:/loading.mp4 -map 0:v:0 -map 0:a:0 -c:v libtheora -q:v 6 -c:a libvorbis -q:a 5 -ar 48000 assets/video/loading.ogv`,
puis rééchantillonnage HD 1920 × 1080 depuis la copie 720p :
`ffmpeg -i assets/video/loading.ogv -t 10 -vf "scale=1920:1080:flags=lanczos,unsharp=5:5:0.6:5:5:0.0" -c:v libtheora -q:v 8 -r 24 -c:a copy /tmp/loading_hd.ogv`,
puis remplacer `assets/video/loading.ogv` par le fichier produit.
Le splash Godot est désactivé (`boot_splash/show_image=false`, presets Android
`disable_godot_boot_splash=true`). `--loading`, `--hangar`, `--main-menu`,
`--trophies`, `--winroom`, `--map`, `--shop`, `--settings`, `--details`,
`--records`, `--game` et `--craft` permettent de cibler un écran.

La refonte UX ajoute le tutoriel guidé du hangar (7 ou 8 étapes), les
infobulles et les badges d'action. La pastille jaune de la boutique ne signale
que les modules débloqués non encore vus et abordables : quitter la boutique
marque les modules débloqués comme vus (`UxState.shop_seen`), et un achat marque
les niveaux inférieurs ou égaux du même type, comme `ShopItem.alertNeed` et
`hideNewHelp` dans l'original. Le hangar reste le centre de commandement :
Continuer y mène directement (ou le jeu si une récompense attend). Les textes
vivent dans `Data/ux_texts.json` (101 clés EN/FR/RU) et l'état du tutoriel dans
l'autoload `UxState`. Au premier lancement sans préférence enregistrée,
l'écran `language_select` s'affiche avant l'accueil et propose FR/EN/RU (la
locale du système sert de choix par défaut) ; le choix est persisté et le
tutoriel comme tout le jeu s'affichent ensuite dans cette langue. Le tutoriel
garde aussi un bouton langue EN/FR/RU qui change les textes immédiatement sans
quitter l'étape et persiste le choix. Les infobulles et badges s'affichent au survol ou en jeu,
jamais en mode rendu : les captures de référence ne contiennent aucune infobulle
ni badge. Dans le hangar, les compteurs du haut (carburant, capacité,
modules/port, vaisseau, cristaux) sont agrandis et cliquables : un clic épingle
l'infobulle qui explique à quoi sert le compteur, un clic dans l'infobulle ou
ailleurs la referme sans traverser jusqu'à la grille, et le bouton `+` du
vaisseau garde l'amélioration. Les
écrans reprennent les coins vifs du design system : les panneaux, chips et
boutons du hangar et de la Faille, dont le bouton LANCER carré, n'ont aucun
bord arrondi ; le tutoriel modal piège le focus. À l'entrée du hangar, dès qu'un conteneur attend, un popup modal centré (`scripts/hangar/container_popup.gd`) recouvre tout l'écran et bloque clics, navigation et retour tant que le joueur ne l'a pas ouvert : la caisse tremble, le couvercle bascule, un faisceau et des étincelles jaillissent, puis la récompense s'affiche. Un refus (port complet, aucune amélioration) propose PLUS TARD pour ne pas bloquer le joueur ; le popup n'apparaît jamais en mode rendu. Captures avant/après :
`docs/renders/ux/` (menu et hangar avant, tutoriel avec bouton langue et
infobulles du hangar après). En jeu, le compteur de cristaux, la jauge de carburant, le bouton rouge
d'extraction et le panneau de fin (campagne et Faille) sont aussi dessinés en
vectoriel à coins vifs : panneaux rectangulaires à bordure et accents de coins,
icônes polygonales, textes aux mêmes positions. Les informations affichées
(ratio de carburant et alerte rouge, icône et nombre de cristaux, action
d'extraction ou de retour, titre, secteur, temps, statistiques, récompenses,
erreurs et boutons) restent identiques ; les captures `docs/renders/game/` et
`docs/renders/responsive/*/game.png` sont régénérées.

Les écrans boutique, atelier, records, trophées, winroom, carte et détails
appliquent la même règle à leurs boutons et panneaux d'origine :
`tools/square_ui_corners.py` (PIL/numpy) remplit les coins arrondis ou
chanfreinés des textures HD (`assets/sprites/hd`, `assets/sprites/hd_buttons`)
par un joint en onglet depuis les bords, redessine le bouton lecture/flèche en
carré jaune brillant et met à jour les manifestes (`sha256`, `outputSize`).
Pour les panneaux à contour noir (`UI_descriptinPanel`, `GA_storagePanel`), le
joint en onglet est masqué par le contour extérieur noir/gris érodé de 2 px :
les barres du panneau de stock deviennent des rectangles à coins vifs, et le
panneau de description garde ses arcs jaunes, sa fenêtre de portrait et son
hublot intacts. Les portraits des fiches, le remplissage intérieur des
panneaux et l'ombre basse de `Pic_panel` sont carrés aussi. Dans records, le nœud `waiter` du SWF (huit copies du bouton tournées à 45°)
et les deux boutons verts inertes de l'animation 3 sont masqués ; le bouton
lecture dessiné par l'overlay est supprimé, la croix `close` (animation 4,
frame 3) est câblée sur `back_requested` et le bouton RETOUR est encadré
(72 × 52, texte 12 px). Les références
conservées gardent leurs coins arrondis : ces écrans, le menu principal et le
HUD `level1` sont des écarts connus bornés de la comparaison visuelle quand ils
dépassent les seuils (`maxMeanAbs` et `maxPctOver16` dans `knownDifferences` de `Data/render_screens.json`).

La navigation clavier et joypad couvre le menu principal et l'écran de jeu :

- **Menu principal** : un cadre carré à coins vifs suit la souris et sert
  aussi de focus ; l'infobulle ne s'affiche qu'au survol du pointeur. Hors
  `renderMode`, rien n'est sélectionné ni affiché à l'ouverture : le premier
  appui (flèche, validation ou stick) choisit `continue`. Les flèches, la croix
  ou le stick gauche déplacent la sélection sur les rectangles courants
  (`continue`, `trophies`, `settings`, `records`) ; les voisins
  presque alignés sont écartés pour garder une direction lisible. Le choix de
  langue EN/FR/RU se fait sur `language_select` au premier lancement, dans les
  réglages et dans le tutoriel. Tous les écrans (accueil, langue, hangar, carte,
  fiche, boutique, atelier, records, trophées, réglages, victoire, Faille,
  portail, pause, tutoriel, `winroom`) se pilotent au clavier (flèches, Tab et
  Maj+Tab), à la manette (croix, stick, A/B, gâchettes), à la souris et au
  tactile avec un focus visible ; `--verify-screens` couvre cette sélection.
  Entrée (y
  compris pavé numérique), Espace ou A activent le bouton sélectionné. Le
  stick ne délivre qu'un cran par poussée (déclenchement à 0,55, réarmement
  sous 0,30). Alt+Entrée et F11 ne sont pas consommés et gardent leur rôle de
  plein écran.
- **Écran de jeu** : en vol, les flèches et ZQSD/WASD pilotent le vaisseau ;
  la souris et le tactile gardent le pointeur et le joystick libre. À la fin de
  la partie (victoire, défaite ou fin de Faille), le panneau de fin reçoit le
  focus hors `renderMode`. Les flèches, la croix ou le stick gauche choisissent
  la carte de récompense (ou le bouton OK quand il n'y a pas deux cartes) ;
  Entrée (y compris pavé numérique), Espace ou A valident la sélection avec les
  mêmes effets que les boutons dessinés. B fait la même action qu'Échap : il
  reprend la pause, sinon quitte la partie (retour au hangar ; en Faille, le
  panneau de fin du butin s'affiche d'abord). À une victoire avec des cartes de
  récompense en attente, Échap/B ne quitte pas : le jeu demande de choisir une
  carte. Un mouvement de souris, un appui ou un glissement tactile efface le
  focus clavier et met à jour la surbrillance.

Hors mode `--headless`, `Router` lance une seule préparation en arrière-plan
dès que le premier écran s'affiche : `SceneView.prewarm_space_tints()` calcule
sur des threads d'image les deux fonds teintés `l1`/`l2` (textures 25 et 27),
et les résultats sont réutilisés par toutes les scènes. Aucune scène n'est
chargée en arrière-plan avec `ResourceLoader.load_threaded_request` : un
chargement encore actif retardait fortement une bascule synchrone demandée
entre-temps (plus de 600 ms mesurés).

### Licences et provenance

Le code de reconstruction est privé. Les ressources extraites des APK
commerciaux Galaxy Siege 3 et Galaxy Siege 2 (MyPlayYard) et de Space Arena
(HeroCraft) restent la propriété de leurs ayants droit : aucune licence n'est
accordée et aucune redistribution publique n'est autorisée. Le VFX Free Pack
de CodeManu est sous CC0 1.0 Universal (domaine public) ; la police Days One
est sous SIL Open Font License 1.1. Les notices complètes sont dans
`THIRD_PARTY_NOTICES.md`, `LICENSE` et `licenses/` à la racine. Les presets
d'export incluent `LICENSE`, `THIRD_PARTY_NOTICES.md`, `licenses/*` et
`assets/fonts/OFL-DaysOne.txt`.

## 2. Systèmes de jeu

- **Vaisseau** : `ShipController`, grille 9×5, modules orientables, carburant,
  cabines, collisions au sol et aux bords. Le châssis affiché sous les modules
  qui en utilisent un suit le **niveau global du vaisseau** (`ShipState.ship_level`, via
  `HangarAssets.module_layers(module, ship_level)` → châssis `baseniveau2..10`),
  et non le niveau propre du module : améliorer le vaisseau change toutes les
  bases installées sans monter ni rétrograder les modules eux-mêmes, et sans
  modifier leurs PV, leur prix ou leurs statistiques. Les cabines 0–3 et les
  modules à bouton 55–57 gardent leur art fixe. Une sauvegarde écrite
  par une version antérieure conserve les niveaux qu'elle contient ; seules
  les montées suivantes sont sans effet sur les modules.
  Les châssis (« bases de module ») sont générés par
  `tools/build_module_bases.py` : sources 1040×1000 au rapport exact 52:50,
  plaques carrées à coins vifs (90°, aucun arrondi ni cercle), bordure sombre
  épaisse et deux ou trois tons par élément. Niveaux 1 à 5 : bleu nuit et
  liserés orange ; 6 à 9 : acier et cyan, sans palier blanc (l'ancien palier
  blanc écrasait les modules) ; 10 : plaque sombre, armure or et cœur cyan.
  `basealien.png` (1024×1024) redessine la coque alien en carapace carrée à
  crocs osseux et yeux rouges. Tous les châssis, `base.png` compris, sont
  réduits à 156×150 (3× l'empreinte 52×50) avec mipmaps au chargement, puis
  dessinés à 52×50 (coque alien : 159×159, 53×53).
- **Modules/armes** : `ModuleCatalog`, `GameShipModule`, `GameGun`,
  `ProjectileSystem` ; neuf familles d'armes et 20 types de modules.
- **Terrain** : `TerrainGenerator` reproduit `MapGenerator.as` (Perlin, biais
  de bord, seuil 13, couloir central, autotile par bitmask 1/2/4/8 → 16
  variantes). L'atlas de tuiles affiché est l'un des quatre `Tiles_s1..s4`,
  tiré comme dans `Galaxy.recreateTextures` : `Random.g() / 117 % 4` sur le
  flux `seed + 1332`, index dans `[26, 31, 35, 43]`. Ce tirage est sur un
  flux distinct de celui du terrain, donc il ne change pas l'empreinte
  (`fingerprint()`) ni les rapports de rendu. `GeneratorPalettes.tileset_index`
  est la source unique, `TerrainGenerator.tileset_index` le stocke par niveau
  (exposé dans `summary()`), et `GameView._draw_terrain` dessine l'atlas
  correspondant. Les PNG HD de ces atlas sont rognés par l'export : les
  cadres sont découpés sur la grille logique 8 × 2 de 64 px × zoom. FFDec
  recadre chaque atlas sur son contenu : le bord de la feuille 512 × 128
  d'origine est décalé par rapport au PNG, d'une valeur propre à chaque
  tileset (`TERRAIN_ATLAS_CROPS`, y compris vers le haut ou le bas). `GameView`
  remet ce décalage dans le cadre source avant de couper hors du PNG, pour que
  chaque cadre de 64 px (case de 50 px + 7 px de débord) retombe pile sur sa
  case et que les tuiles à bosse s'alignent sur les tuiles carrées. Les bords
  de ces atlas sont lissés par `tools/smooth_terrain_tiles.py` (appelé aussi
  par `tools/build_hd_sprites.py`) : le masque alpha des 16 cadres est
  reconstruit avec un contour commun calé sur la grille de 50 px (bord ondulé
  périodique, coins arrondis, lobes des variantes 7/11/13/14 fondus dans le
  bord du mur), l'art d'origine est conservé et les zones ajoutées reçoivent
  la texture périodique du cadre plein ; les coins à 90° des raccords
  disparaissent, sans changer la grille, la collision ni `fingerprint()`. La Faille
  n'a pas de tirage : `Tiles_s1` y reste utilisé. Pour les marges latérales
  des écrans larges (paysage 20:9, 21:9), `TerrainGenerator.render_variant()`
  prolonge le terrain par des colonnes décoratives hors du monde
  (`SIDE_PAD` = 12 cases de chaque côté) : le bruit et l'autotile
  continuent, les colonnes de bord ne montrent plus de coupure et la grille
  jouable, la collision et `fingerprint()` restent inchangés. Dans la Faille,
  seul le sol de la rangée du bas se prolonge, sans mur latéral.
- **Variations de fonds et de bordures** : `GeneratorPalettes.ZONE_PALETTES`
  définit 8 ambiances, une par tranche de 16 niveaux (cyan, violet, émeraude,
  ambre, cramoisi, solaire, glace, royal). En jeu, `GameView` superpose deux
  nébuleuses teintées (la principale et une secondaire décalée de 3 dans la
  table des 10 images), une poussière d'étoiles déterministe, une bande de sol
  colorée et des tuiles de bordure teintées par ambiance et par case (mélange
  de deux couleurs de la palette et luminosité propre à la case), avec un
  liseré clair sur les côtés exposés du masque. L'atlas de terrain est converti
  en luminance neutre (cache par atlas) pour que la teinte donne une vraie
  couleur ; les tuiles pleines 0 et 15 ne reçoivent qu'une teinte discrète.
  Sur la carte, `MapSkin` dessine un fond de nébuleuses semi-transparent par
  secteur, avec fondu entre secteurs et voile de couleur, en parallaxe liée à
  `view_offset`. La grille, la collision, le rendu du terrain
  (`TerrainGenerator`) et son `fingerprint()` ne changent pas.
- **Animations de jeu et de carte** : en jeu, les animations suivent
  `state.time_frames`, ce qui garde les captures reproductibles. Sur la carte,
  l'overlay avance son horloge et redessine les effets à 24 images/s. En jeu : rubans d'aurore et étoiles filantes dans le fond,
  poussière d'étoiles en dérive, halos et éclats en orbite autour des
  ressources, braises derrière les réacteurs, étincelles de panne sur les
  modules abîmés, traînées des projectiles, éclats le long du fil du grappin,
  anneaux de pulsation du cœur et barre de boss animée, et voile d'alerte sur
  les bords (rouge pour la coque abîmée, ambre pour le carburant bas). Sur la
  carte : nébuleuses en dérive lente, étoiles qui scintillent, étoiles filantes
  périodiques, éclats d'énergie qui parcourent les liens, halo pulsant autour
  des planètes disponibles, éclats en orbite autour de la planète courante et
  coins de sélection qui respirent. Aucun de ces effets ne modifie la
  simulation, la grille, la collision ni `fingerprint()`.
- **Combat** : `GameController` orchestre état, vaisseau, ennemis, boss,
  collisions, ressources et récompenses. `EnvironmentController` garde chaque
  objet au sol entièrement dans l'espace libre : le butin lâché ou relâché
  est replacé hors des bordures rocheuses, son déplacement (lancé, tracté ou
  tenu par une pince) ne traverse jamais le terrain solide et les anciennes
  sauvegardes sont nettoyées au chargement. L'emprise réelle de chaque type
  (échelle de dessin, oscillation verticale et marge) vient de `ResourceNode`,
  source unique utilisée par le rendu, le placement et les tests.
- **Ennemis/vagues** : `EnemySystem`, `WaveManager`, `AlienSettings` ; trois
  tailles, espion, vagues et plafond. La population qui arme le verrou caméra
  de vague et les plafonds suit `Unit.enemies` de l'AS3 (aliens vivants et
  unités de la base éveillées, cœur compris) : `AlienSpy` n'y figure jamais
  et un espion vivant ne bloque donc plus la caméra après la vague.
- **Boss** : `BossController`, cœur `ObjectiveTarget`, parties, tourelles,
  œufs, faisceaux, rayons et bras. `AlienHeart.onDie` correspond à `_defeat()`.
  Le scénario « simulation du boss complet avec vaisseau mobile » de
  `--verify-enemies` garde toutes les parties et toutes les cibles enregistrées :
  le vaisseau entre par ses propres entrées dans la zone d'éveil, le laser
  acquiert seul la cible valide la plus proche et blesse les parties pendant
  que les tourelles, les œufs et les faisceaux ripostent.
  Les émetteurs des faisceaux oscillent lentement autour du cœur sous forme
  d'éventail bas (période ~177–199 frames, proche des timelines `lair_i_p*`),
  au lieu de tourner en continu ; la collision suit le segment visible
  `mount -> end` (290 px) : le faisceau blesse le premier module traversé
  (ou le bouclier qui l'arrête), avec `1 + niveau/3`, une recharge de
  36 frames (0,6 s) par faisceau et une recharge partagée par cible :
  plusieurs faisceaux superposés ne cumulent pas leurs dégâts sur la même
  frame, ce qui garde le jeu jouable.
- **Progression** : `ShipState`, `ProgressRules`, carte 128 niveaux, boutique,
  récompenses et trophées.
- **Sauvegarde** : JSON `user://galaxy_siege_ship.json`, écriture atomique
  `.tmp`, secours `.bak`, validation `gs3.ship/1`, réparation persistante et
  lecture **transactionnelle**.
- **Audio** : 65 sons catalogués, 18 musiques/47 effets, bus Music/SFX.
- **Menus** : `MainMenuScreen`, `TrophyScreen`, `WinRoomScreen` rendent le
  décor original via `SceneView` et ajoutent une couche interactive/
  description. `SceneView.set_hidden_paths()` masque un nœud par chemin
  hiérarchique lorsque deux nœuds partagent le même nom.
- **Cadrage** : `StageLayout.apply()` remplit toute la largeur de la fenêtre
  sur les formats proches du stage (16:9, fenêtre Windows maximisée) avec un
  étirement horizontal d'au plus 8 %, sans rogner le haut ni le bas. Sur
  mobile (Android/iOS), l'étirement est autorisé jusqu'à 60 % pour remplir
  toute la largeur des écrans 20:9 et 21:9 sans bandes noires. Les formats
  plus étroits (16:10, 4:3) conservent les proportions avec la largeur pleine
  et des bandes en haut et en bas ; l'ultra-large sur bureau revient aux
  proportions. Le hangar, l'écran de jeu (campagne et Faille), le portail
  Faille et tous les autres écrans (menus, carte, boutique, réglages,
  atelier, trophées, records, détails, victoire) utilisent
  `StageLayout.fit_extended()` : au-delà de 16:9 + 8 %, l'échelle reste
  uniforme et la largeur logique s'étend (1067 × 480 sur 20:9) au lieu
  d'étirer l'image ; le cadre de jeu 820 × 480 reste centré, le décor
  (nébuleuse, planètes, terrain, fonds et grilles) déborde dans les marges
  et le HUD ou les commandes s'ancrent aux bords réels du stage. Les
  overlays reçoivent `apply_stage_layout()` et les décors `SceneView`
  étendent leurs calques plein écran sans étirer les tuiles, avec des
  décalages ciblés (gouttière centrale ou bord droit).
- **HUD d'inventaire de la boutique mobile** : sur mobile/Android (y compris
  dans les tests de zone sûre), le panneau `defaultAcceptor` du décor est
  masqué et remplacé par un panneau cadré en surimpression, à l'intérieur de
  la zone sûre déjà repliée hors encoche et coins par `SafeAreaScreen`. En
  16:9 ou avec une grande encoche (< 968 px logiques), le panneau est compact
  (8 px de marge sur les quatre côtés, 4 × 6 cases de 40 px, au-dessus de la
  rangée basse). Au-delà de 968 px logiques (20:9), il s'agrandit : 12 px de
  marge, cases de 40 à 54 px selon la place, et la grille boutique et la
  rangée information + VENDRE sont centrées entre ce panneau et la croix.
  La vue boutique prend la largeur de la rangée information + VENDRE
  (657,4 px logiques) : les cartes passent de 62 à 74 px et la grille de 5 à
  6 colonnes (pas de 113,28 px, écart de 39,28 px), soit jusqu'à 18 cartes
  (3 rangées de 6) au lieu de 15 sans réduire les cartes ; la piste de
  défilement reste au bord droit de la vue. Ce gain ne s'applique qu'au
  format large 20:9 ; en 820 bureau/éditeur (référence visuelle 16:9) et en
  compact, le panneau du décor, les 5 colonnes (15 cartes) et les positions
  d'origine restent inchangés.
- **Netteté haute résolution** : `StageLayout.apply_in_rect()` et
  `fit_extended()` activent `oversampling_with_scale` sur chaque écran routé
  (glyphes et vecteurs rendus à l'échelle réelle). Le monde de la campagne et
  de la Faille suit l'échelle réelle du stage sans agrandissement, jusqu'en 4K
  (`WORLD_RENDER_SCALE_CAP = 5.0`). Les fonds 3× et la vidéo 1080p remplacés
  ci-dessus évitent les grands agrandissements flous.
- **Zones sûres Android du hangar** : en paysage, le fond et le décor restent
  plein écran ; le HUD, la grille et le vaisseau (l'overlay) sont placés par
  `StageLayout.fit_hangar()` dans la zone lue par
  `DisplayServer.get_display_safe_area()` (encoche, découpes), avec une garde
  latérale de 6 % pour les coins arrondis que Godot 4.7 ne rapporte pas. La
  zone est relue à chaque redimensionnement et toutes les 0,5 s sur Android
  (demi-tour à 180°). Bureau, headless et tablette 4:3 (stage en bandes)
  gardent leur cadrage ; le calcul vit dans `scripts/ui/android_safe_area.gd`.
- **Zones sûres Android des autres écrans** : `SafeAreaScreen` replie
  l'overlay interactif dans la zone sûre, puis recopie la même transformation
  (position, échelle, largeur logique) sur la vue de scène de base. Boutons,
  icônes et panneaux restent ainsi alignés sur leurs zones cliquables au lieu
  de rester sous l'encoche ; le fond de l'écran et le décor de `details`
  restent plein écran. Quand l'overlay est replié (position ou échelle non
  identité), `SafeAreaScreen` ajoute derrière la vue de base une copie
  `SceneView` en mode `background_only` (couleur de fond et calques plein
  stage seulement) pour remplir les bandes latérales avec le décor de la
  scène ; cette copie est supprimée sinon. Les tests 20:9 et zone sûre simulée
  couvrent tous les écrans routés dans `scripts/menu/menu_tests.gd` ; en
  boutique avec encoche, un glissement tactile d'une case de l'inventaire
  cadré vers VENDRE vérifie la vente et la transformation repliée, en 20:9
  (HUD large, overlay à l'échelle 1) et en 16:9 (HUD compact, overlay réduit
  et centré, grille à 5 colonnes).
- **Lisibilité du hangar** : un voile sombre (`HangarScreen.BACKGROUND_SHADE`,
  posé entre le décor et l'overlay) assombrit la nébuleuse fournie sans
  changer le vaisseau ni le HUD. La portée du module sélectionné est dessinée
  par `HangarOverlay` : disque translucide, halo et anneau épais ; la fiche
  affiche `PORTÉE` en accent. Dans le stock, chaque module porte une pastille
  translucide avec son niveau (`HangarOverlay.STORE_LEVEL_BADGE_*`), peinte
  au-dessus du cadre de sélection ; elle reste dans la case du module et
  réduit avec l'art quand les rangées se resserrent. L'entrée de la Faille
  est une carte or (`HangarOverlay.FARM_RECT`, 96 × 56 px) plus haute que les
  chips de ressources agrandies (40 px), avec une icône de faille dédiée (`rift`),
  le titre `FAILLE`, le sous-titre `HORS CAMPAGNE` et un halo pulsé ; en
  cadrage large elle reste ancrée à gauche avec le stock pour ne pas réduire
  la grille. Le bouton `MODULES` du hangar a été retiré : la route `modules`
  reste un laboratoire d'inspection accessible par `--module-lab`. L'atelier
  aligne le châssis de chaque module sur le niveau global du vaisseau (profil
  sauvegardé, niveau 1 sans profil et en rendu), comme le hangar et la partie.

### Trophées

`ShipState.ACHIEVEMENT_TARGETS` reprend `Data/scenes.json` :

| Nom | Cible | Déclencheur reconstruit |
| --- | ---: | --- |
| `KILL3BOSS` | 3 | victoire de niveau, le cœur étant l'objectif de chaque niveau |
| `SAVE20` | 10 | dixième ressource `res_aust`/`res_enginer` sauvetage |
| `BUILD45` | 1 | port étendu à 45 |
| `UPGRADE20` | 1 | module de niveau 20 accordé |
| `WINNER` | 1 | ouverture de `winroom` |

Le profil persiste `achievements` (booléens) et `achievementCounts`
(compteurs). Une fois validé, un trophée est figé à sa cible.

## 3. Données et pipeline

Les JSON de `Data/` sont la source de vérité :

`manifest`, `class_registry`, `scenes`, `objects`, `textures`, `symbols`,
`sounds`, `fonts`, `texts`, `modules`, `enemies`, `levels`.

`render_screens.json` s'y ajoute : ce n'est pas une donnée de jeu, seulement la
table scène -> route des rendus (§4).

`--verify-data` contrôle **12 fichiers, 205 textures, 65 sons, 0 référence non
résolue**. Avertissements connus : 402 entrées `HISTORY:*`, 3 textures sans
sprite et 1 animation sans sprite.

### Bordures de décor : une seule source HD

Les quatre bordures de décor viennent du SWF, comme le reste de l’art : les
symboles `Space_StarB` (animation 25), `Space_StarF` (27), `Pic_grid` (94) et
`Pic_mapLine` (95) sont ré-exportés en HD dans `assets/sprites/hd/` par
`tools/build_hd_sprites.py` (zoom 2x à 8x selon la source). C’est l’unique
producteur de ces textures. `HangarAssets.hd_sprite_texture()` est leur seul
propriétaire (la carte y accède via l’accès générique `HangarAssets.texture()`) :
`SceneView` dessine `l1`, `l2` et `grid` à leur taille logique d’origine
(256 × 256, 64 × 64), et `MapOverlay` dessine la ligne des liens.
`tools/build_hd_sprites.py` applique à `Space_StarF` (texture 27) un fondu
périodique (`make_seamless`) : demi-tuile décalée puis fondu progressif sur
6 % autour du raccord, horizontalement puis verticalement, en RGBA
prémultiplié, pour que `l2` se raccorde sans couture ; le manifeste HD marque
ce record `seamless`. `SceneView` découpe chaque tuile `MFillSprite` au cadre
(`_clipped_tile_region`, `_tile_regions`) : la dernière tuile partielle garde
sa taille de motif et seule sa partie visible est dessinée, avec ou sans
décalage de parallaxe, sans débordement de `l1`, `l2` ni `Pic_grid`.

| frame HD | taille HD | usage |
| --- | --- | --- |
| `DefineSprite_626_Space_StarB_pic` | 1548 × 1548 | couche `l1` des décors |
| `DefineSprite_628_Space_StarF_pic` | 1745 × 1721 | couche `l2` des décors |
| `DefineSprite_547_Pic_grid` | 536 × 536 | grille de la carte |
| `DefineSprite_560_Pic_mapLine` | 464 × 16 | liens de la carte (`MapOverlay`) |

L’ancien générateur `scripts/generators/border_art.gd` et ses quatre PNG
(`space_star_b`, `space_star_f`, `map_grid`, `map_line`) sont supprimés : aucune
scène ne les dessinait, et ils formaient une seconde source pour les mêmes
textures. Les textures HD portent déjà le bleu d’origine. `SceneView` les
assombrit localement : facteur 0,6 sur le fond bleu de `l1` (texture 25) et
0,3 sur la nébuleuse de `l2` (texture 27). Le fond composé reste bleu sombre,
proche du (0, 0, 152) de la référence ; les cœurs blancs des étoiles restent
clairs, seuls leurs bords anti-aliasés suivent le fond, et l’alpha est
conservé. La `ColorMatrixFilter` d’origine, appliquée à ce bleu déjà présent,
le rendait violet : elle est retirée. `--verify-screens` charge la texture HD
de `l1` et contrôle le fond bleu, la nébuleuse assombrie, les étoiles et
l’alpha.

`--verify-generators` contrôle **93** (72 générateurs + 21 contrôles HD
aliens/armes). Cette suite ne vérifie pas les quatre bordures : leur rendu est
couvert par `--render-screens`.

`tools/sync_export_assets.py` copie les PNG et la police vers `assets/`, car
`apk-work/` est exclu des exports. `tools/convert_apk.py` et les générateurs
produisent les assets procéduraux. Les données sources ne sont pas supprimées.

## 4. Tests reproductibles

Depuis la racine, avec Git Bash :

```bash
# Godot 4.7.x dans le PATH, ou chemin complet vers le binaire console.
GODOT="${GODOT:-godot}"

"$GODOT" --headless --path . -- --verify-data
"$GODOT" --headless --path . -- --verify-ship
"$GODOT" --headless --path . -- --verify-hangar-ui
"$GODOT" --headless --path . -- --verify-game
"$GODOT" --headless --path . -- --verify-farm
"$GODOT" --headless --path . -- --verify-enemies
"$GODOT" --headless --path . -- --verify-audio
"$GODOT" --headless --path . -- --verify-generators
"$GODOT" --headless --path . -- --verify-progress
"$GODOT" --headless --path . -- --verify-screens
"$GODOT" --headless --path . -- --verify-ui-geometry
"$GODOT" --headless --path . -- --verify-modules
"$GODOT" --headless --path . -- --verify-map-nav
"$GODOT" --headless --path . -- --verify-crystal-return
"$GODOT" --headless --path . -- --verify-reward-recovery
"$GODOT" --headless --path . -- --audit-levels
```

Analyses d'équilibrage et de poids (reproductibles, sans modifier les ressources) :

```bash
python tools/balance_matrix.py      # docs/BALANCE-MATRIX.md, balance-matrix.csv/.json
python tools/asset_weight_report.py # docs/APP-WEIGHT-REPORT.md, asset-weight-report.json
```

L'étude des sections 2 à 5 du cahier des charges (rejouabilité, personnalisation,
IA, environnements) et les décisions de périmètre sont dans `docs/EXTENSION-ETUDE.md`.

Le checkup complet enchaîne les suites, l'audit des niveaux, les rendus puis
la comparaison :

```bash
bash tools/verify_all.sh
"$GODOT" --headless --path . -- --audit-levels
# Rendu publié + mesure dans docs/renders/compare/report.json
"$GODOT" --path . -- --render-screens=docs/renders/screens
python tools/compare_renders.py --strict --threshold-pct 0.2 \
  --note "Boutons du menu redessinés en panneaux sombres à coins vifs et icônes vectorielles, anciens boutons rouges masqués (18 décembre 2026)."
```

Résultat de référence (rapports du 19 décembre 2026) : toutes les suites
passent, 0 échec.

| suite | contrôles |
| --- | ---: |
| `--verify-ship` | 224 |
| `--verify-hangar-ui` | 417 |
| `--verify-game` | 1036 |
| `--verify-farm` | 163 |
| `--verify-progress` | 320 |
| `--verify-screens` | 543 |
| `--verify-ui-geometry` | 69 |
| `--verify-modules` | 51 |
| `--verify-map-nav` | 123 |
| `--verify-crystal-return` | 271 |
| `--verify-reward-recovery` | 64 |
| `--verify-user-path` | 133 |
| `--verify-audio` | 114 |
| `--verify-enemies` | 801 |
| `--verify-generators` | 93 |
| **Total** | **4 422** |

`--verify-data` passe aussi : voir §3. L'audit des niveaux passe **128/128**
(**1 408** contrôles). Les rapports des suites sont écrits dans
`build/reports/**/*-report.json` (dossier ignoré par Git ; `GS3_REPORT_DIR`
ou `--report-dir=` changent la racine pour Godot et pour `check_counters.py`,
`check_docs.py` et `validate_generators.py`) ; l'audit des niveaux reste dans
`docs/audit/levels.json`.

Deux rapports n'utilisent pas la clé `checks` :
`build/reports/hangar/verify-report.json` publie un compteur par `cases`, dont
la somme forme la ligne `--verify-ship` ; `build/reports/generators/verify-report.json`
publie `checked`. `python tools/check_counters.py` applique ces deux règles et
confronte les deux tableaux à ces rapports. Il vérifie aussi que les rapports
publiés `docs/renders/farm/verify-report.json` et
`docs/renders/screens/verify-report.json` correspondent aux rapports des suites
`farm` et `screens`.

Le `docs/renders/enemies/render-report.json` versionné est un correctif ciblé
de `boss-niveau127` appliqué à un rapport d'une passe antérieure : il ne
remplace pas un `--render-enemies` complet et n'entre dans aucun total.

La comparaison statique publiée est produite par `tools/compare_renders.py`
sur les rendus publiés de `--render-screens=docs/renders/screens` comparés aux
références `docs/renders/reference/` ; elle écrit
`docs/renders/compare/report.json`. Commande publiée :

```bash
"$GODOT" --path . -- --render-screens=docs/renders/screens
python tools/compare_renders.py --strict --threshold-pct 0.2 \
  --note "Boutons du menu redessinés en panneaux sombres à coins vifs et icônes vectorielles, anciens boutons rouges masqués (18 décembre 2026)."
```

Seuils du rapport : `meanAbs` <= 2,0 et `pctOver16` <= 0,2 %, sur l'image
entière (`strict: true`). `pctOver16` est le pourcentage de pixels dont au
moins un canal diffère de plus de 16/255. Le rapport porte sa provenance
(`tool`, `command`, `note`).

La table scène -> route vit dans `Data/render_screens.json` ; le rendu et la
comparaison lisent ce même fichier, donc renommer une route là met les deux à
jour. Le rendu refuse une route ou une scène qui ne suit pas `Router.ROUTES` :
la table ne peut pas décrire une route que le jeu n'ouvre pas. Le rendu de la
table écrit `build/renders/manifest.json` (et `docs/renders/screens/manifest.json`
pour les PNG versionnés) seulement après le dernier écran ; il y inscrit les
routes, les scènes et les références. Dans le dossier comparé, la comparaison
échoue si ce manifeste manque (relancer `--render-screens`) ou s'il diverge de
la table ; elle échoue aussi si la table omet une scène de `Data/scenes.json`
ou cite une scène absente.

Le rapport du 19 décembre 2026 donne **11/11 OK** (`report.ok = true`,
`rawOk = true`, aucune erreur) : 2 scènes passent sous les seuils et 9 écarts
connus sont documentés dans `knownDifferences` de `Data/render_screens.json`
(source unique lue par `tools/compare_renders.py` et
`scripts/menu/screens_renderer.gd`) et acceptés uniquement lorsqu'ils dépassent
les seuils tout en restant sous leurs plafonds `maxMeanAbs` / `maxPctOver16`
(publiés dans `knownDifferenceLimits`). Les neuf écarts connus bornés sont :
`hangar` (`meanAbs` 4,006 ; `pctOver16` 6,014 % ; plafonds 4,40 ; 6,50 %),
`mapScene` (16,735 ; 88,282 % ; 17,50 ; 90,00 %), `trophyRoom` (3,853 ; 8,275 % ;
4,20 ; 8,80 %), `shop` (9,362 ; 17,239 % ; 10,10 ; 18,20 %), `settings` (3,998 ;
10,080 % ; 4,40 ; 10,90 %), `craft` (4,153 ; 9,323 % ; 4,20 ; 9,70 %),
`level1` (45,102 ; 41,111 % ; 47,00 ; 43,00 %), `mainMenu` (4,228 ; 6,939 % ;
4,60 ; 7,60 %) et `recordsRoom` (11,383 ; 10,601 % ; 12,00 ; 11,00 %). Les
écrans `mapScene`, `trophyRoom`, `shop`, `settings`, `craft` et `level1` ont
aussi un écart connu depuis le 18 décembre 2026 parce que leurs décors de
scène SWF dessinaient les anciennes planètes de fond `Space_p1/p2/p3`,
remplacées par les planètes redessinées sur une base commune (3 palettes et
variations) ; leurs références gardent les anciennes planètes du SWF. Le
terrain de jeu est aussi lissé par `tools/smooth_terrain_tiles.py` (contours
continus, coins arrondis, lobes fondus dans le bord) : l'écart connu `level1`
et ses plafonds sont mis à jour, et sa référence garde les anciens bords à
coins à 90°. Les châssis de modules régénérés à coins vifs le 18 décembre 2026
(`tools/build_module_bases.py`) ajoutent un petit écart sur `hangar`, `shop`
et `level1` : leurs plafonds sont relevés en conséquence et leurs références
gardent les anciens châssis. Les captures fraîches du 19 décembre 2026
intègrent les animations d'arrière-plan (nébuleuses, étoiles filantes,
aurore, météores, poussière, braises) dont la phase varie selon l'instant de
capture, ainsi que le résumé chiffré du vaisseau ajouté au hangar et le bouton pause ajouté au HUD le 19 décembre 2026 : les écarts
et plafonds de `mapScene`, `trophyRoom`, `hangar`, `craft`, `shop` et `level1`
sont mis à jour dans `Data/render_screens.json` et le rapport de comparaison
régénéré le 19 décembre 2026. La
référence `mainMenu` restaurée est celle
d'avant la refonte à coins vifs et garde les anciens boutons rouges de la
scène, remplacés par les boutons sombres à icônes vectorielles le 18 décembre
2026, le bouton « Plus de jeux », retiré le même jour, et l'ancien vaisseau de
la scène, masqué car le fond en contient déjà un : elle n'est plus identique au
rendu généré.
Les autres écrans restent sous les seuils : `winroom` (0,438 ; 0,143 %) et
`details` (0,094 ; 0,119 %). `farm` et `modules` sont rendus sans
référence et non comparés. Le contrôle Godot
`--render-screens=build/renders --verify-screens-compare` sort en code 0 avec
tous les écrans comparés OK (écarts connus bornés acceptés). `python tools/compare_renders.py` avec ses
options par défaut sur les PNG versionnés `docs/renders/screens/` donnerait le
même résultat ; il est refusé tant que le rapport publié strict existe
(`--force` pour l'écraser), ce n'est donc pas la mesure publiée. Les anciens
jeux `docs/renders/viewer/` (captures du viewer HTML) et
`docs/renders/godot/` (rendus statiques du viewer) restent disponibles
localement pour la comparaison de design (le dossier `viewer/` n'est pas
versionné), avec `--references` et `--godot` explicites ; ils ne suivent pas
les routes et ne sont plus les valeurs par défaut. Les zones de portrait de
`hangar`, `mapScene`, `shop` et `level1` restent exclues pour l'ancien jeu
viewer ; avec `--strict`, l'image entière est comparée. La comparaison ne fait
pas partie des contrôles de suites listés ci-dessus.

Les cinq `Parse JSON failed` de `--verify-progress` sont des corruptions de
test attendues. Depuis le 15 décembre 2026, `--verify-game`, `--verify-audio`
et `--verify-enemies` libèrent leurs contrôleurs, effets et lectures audio :
leurs sorties ne signalent plus d'instance ObjectDB, de RID ni de ressource
restante. `--verify-progress` et `--verify-crystal-return` arrêtent aussi leur
audio ; l'audit des niveaux reste propre. Le contrôle visuel automatique est
assuré par `python tools/check_visual_guard.py` (fraîcheur, `ok`/`rawOk`, recalcul des
métriques depuis les PNG, plafonds des écarts connus, référence non identique
au rendu pour un écart connu, scènes et zones portrait). Son option
`--self-test`, appelée par `tools/verify_all.sh`, rejoue quatre tests négatifs
(plafond dépassé, écart non déclaré, métriques falsifiées, référence copiée
sur le rendu).

### 4.1 Binaire Godot et exécutable de test de secours

Les suites ci-dessus demandent un binaire Godot capable d'ouvrir le projet
(`--path .`). Le binaire éditeur
`tools/godot/Godot_v4.7.2-stable_win64_console.exe` le fait :

```bash
GODOT=tools/godot/Godot_v4.7.2-stable_win64_console.exe
"$GODOT" --headless --path . -- --verify-ship --verify-screens
"$GODOT" --path . -- --render-screens=docs/renders/screens
```

`tools/verify_all.sh` utilise ce binaire (`GODOT=... bash tools/verify_all.sh`).
Si seul un export Windows est disponible (sans binaire éditeur), `tools/pck/`
reconstruit un exécutable de test à partir de cet export :

```bash
# Nécessite un export Windows produit par l'éditeur (ex GalaxySiege3.exe).
node tools/pck/build_runner.mjs --exe GalaxySiege3.exe --out build/gs3-run.exe
build/gs3-run.exe --headless --quit-after 40
```

Le principe : `tools/pck/extract_pck.mjs` ouvre le PCK embarqué dans l'export,
`tools/pck/build_runner.mjs` retire les scripts compilés (`.gdc`) pour y
substituer les **sources** `scripts/**/*.gd` du dépôt, `tools/pck/pack_pck.mjs`
réemballe le tout au format v4 et le recolle à l'exécutable. Godot compile
alors les sources au démarrage, comme le fait l'éditeur. Tout ce qui est
produit ici est en lecture sur le dépôt et en écriture sous `build/`
(ignoré par git).

**Limites connues de ce runner** : les *assets* du PCK sont ceux que l'export a
choisi d'embarquer ; un asset ajouté au dépôt après l'export n'y est pas. De
plus, le `project.binary` de l'export ne connaît pas les autoloads ajoutés
depuis (`UxState`), ce qui provoque `Identifier "UxState" not declared` dans
`--verify-screens`. Le runner n'est donc pas la commande de référence pour les
suites : utiliser le binaire éditeur avec `--path .` (ci-dessus). Les rendus
`--render-screens` passent par le binaire éditeur.

### 4.2 Golden images : la seule protection visuelle

Les écrans sont dessinés par du code dans `_draw()` : dans l'éditeur, une scène
ouverte ne montre qu'un `Control` vide. Les suites headless (`--verify-*`)
vérifient la **structure** (nœuds, signaux, champs) — une régression
« bouton invisible » les traverse toutes sans bruit. Seule une comparaison de
pixels la capture :

```bash
# 1. Fige l'état courant comme référence (à ne faire qu'après contrôle visuel)
"$GODOT" --path . -- --render-screens=build/renders
# copier build/renders/<route>.png vers docs/renders/reference/<ref>.png

# 2. Vérifie que rien n'a bougé
"$GODOT" --path . -- --render-screens=build/renders --verify-screens-compare
```

- Chaque écran est rendu dans un `SubViewport` 820 × 480 (`scripts/menu/screens_renderer.gd`).
- Le seuil est de 0,2 % de pixels différents. Le rendu est **déterministe** :
  les RNG sont semés (`trophy_overlay.gd`, `notify.gd`) et chaque écran animé
  fige son horloge quand `renderMode` est vrai (`set_render_mode` dans le
  hangar, `_render_mode` dans la Faille et les trophées). Sans ce gel, les
  frames réelles qui précèdent `setup()` décalent la poussière des trophées et
  l'anneau de la Faille d'une exécution à l'autre. Le bruit de fond mesuré est
  inférieur à 0,01 %. Un bouton déplacé de 45 px fait échouer le test.
- `docs/renders/reference/` contient les références des onze écrans comparés
  (`mainMenu`, `settings`, `trophyRoom`, `hangar`, `mapScene`, `shop`, `craft`,
  `winroom`, `recordsRoom`, `details`, `level1` = écran de jeu). Elles ont été
  régénérées depuis le rendu déterministe après contrôle visuel le 15 décembre
  2026, avec les PNG `docs/renders/screens/`, qui leur sont identiques pour
  chaque scène comparée ; `details` a été rafraîchie le 18 décembre 2026 après
  le passage des apparences d'aliens à 5×. La référence `details` fige le décor HD actuel, les
  corps d'aliens, la nébuleuse seedée, les compteurs d'équipage filtrés et son
  bouton retour.
  `docs/renders/viewer/` (non versionné) conserve les captures du jeu d'origine, et
  `docs/renders/godot/` leurs rendus statiques : ces deux jeux servent de
  référence de *design*, pas de non-régression.
- Les modes de test et de rendu (`--verify-*`, `--render-*`, laboratoires,
  captures) forcent la langue `default` via `App.fixed_language` et
  `Localizer._ready()`, sans la persister. Les réglages audio par défaut
  (volumes à 1, activés) sont remis par `_reset_preview_state()` dans
  `screens_renderer.gd`. Les références ne dépendent donc ni de
  `user://galaxy_siege_locale.json` ni de `user://galaxy_siege_audio.json`.

**Rendus de jeu.** `--render-game` produit les 30 captures de partie dans
`docs/renders/game/` (délai maximal de 600 s), puis compare
chaque PNG à `docs/renders/game/baseline/` : 0,2 % de pixels différents au
plus, avec 16 niveaux de tolérance par canal. Une capture sans référence ou
une référence sans capture fait échouer la comparaison. Le lanceur supprime
`golden-report.json` au démarrage : un rapport présent vient donc de la passe
en cours. `--no-game-compare` désactive la comparaison. Le rendu doit rester
fenêtré : `--headless` n'émet pas `frame_post_draw` et la passe attend son
délai.

Pour refaire les références après un changement visuel voulu :

```bash
# 1. Régénère les 30 captures ; les anciennes références ne bloquent pas.
"$GODOT" --path . -- --render-game=docs/renders/game --no-game-compare

# 2. Contrôle visuel des PNG de docs/renders/game/, puis fige les captures
#    listées par le rapport (le dossier contient d'autres PNG, hors rapport).
for name in $(grep -o '"file": "[^"]*"' docs/renders/game/render-report.json \
    | cut -d'"' -f4); do
  cp "docs/renders/game/$name" docs/renders/game/baseline/
done

# 3. Relance la comparaison : elle doit donner 0 pixel d'écart.
"$GODOT" --path . -- --render-game=docs/renders/game
```

`golden-report.json` doit donner `"ok": true` et, sur les 30 captures,
`"changedPixels": 0` et `"diff": 0.0`. Un écart au-dessus du seuil sur une
seule capture fait échouer la passe (code de sortie 1) : la capture n'est pas
déterministe, ou une référence n'a pas été copiée. `baseline/` doit contenir
exactement les captures du rapport : supprimer la référence d'une capture
retirée. Versionner ensemble les captures, `baseline/` et le rapport. La
Les rendus forcent la langue `default` sans la persister : les captures ne
dépendent pas de `user://galaxy_siege_locale.json`.

### 4.3 Banc de performance de la Faille

`--bench-farm` monte un vrai écran de Faille, remplit le niveau et mesure le
rendu du combat, des impacts, des boucliers, des faisceaux et du boss. Il sert
à comparer une optimisation sur la même machine.

```bash
# Chemin local de l'éditeur ; adapter si Godot est dans le PATH.
GODOT="${GODOT:-C:/Users/valen/Downloads/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe}"

# Mesure de référence : 37 et 42 ennemis, 1920 x 1200.
"$GODOT" --path . --disable-vsync --audio-driver Dummy -- --bench-farm

# Une seule charge, avec un rapport JSON.
"$GODOT" --path . --disable-vsync --audio-driver Dummy -- \
  --bench-farm --bench-enemies=37 --bench-output=build/farm-bench.json

# Contrôle logique des compositions et des percentiles, sans GPU.
"$GODOT" --headless --path . -- --bench-farm-selftest
```

Le mode performance refuse `--headless` : la mesure porte sur le rendu réel,
pas sur la simulation. Il force aussi le vsync hors service, `Engine.max_fps =
0`, coupe le bus audio et demande la fenêtre indiquée. Le mode
`--bench-farm-selftest` ne rend rien : il vérifie seulement les fonctions de
calcul du banc.

| Option | Défaut | Rôle |
|---|---:|---|
| `--bench-enemies=37,42` | `37,42` | Charges à mesurer (1 à 120). |
| `--bench-seconds=5` | `5` | Durée du combat actif, en secondes de simulation. |
| `--bench-burst-seconds=4` | `4` | Durée des phases explosions, impacts, boucliers et faisceaux. |
| `--bench-boss-seconds=4` | `4` | Durée de la phase avec le boss de palier. |
| `--bench-warmup=2` | `2` | Échauffement avant chaque scénario. |
| `--bench-size=1920x1200` | `1920x1200` | Taille de la fenêtre de rendu. |
| `--bench-seed=12345` | `12345` | Graine de l'arène et des ennemis. |
| `--bench-output=chemin.json` | aucun | Écrit le rapport JSON complet. |

Le banc utilise le vaisseau de démonstration, arrête le directeur de vagues de
la Faille et garde une population fixe : PV très élevés, kamikazes désactivés,
positions recalées toutes les 60 frames de simulation (le boss de la dernière
phase garde sa propre trajectoire). Le vaisseau est aussi protégé pour que la
partie ne se termine pas pendant la mesure. La phase active
laisse le vrai combat se dérouler (tourelles, tirs ennemis, impacts). La phase
d'explosions ajoute N explosions toutes les 60 frames de simulation, avec
`GameEffect.create_enemy_explosion`, donc les mêmes feuilles VFX, la même
taille et la même durée que dans le jeu. Une salve dure 52 frames ; le pic
d'effets peut dépasser N à cause des impacts du combat en cours.

La phase d'impacts ajoute N impacts `GameEffect.create_hit` toutes les 12
frames, avec un tiers de `BigHit` et le reste de `SmallHit` : elle mesure le
rendu des impacts eux-mêmes, pas seulement les explosions. La phase de
boucliers lance 12 tirs ennemis toutes les 24 frames juste à l'extérieur des
champs 20/40 du vaisseau de démonstration ; les tirs entrent dans le disque,
sont bloqués et renvoyés par le vrai chemin `CollisionSystem.field_entry`,
puis l'arc `shield_f` est dessiné. La phase de faisceaux crée six faisceaux
laser de 360 px sur des propriétaires runtime indépendants : ils passent par
le même `GameProjectile`, le même `ProjectileSystem` et le même rendu
`GameView` qu'un laser chargé, sans ajouter de modules au vaisseau pour les
phases suivantes. Les trois phases utilisent `--bench-burst-seconds` ; les
faisceaux sont retirés avant le boss.

La dernière phase installe un boss de palier isolé avec
`FarmRun.debug_start_boss(10, 10)`. Le boss garde des PV très élevés et un
dégât de contact nul, mais ses attaques télégraphiées se résolvent vraiment.
La phase échoue si aucune attaque n'est résolue ou si le pic d'effets marqués
`source = "farm_boss"` dépasse `FarmRun.BOSS_VFX_BUDGET` (12). Après la
fenêtre normale, le banc sature volontairement le budget avec
`debug_saturate_boss_vfx` : il exige 12 effets vivants, puis encore 12 après
8 tentatives supplémentaires. Le rapport écrit `bossPatterns`, `bossAttacks`
(impacts résolus), `bossEffectsPeak`, `bossVfxPeak`, `bossVfxBudget`,
`bossSaturationPeak`, `bossSaturationAfter` et `budgetOk` dans l'objet `boss`
du scénario. Avec la durée par défaut de 4 s, seule la nova est jouée ;
`--bench-boss-seconds=8` ajoute le barrage.

Répartition : **37 = 22 petits + 9 moyens + 6 gros** (le maximum réel du plan
de la Faille) ; **42 = 25 petits + 10 moyens + 7 gros** (charge de stress
synthétique, au-delà du plan réel). Le banc ne change pas l'équilibrage.

Les vagues de la Faille sont sans boss, sauf toutes les **5 vagues** : le plan
ajoute alors un boss en tête (`BOSS_WAVE_INTERVAL`). Il alterne une nova
(rayon 150, 4 explosions) et un barrage de 3 cercles (rayon 64, 2 explosions
par cercle). Chaque cercle est annoncé par un remplissage progressif et un arc
pendant 54 frames (62 et 70 frames pour les deux cercles suivants du barrage) ;
les explosions texturées du boss sont plafonnées à 12 effets simultanés.

Référence mesurée le 10 décembre 2026 à 1920 x 1200, seed 12345, sur un GPU
Qualcomm Adreno X1-45 via D3D12 (GL Compatibility), avec le protocole par
défaut :

| Charge | Actif | Explosions | Impacts | Boucliers | Faisceaux | Boss |
|---|---:|---:|---:|---:|---:|---:|
| 37 ennemis | 69,1 FPS | 63,0 FPS | 48,5 FPS | 67,1 FPS | 51,4 FPS | 67,1 FPS |
| 42 ennemis | 68,3 FPS | 62,2 FPS | 46,4 FPS | 65,8 FPS | 51,0 FPS | 64,9 FPS |

Les p99 de cette passe vont de **15,5 à 25,8 ms** ; le maximum est mesuré
pendant les impacts à 42 ennemis. Les phases d'impacts et de faisceaux sont
des charges de stress volontairement plus lourdes que le combat normal : elles
passent sous 60 FPS, mais restent sous le seuil p99 de 33,3 ms. La charge à 42
ennemis est aussi au-delà du maximum réel du plan de la Faille. Une passe
courte ou une machine chargée peut donner des chiffres plus bas : comparer des
passes de même durée, sur la même machine.

Passe d'optimisation mesurée le 16 décembre 2026 sur NVIDIA GeForce RTX 4060
(GL Compatibility, 1920 x 1200), même protocole, deux passes : à 37 ennemis,
la phase active passe de 1,99 à 1,91–1,92 ms de moyenne (FPS médian 515 → 534)
et les boucliers de 2,17 à 2,08 ms ; à 42 ennemis, la phase active passe de
2,10 à 2,04 ms (FPS médian 493 → 501) et son p99 de 3,21 à 2,45–2,51 ms. Les
autres phases gagnent 1 à 3 % en moyenne ; le rendu de contrôle (`--render-game`)
reste identique au pixel près.

Passe HD mesurée le 18 décembre 2026 sur la même RTX 4060 (1920 x 1200,
42 ennemis, protocole par défaut) avec la Faille en monde natif : render
target 1920 x 1124 (plafond 5,0), p99 de 2,64 ms en actif, 3,24 ms en impacts
et 3,94 ms en faisceaux (maximum des phases), `ok = true`. Le plafond 1,6x
n'est donc plus nécessaire sur ce GPU ; refaire la mesure sur un appareil
mobile avant de conclure pour Android.

Le pic naturel du boss est de **4 VFX** (une nova) ; la saturation forcée du
banc atteint **12/12**, puis reste à 12 après 8 tentatives supplémentaires dans
les deux cas. Relancer le banc après ces modifications peut donner des valeurs
légèrement différentes.

Ces chiffres sont une référence, pas une garantie : ils varient avec le GPU,
le pilote, la température et les applications qui utilisent la carte. Garder
la fenêtre visible et refaire la mesure sur la même machine avant/après une
optimisation. Le champ `ok` du rapport valide que le scénario s'est terminé
avec la bonne population, les explosions attendues, les charges d'impacts, de
boucliers et de faisceaux, une phase boss dans le budget VFX et un p99
inférieur ou égal à **33,3 ms** pour chaque phase. Il ne valide pas la cible de
60 FPS, qui se lit dans `fpsMedian` et `fpsP99`.

Le seuil p99 est `P99_BUDGET_MS = 33,3 ms`, soit 30 FPS : il cible les 1 %
d'images les plus lentes, pas le bruit d'une frame à 60 FPS. Chaque objet de
phase contient `p99BudgetMs` et `p99Ok`; le rapport racine reprend
`p99BudgetMs`. Un dépassement invalide la phase et le scénario, avec le message
`p99 … ms > seuil 33.3 ms` dans `error`. Avec moins de 100 images, le p99 est
très proche du maximum : garder les durées par défaut pour comparer deux
passes.

Le JSON contient, pour chaque phase active, explosions, impacts, boucliers,
faisceaux et boss : nombre d'images, FPS moyen/médian/p99, latence
moyenne/médiane/p95/p99/max, nombre d'images au-dessus de 16,67 ms et pic
d'effets. Les phases d'effets ajoutent leurs compteurs : `impactBursts`,
`impactInstances`, `impactPeak`, `shieldBursts`, `shieldInstances`,
`shieldHits`, `shieldPeak`, `beamCount`, `beamPeak` et `beamFrames`. Les
tailles de fenêtre demandée et réelle sont aussi écrites, pour détecter un
écran qui refuse 1920 x 1200. Chaque scénario contient aussi l'échelle du
stage, la taille réelle du render target du monde et le plafond courant
(`stageScale`, `worldSize`, `worldScaleCap`).

Un intervalle d'image d'au moins 1 s est conservé dans `msMax`, compté dans
`freezeFrames` et invalide `ok` : un gel rend la mesure non comparable. Les
intervalles d'au moins 100 ms sont comptés dans `longFrames`.

Comme une partie normale et les suites `--verify-*`, la sortie peut signaler
des ressources ou des instances ObjectDB encore en vie (caches du projet). Ces
avertissements de fermeture ne changent ni le rapport ni le code de retour.

### 4.4 Alertes hors écran de la Faille

Dans la Faille, le HUD dessine des alertes de bord au-dessus du monde :
un ennemi vivant hors champ et un tir ennemi entrant hors champ sont comptés
par bord (haut, droite, bas, gauche). Chaque bord n'affiche qu'un bandeau
sombre, avec une flèche, un triangle rouge et le nombre d'ennemis, puis un
losange jaune et le nombre de tirs. Le bandeau indique donc immédiatement
d'où vient la menace sans ajouter une icône par unité.

Les positions évitent les panneaux de la Faille, la jauge de carburant, le
bouton rouge d'extraction et le joystick tactile. Le bord droit passe au-dessus ou sous la
jauge selon la hauteur moyenne des menaces. Les tirs alliés, les tirs qui
s'éloignent et les tirs réfléchis sont ignorés. Le modèle `farm_alerts.gd` est
testé par `--verify-farm` ; le banc de la Faille ajoute une sonde déterministe
(un ennemi au-dessus, un tir entrant à gauche), la rend pendant deux frames,
puis écrit `topEnemies`, `leftShots` et `ok` dans l'objet `alerts` du scénario.

### 4.5 Économie de l'extraction de la Faille

Le butin de base suit la règle existante : **100 %** à l'extraction, **50 %**
après une destruction ou un abandon. Le **bonus de risque** est séparé : il
n'est jamais inclus dans cette décote. Il est versé à **100 %** uniquement
quand `farm_extract()` termine la Faille ; une destruction ou un abandon le
perdent entièrement.

En jeu, l'extraction se déclenche avec le bouton rouge en bas à droite : un
premier clic arme la confirmation, un second extrait. Le bouton EXTRAIRE du
haut a été retiré ; Échap, B et le retour Android restent l'abandon. Le portail
de la Faille n'affiche plus les règles ni le panneau PRÉPARATION : il garde
les compteurs du haut (niveau du vaisseau, cristaux, record) et un résumé
réduit aux runs, au butin total et à la validation du vaisseau.

Le bonus monte à la fin de chaque vague sans dégât :

```
gain = floor((2 + min(vague, 30)) × (1 + 0,1 × min(série, 10)))
```

La série courante vaut donc jusqu'à ×2. La première touche remet la série et
le bonus à zéro et interdit le gain de la vague en cours ; les vagues suivantes
peuvent le reconstruire. Le HUD affiche `BONUS DE RISQUE +N · À SÉCURISER`, ou
l'invite `À GAGNER SANS DÉGÂT` quand il vaut zéro. Le panneau de fin indique si
ce bonus a été sécurisé ou perdu (`riskBonus`, `riskBonusLost`,
`riskBonusSecured` dans `farm_result`) ; le montant perdu sur la dernière
touche reste visible après une destruction.

**Carburant.** La Faille ne pose aucun dépôt de `res_f`. Avec le réservoir de
départ (5 unités), le vaisseau s'immobilisait après environ 13 secondes de
poussée continue : le mode infini devenait injouable. `setup_farm` active donc
`ShipController.unlimited_fuel` : le réservoir reste plein à chaque pas et un
vaisseau sans réservoir garde une poussée minimale. La campagne conserve la
consommation normale ; `--verify-farm` vérifie qu'un réservoir vide accélère
encore dans la Faille.

### 4.6 Niveau ouvert de la Faille

La Faille n'est plus une boîte de 18 × 20 cases. La fenêtre initiale fait
**60 cases** (3 000 px). Quand le vaisseau monte à moins de
`LevelManager.FARM_REBASE_Y` (1 500 px) du sommet,
`LevelManager.extend_farm_top(30)` ajoute **30 rangées** ouvertes, puis
`GameController._extend_farm_world()` décale de 1 500 px le vaisseau, la
caméra, les ennemis, les projectiles, les ressources et les effets. Le fond
parallaxe garde son offset : la scène visible ne bouge pas et la montée n'a pas
de fin. La seule rangée pleine est le sol d'entrée, en bas de la fenêtre
initiale : il n'y a ni mur latéral ni plafond. Des amas de roche de 2 à 3 cases
sont posés par un flux dédié (`seed ^ 0x0FA11E`),
uniquement sur les côtés et espacés de quelques rangées. Les colonnes 7 à 11
restent toujours libres : la montée ne peut pas être bouchée. La caméra suit le
vaisseau vers le haut ; les vagues et le boss apparaissent au-dessus d'elle. Le
repli de spawn balaie une bande autour de la caméra, pas le sommet de la carte.
`--verify-farm` vérifie la montée, le repli de spawn, puis deux extensions au
sommet (hauteur, caméra, voie centrale).

## 5. Exports

### Windows

```bash
# Build de release : sans scripts de test ni outils de dev
"$GODOT" --headless --path . \
  --export-release "Windows Desktop Release" ./GalaxySiege3.exe
# Build de développement (conserve les suites CLI)
"$GODOT" --headless --path . \
  --export-release "Windows Desktop" build/windows/GalaxySiege3.exe
```

PCK embarqué, x86_64, non signé, `FileVersion`/`ProductVersion` 0.10.0.0.
Le preset release **Windows Desktop Release** (et **Android AAB Release**)
exclut les tests (`*_tests.gd`, `menu_tests.gd`, etc.), les renderers/outils
de développement, `skills-lock.json` et `Data/render_screens.json` ; `main.gd`
charge les suites à la demande uniquement dans
les branches CLI. Le preset `Windows Desktop` reste le build de développement
pour lancer les suites sur l'exécutable.

### Android

Les artefacts historiques de `build/android/` datent du **1er décembre 2026** :
`GalaxySiege3-0.10.0.apk` (161 775 388 o, SHA-256
`ad56fee1caf8a7eea4ef1780ac9b9ff16c550d9acabb6f72966c22b831e73b1e`) et
`GalaxySiege3-0.10.0.aab` (64 030 157 o, SHA-256
`faa42be14f5a3ed406e6de83eb95e485dfe034ff8c06617e02260d64aac9d86d`). Ils sont
conservés tels quels (épinglés par `tools/check_docs.py`) et contiennent
encore les scripts de test. Il n'y a ni APK debug, ni
`build/android/BUILD-INFO.txt`/`SHA256SUMS.txt`.

Le **15 décembre 2026**, une nouvelle clé de test locale (alias `galaxysiege`,
RSA 4096, DN `CN=Galaxy Siege 3 Reconstruction, OU=Build, O=MyPlayYard, L=Local, ST=Local, C=FR`,
empreinte SHA-256 `8a0ea4e914b215e7931da0d4c5bc0534bf934589b7d551f9382e8163b61aa64a`)
a été créée hors dépôt dans `%LOCALAPPDATA%\Android\keystores` (mot de passe
dans le fichier voisin), car le keystore release d'origine est perdu. Elle a
servi à exporter `build/android/GalaxySiege3-0.10.0-release.aab` le
15 décembre 2026, réexporté le 16 décembre 2026 avec les correctifs courants
(joystick tactile libre, latences, menu de pause, zones sûres du hangar et
compteur de cristaux de la boutique) et code de version 1001 (`1000` déjà
utilisé sur Google Play) : 204 013 934 o, SHA-256
`261156ccf31e94e77e11c44bec5479801de6072f01ed6b547d10942a9c252efd`, package `voidframe.apk`,
manifeste en paysage utilisateur (`screenOrientation="11"`), minSdk 24,
targetSdk 36, `arm64-v8a` + `armeabi-v7a`, 133 scripts `.gdc` et 28/28 fichiers
`Data` identiques aux sources, sans script de test, renderer ni `screen_layout_audit`. Contrôles
statiques : `bundletool validate`, `jarsigner -verify`, et `apksigner verify`
(v2 + v3) sur l'APK universel dérivé par `bundletool build-apks`. Aucun
appareil ou émulateur n'a permis de l'exécuter ; cette clé de test ne peut pas
mettre à jour une installation signée avec l'ancienne clé et n'est pas une clé
Google Play.

Le 18 décembre 2026, le même preset `Android AAB Release` et le même script
`tools/export_android_aab.sh` ont réexporté l'AAB de la nouvelle fiche Google
Play : `build/android/GalaxySiegeReborn-0.10.0-release.aab` (157 248 638 o,
SHA-256 `18e604063610105fa7e3c1c9a32585dda5c42fea474f44c305da4d2ebbc718b1`,
package `galaxysiegereborn.apk`, nom affiché `Galaxy Siege Reborn`, versionCode
1006 (1000 et 1001 étaient déjà utilisés sur Google Play ; 1002, 1003, 1004 et
1005 ont servi aux exports précédents), versionName 0.10.0). Contrôles statiques
de l'AAB : `bundletool validate`, `jarsigner -verify`, manifeste (`versionCode=1006`,
package `galaxysiegereborn.apk`, label `Galaxy Siege Reborn`). L'APK universel
présent (dérivé de l'AAB précédent 1005) a été contrôlé séparément (`aapt`,
`apksigner`, `zipalign`). Le contenu embarqué de l'AAB 1006 porte
137 scripts `.gdc`, 28/29 fichiers `Data` identiques aux sources d'alors
(`Data/render_screens.json` exclu), `Data/ui_texts.json` à 135 clés et
`Data/ui/recordsRoom.json` avec retour 72 × 52 et croix `CLOSE_RECT`,
`skills-lock.json` absent,
`assets/video/loading.ogv` (1 691 976 o), sans script de test, renderer ni
`screen_layout_audit` ; il inclut l'écran de chargement vidéo avec son délai de
secours (splash Godot désactivé), les boîtiers de roquette 2 à 10 simplifiés
en pinces à liseré, le correctif de rendu du terrain, le tutoriel multilingue
EN/FR/RU, les correctifs du parcours utilisateur, l'inventaire de la boutique
agrandi à 24 cases avec flèches et aide, la grille boutique à 6 colonnes en
20:9 (les contrôles tactiles 20:9 et 16:9 sont des tests, exclus de l'AAB ; le
bouton « Plus de jeux » a été retiré des sources après cet export) et
le retrait du code mort RetroUI/demo. Le pack `VFX Free Pack/*` est exclu du preset release et de
l'AAB, ce qui réduit sa taille d'environ 28,6 %. Aucun appareil ou émulateur
n'a permis de l'exécuter ; la clé reste la clé de test locale. L'APK universel
`build/android/GalaxySiegeReborn-0.10.0-release.apk` (256 978 677 o,
SHA-256 `d9f6803de466f218ef8a2b67d2aeb9d0832e32cffb84b04e7808d811e4bcc94f`,
package `galaxysiegereborn.apk`) reste présent ; il est dérivé de l'AAB
précédent (versionCode 1005), n'a pas été régénéré pour le code 1006 et a été
contrôlé (`aapt`, `apksigner`, `zipalign`).

Un APK universel release `build/android/GalaxySiege3-0.10.0-release.apk`
(304 237 280 o, SHA-256
`8e35680ba5858e2dbbb7cd13dbd8ded4eb9401b19d364fc5360bac412789c166`, package `voidframe.apk`)
est dérivé de cet AAB le 16 décembre 2026 avec `bundletool build-apks --mode=universal` et signé
avec la même clé de test locale : `aapt` confirme `voidframe.apk`, versionCode
1001, versionName 0.10.0, minSdk 24, targetSdk 36, `arm64-v8a` + `armeabi-v7a` ;
`apksigner` valide les schémas v2 et v3 (1 signataire, certificat
`8a0ea4e914b215e7931da0d4c5bc0534bf934589b7d551f9382e8163b61aa64a`) et
`zipalign` confirme l'alignement. Cet APK sert à tester l'installation hors
Play Console ; il n'a pas été installé sur appareil.

Pour générer `build/android/GalaxySiegeReborn-0.10.0-release.apk` depuis
l'AAB release de la nouvelle fiche avec la même clé de test locale :

```bash
bash tools/export_android_apk.sh
```

Le script lit le mot de passe hors dépôt, appelle `bundletool build-apks
--mode=universal`, vérifie le package `galaxysiegereborn.apk` et la signature
avec `apksigner`, puis remplace l'APK seulement si ces contrôles passent. Le
jar `bundletool` est cherché dans `BUNDLETOOL_JAR` ou, par défaut, dans
`%LOCALAPPDATA%\Temp\godot_export_setup\bundletool.jar`.

Le preset **`Android AAB Release`** (`[preset.4]`) exclut les tests et outils
de développement (dont `scripts/menu/screen_layout_audit.gd`), ainsi que
`skills-lock.json` et `Data/render_screens.json` ;
`tools/export_android_aab.sh` l'utilise, lit le mot de passe hors dépôt et
écrit par défaut `build/android/GalaxySiegeReborn-0.10.0-release.aab` sans
écraser les artefacts historiques. Les presets `Android APK` et `Android AAB`
restent les variantes de développement. Prérequis attendus : JDK 21 (cherché
dans `%LOCALAPPDATA%\Android\jdk-21` puis `C:/Program Files/Java/jdk-21`),
Android SDK platform 36/build-tools 36.1.0, platform-tools, `bundletool`
(`BUNDLETOOL_JAR` ou `%LOCALAPPDATA%\Temp\godot_export_setup\bundletool.jar`)
et modèle de build Android de Godot. Ne jamais committer le keystore ni son mot
de passe. Commande :

```bash
export ANDROID_HOME="$LOCALAPPDATA/Android/Sdk"
export ANDROID_SDK_ROOT="$ANDROID_HOME"
export GRADLE_OPTS="-Dorg.gradle.daemon=false"
GODOT="$PWD/tools/godot/Godot_v4.7.2-stable_win64_console.exe" bash tools/export_android_aab.sh
```

L'AAB signé utilise ce keystore local. Si Gradle échoue sur
`android/build/res/*.webp.import`, créer `android/build/.gdignore` et supprimer
les fichiers `.import` générés dans `android/build` : Godot ne doit pas importer
le template Android. Ces fichiers sont locaux et ignorés par Git.

L'APK présent contient encore les scripts de test du 1er décembre ; son
contenu statique (804 `.ctex`, `assets/Data/levels.json` embarqué de 3813 o,
SHA-256 `2f6faaaac12ac033c82a07a7c8201e97b83fbbcd47b2a8c71e8fe366c6bdec52`,
différent de la source courante `94307eb1c5295f55bd0113be1d79b248f9caeb3a24f96a278eb21bc38cb63470`)
documente cet artefact historique, pas un nouvel export.

Les contrôles statiques et les limites sont détaillés dans
[`audit/ANDROID.md`](audit/ANDROID.md). Les empreintes du présent APK et du
présent AAB sont aussi dans [`audit/ANDROID.md`](audit/ANDROID.md) et
[`audit/RELEASE.md`](audit/RELEASE.md) (section historique du 1er décembre).

## 6. Qualité et dettes techniques

- Aucune erreur de script dans les suites finales ni dans l'audit.
- Cycles `GameShipModule` ↔ `GameGun` coupés par `cleanup()`/`release()` ;
  `GameScreen._exit_tree()` et l'audit les appellent.
- `ShipState.from_dict()` est transactionnel ; ses validations couvrent
  modules, coordonnées, emplacement et identifiants dupliqués.
- La récupération `.bak` réécrit le principal de façon atomique.
- Les écrans de menu libèrent leurs overlays et les contrôleurs de test
  coupent cycles et effets ; `--verify-game`, `--verify-audio` et
  `--verify-enemies` ne laissent plus d'ObjectDB ni de ressource à la sortie.
- Pas de dépendance runtime tierce : Godot, données et assets. Les outils
  Python nécessitent Pillow pour les comparaisons.
- Les outils de développement (`viewer`, `render`, `generators`, `audit`) sont
  exclus ou conservés pour la reproductibilité.
- Les suites de test ne sont plus préchargées : `main.gd` les charge en
  paresseux pour les flags CLI, et les presets release Windows/AAB les
  excluent. Le build Windows release courant est décrit dans
  `audit/RELEASE.md`.
- Dette : pas d'instrumentation FPS permanente ni de suivi mémoire ; le banc
  `--bench-farm` mesure le rendu à la demande (voir §4.3), mais il n'y a pas de
test Android réel.

## 7. Reproductibilité et limites

Les sources et commandes permettent de reconstruire les binaires, mais les
signatures ne sont pas reproductibles à l'identique sans le keystore de test.
Les exports Android sont des artefacts de test, pas une release Play Store.
Les résultats visuels sont reproductibles sur la même version de Godot ; les
tests Android réels restent impossibles sans appareil.

Voir [`STEP10.md`](STEP10.md), [`audit/RELEASE.md`](audit/RELEASE.md),
[`audit/STEP10-REGRESSION.md`](audit/STEP10-REGRESSION.md) et
[`audit/LIMITATIONS.md`](audit/LIMITATIONS.md).
