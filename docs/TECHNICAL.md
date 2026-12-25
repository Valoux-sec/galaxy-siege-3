# Documentation technique — Galaxy Siege 3

Version `0.10.0`, Godot 4.7.2.stable — documentation mise à jour le
23 décembre 2026.

## 1. Architecture

Le projet est une reconstruction Godot 4 d'un jeu Adobe AIR/Flash. Le SWF
n'est pas chargé à l'exécution : les données, sprites, sons et polices ont été
extraits puis réimportés.

```
project.godot
Data/                         données extraites (12 JSON) + render_screens.json
assets/
  audio/                      65 MP3
  sprites/decompiled/         473 PNG (dont l'atlas de police Days One original)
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

`loading` (écran de chargement, 2 s), `language_select` (choix de langue au premier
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
(386 clés par langue), sur un canevas strict : largeur de texte non bornée
refusée, texte hors cadre ou tronqué refusé, collision de glyphes refusée, sans
seuil élargi ni locale ignorée. Il exige aussi que chaque écran diffère de
l'anglais en FR et RU et que les 386 clés soient couvertes dans chaque
langue, avec une recherche bornée par mots : textes émis par les scénarios
d'écran, et pour les cinq libellés d'aide ou de repli non affichés aujourd'hui
(`UI_SHOP_RELEASE_ON_SELL`, `UI_SHOP_DRAG_MODULE`,
`UI_SHOP_DROP_TO_BUY`, `UI_SHOP_PREMIUM_UNAVAILABLE_SHORT`,
`UI_SHOP_ERR_INVALID_SHIP`), dessin via leurs helpers réels
(`ShopSkin.draw_inventory_hint`, `ShopOverlay._drop_hint`,
`ShopSkin.draw_hint`). Le contrôle des cartes de la boutique vérifie aussi que
chaque carte visible dessine l'aperçu de son module à l'intérieur de la
vignette : `ShopSkin.paint_shop` transmet le peintre d'art à `paint_card`,
qui centre l'aperçu sous la pastille de niveau et au-dessus du nom.

Les planètes de la carte et de la fiche (`Pic_mapStar`, entrée `space:96`) sont des images originales générées par IA le 19 décembre 2026 (inspiration Space Arena, aucun pixel repris, voir `docs/ART-INSPIRATION-APK.md`), détourées et normalisées à 499×499 par `tools/build_ai_assets.py` depuis `docs/art-sources/p1.jpg` à `p7.jpg` ; `tools/build_hd_enemy_assets.py` ne les ré-exporte plus et préserve `space:96`. Les planètes de fond
(`Space_p1/p2/p3`, textures 28/29/30) sont des images originales générées par
IA le 20 décembre 2026 (même inspiration, sources `docs/art-sources/space_p1.jpg`
à `space_p3.jpg`) : `tools/build_background_planets.py` détoure la planète à
anneau par luminance et les deux sphères par masque circulaire, puis les
normalise aux dimensions HD existantes (728×476, 952×952, 976×952) et met à
jour les entrées `space:28` à `space:30` du manifeste (`source: "ia"`).
Depuis le 22 décembre 2026, le même script écrit aussi leurs replis 1x dans
`assets/sprites/decompiled/` (182×119, 119×119, 122×119) par réduction
Lanczos des images HD. Elles gardent les mêmes tailles logiques ; `GameView`
les dessine avec leur couleur naturelle (alpha 0,70 à 0,84) sans l'ancienne
teine aléatoire.
Les apparences d'aliens affichées
en jeu sont composées à 5× (`TextureGenerator.ALIEN_APPEARANCE_SCALE`) :
corps HD et pièces (épines, yeux, mâchoires) redimensionnés nativement, puis
dessinés à leur empreinte logique. Cela couvre 1080p, 1440p et 4K sans
agrandir les sources (surplus d'environ 1,05 à 1,11×). La composition 8×
(`TextureGenerator.HD_ALIEN_SCALE`) reste réservée aux contrôles HD
(`--verify-generators`) ; le laboratoire des générateurs compose à 1×.

Les grands fonds fournis (accueil, hangar/portail Faille) sont rééchantillonnés
en 3× par `tools/upscale_hd_backdrops.py` (Lanczos + accentuation légère) :
`assets/sprites/hd/fonddujeu_hd.webp` (4128 × 2304) et
`backgroundhangar_hd.webp` (4032 × 2268), plus larges que le 4K. Les deux WebP
sont régénérés le 23 décembre 2026 depuis les fonds courants
`assets/sprites/fonddujeu.png` et `assets/sprites/backgroundhangar.png`
(sources remplacées le 22 décembre 2026), puis réimportés par Godot. Ils sont
choisis dès que le stage dépasse 1,5×, avec mipmaps générées par
`App.load_mipmapped_texture()` ; la référence visuelle 820 × 480 garde les
sources d'origine. La vidéo de chargement a été retirée le 21 décembre 2026
et n'est plus utilisée ; la nébuleuse de
la fiche de planète garde les sources 4096 px sur bureau
(`DetailsBackdrop.NEBULA_SOURCE_MAX`, 2048 px sur mobile) et n'en garde qu'une
en cache (`NEBULA_CACHE_LIMIT = 1`). Le cache des fonds mipmappés (`App._mipmapped_cache`) est un LRU borné à deux entrées sur bureau : l'accueil et le hangar/Faille restent prêts pour les allers-retours, ce qui évite de recalculer 90 à 130 ms de mipmaps et d'envoi GPU à chaque retour ; sur mobile il garde une seule entrée pour borner la VRAM. Le fond de la winroom `BG_theend` (195) est ré-exporté en 5×
(4084 × 2425) pour couvrir le 4K.

Les lueurs d'ambiance ajoutées le 19 décembre 2026 restent très légères et séparées du décor (`scripts/menu/background_glow.gd`, couche dédiée entre le décor et l'interface, 20 images/s : le fond statique n'est jamais repeint). Elles couvrent les huit fonds statiques : `mainMenu` (deux halos, or autour de la planète et blanc chaud près du vaisseau, 11 % et 5 % au maximum), `details` (halos de la planète et de la lune, 12 % et 7 %), `hangar` (nébuleuse violette et rose, 8 % et 6 %), `shop` (planètes violette et orange, voile bleu, 6 à 8 %), `settings` (planètes violette, turquoise et brune, 6 à 8 %), `records` (voiles bleu et turquoise sur le fond noir, 7 % et 5 %), `winroom` (lune, planète violette et horizon doré, 5 à 7 %) et `craft` (planètes turquoise, violette et orange, 6 à 7 %). Chaque écran porte ses halos dans `GLOW_SPECS` (ou `MAIN_MENU_GLOWS`, `_glow_specs` pour `details`) ; pour les six fonds à décor SWF, `GLOW_SPECS` est exprimé dans l'espace de la scène 820×480 et le socle `SafeAreaScreen` (`_install_backdrop_glow`, `_layout_backdrop_glow`) recopie la transformation du décor (gouttière 20:9 sur `winroom`, zone sûre Android repliée) : les halos restent sur les planètes, la lune ou la nébuleuse en 16:9 comme en 20:9. La lueur monte doucement pendant 2,5 s puis reste permanente en oscillant entre 55 % et 100 % de son opacité (`BackgroundGlow.pulse_value`) ; elle est nulle à l'instant 0 et l'horloge est gelée à 0 en mode rendu, donc les instantanés publiés et la comparaison visuelle ne changent pas.

La passe `tools/build_hd_sprites.py` ré-exporte le reste du SWF en HD
(153 textures, `assets/sprites/hd/manifest-sprites.json`). Depuis le
22 décembre 2026, les quatre atlas de terrain `Tiles_s1..s4` et les décors
`Space_StarB_pic`/`Space_StarF_pic` (HD et replis 1x) sont des créations
originales calculées par `tools/build_original_world_art.py` (masques
d'autotile, motifs périodiques, étoiles sur bleu pur, frondaisons sans
couture) ; `tools/smooth_terrain_tiles.py` est neutralisé (script historique
sans écriture) et `tools/build_hd_sprites.py` exclut ces six textures et
préserve leurs enregistrements du manifeste. `HangarAssets.texture()`
sert d'abord cette version ; `HangarAssets.display_size()` renvoie l'empreinte
logique de la frame pour que les écrans gardent leurs coordonnées d'origine.

Les tourelles sans PNG fourni (Riffle 6-20, ALIENGUN 6-10, Laser 11-20,
Plasma 1-10, Arme artisanale 1-38) suivent la même règle :
`TextureGenerator.generate_gun()` compose le corps et les détails à 8×
(`HD_GUN_SCALE`), puis la texture est dessinée à 64 px. Les pièces `_ship_detail_s` et `_alien_details1` sont ré-exportées par
`tools/build_hd_enemy_assets.py`.

Les tourelles des armes 60/61/62 (Railgun, Scatter Cannon, Tesla Coil) ont
trois paliers d'art HD (niveaux 1-7, 8-14, 15-20) : `assets/sprites/railgun_tier1..3.png`,
`scatter_tier1..3.png` et `tesla_tier1..3.png` (512 px de large, 211 à 305 px
de haut, 1 070 Kio). Elles sont générées en vue de dessus (orthographique,
canon vers la droite) avec le modèle d'image Gemini le 20 décembre 2026, puis
détourées localement (fond vert chroma, alpha, désaturation du vert) et
réduites en LANCZOS : contour sombre, blindage cel-shaded, rivets, lueurs
internes, ornements dorés au palier 3. Aucun pixel des APK n'est réutilisé.
La chaîne de détourage et de recadrage (prompts inclus) est archivée dans
`tools/postprocess_extension_turrets.py`. `HangarAssets.NEW_TURRET_SPECS`
(`base` 37, `seed` 6100-6102) les charge via
`_hd_turret_spec` et `_hd_turret_metrics` : largeur visible 60 px, bouche à
46 px du pivot (`HD_TURRET_MUZZLE`), hauteur visible 23,6 à 31,1 px ; le
dessin est tourné de -90° dans le hangar et le lab, vers la cible en jeu. Le
contrôle `--verify-game` vérifie le chemin des 9 PNG, la bouche, la largeur et
la hauteur visible (22 à 34 px).

Pour l'animation 2D, `tools/build_turret_kit.py` dérive de ces 9 PNG un kit de
calques séparés dans `assets/sprites/turrets/` (57 calques : 9 statiques `A`,
27 animables `B`, 21 effets `C`, plus 10 effets partagés et `manifest.json`) :
`turret_base.png` (socle statique), `turret_cannon.png` (Railgun et Tesla :
orientation, recul) ou `turret_cannon_barrel1..N.png` (Scatter : un calque par
canon, 2 à 4), `turret_energy_core*.png`, `turret_beam.png`,
`turret_muzzle_glow*.png`, `turret_vent_glow_barrel*.png`,
`turret_energy_orb.png`, `turret_lightning.png`, effets
`turret_muzzle_flash.png`, `turret_projectile.png`, `turret_charge.png` et
`turret_explosion.png`. Tous partagent le canevas source et s'assemblent à
(0, 0) par `z` croissant pour redonner le PNG source au pixel près ; pivots,
catégories et géométrie de jeu sont dans le manifeste (version 2).

La progression des niveaux 1 à 20 est portée par le manifeste
(`progression.unlocks`, `progression.growth`) : les paliers de coque restent
1-7 / 8-14 / 15-20 ; les pièces secondaires n'apparaissent qu'à partir de leur
`min_level` (Railgun : `energy_core_rear` à 11 puis `energy_core_left` à 19,
l'optique avant `energy_core_front` arrivant avec la coque tier 3 au niveau
15 ; Scatter : `cannon_barrel2` et `vent_glow_barrel2` à 11, `cannon_barrel4` et `muzzle_glow_barrel4` à 19, soit 4 canons seulement aux
niveaux 19-20) et les calques énergétiques grandissent linéairement de
`scale_from` (niveau 1) à 1,0 (niveau 20) : Railgun noyaux 0,90 et `beam` 0,94 ;
Scatter foyer 0,86 et lueurs 0,92 ; Tesla noyau 0,90, orbe 0,82 et éclairs 0,88.
Le kit est branché dans le jeu par `scripts/game/turret_kit.gd` : calques
statiques ajoutés aux modules par `HangarAssets._add_gun`, dessin animé unique
dans `GameView._draw_module` et `_draw_support_wings` (rotation de visée ou
d'orientation, recul sur les canons et effets, pulsation déterministe depuis
`time_frames` et `module.cell`, `kick` de recul sur les lueurs, `beam`, orbe et
éclairs) ; le lab compte 1 298 couches. `TURRET_KIT._visible_layers` filtre
`min_level` et trie par `z` croissant (stable) pour les écrans comme pour le
jeu : foyer Scatter avant les canons et le socle, orbe Tesla avant les
éclairs. Repli conservé : si le manifeste ou une
texture manque, l'ancien composite `<famille>_tier<N>.png` est utilisé.
Les dix effets partagés du manifeste (flash, projectile et chargement par
famille, explosion commune) sont utilisés pour les tirs 60/61/62 avec leurs
ancres (`muzzle` / `center`) et largeurs `game_width` : `draw_effect` applique
l'échelle `game_width / dense_rect[2]` et place le pivot du canevas sur
l'ancre ; `GameEffect.create_shot_muzzle` et `create_weapon_hit` créent le
flash de bouche et l'explosion d'impact du kit (repli animation 87 et VFX),
`GameView._draw_projectiles` dessine les projectiles du kit (orbe Tesla
avançant sur l'éclair) et `GameView._draw_turret_charges` l'anneau de
chargement à la bouche pendant la moitié du cooldown précédant le tir
(4 à 16 frames).
`assets/sprites/turrets/manifest.json` est inclus dans les cinq presets
d'export. Documentation : `docs/TURRET-KIT.md` ; planche :
`docs/renders/turrets/parts-sheet.png`.

Les roquettes (type 30) ont **20 PNG HD distincts**, un par niveau
(`assets/sprites/roquette_niveau1.png` à `roquette_niveau20.png`), chargés par
`HangarAssets.rocket_art()` (le niveau 20 est réutilisé au-delà). Le boîtier
`module_roquette` est un **berceau blindé à rails** décliné en 20 variantes :
`roquette_base.png` au niveau 1, `roquette_base2.png` à `roquette_base20.png`
aux niveaux 2 à 20, chargé par `HangarAssets.rocket_base_art(level)`. Les deux
familles suivent trois paliers de couleur — orange (niveaux 1 à 7), cyan/acier
(niveaux 8 à 14), or/cyan (niveaux 15 à 20) — et une progression continue de
pièces (ailerons, canards, ceintures, plaques, tuyères, boosters, fentes,
cellules, pips de palier, mâchoires). La roquette chargée sur le module est
réduite à 30 px de long (30 × 7 à 30 × 10) dans le canal d'un boîtier de
32 × 30 px (10 px de marge de chaque côté), soit 30/32 de sa longueur : elle
reste visible entre les rails sans les dépasser (l'original utilisait 20/24,
`Module_rock` 20 px sur `ModuleT_rocket` 24 px). La flamme plasma des niveaux
2 à 20 est un calque HD séparé (`assets/sprites/roquette_flamme.png`,
512 × 256), dessiné derrière le projectile par `GameView` et ancré sur la
tuyère réelle (`rocket_tail_anchor()`, 3 px source depuis le bord gauche
recadré pour les 20 niveaux) ; le niveau 1 n'en a pas. Générateur reproductible :
`tools/build_rocket_launcher_kit.py` ; planches et manifeste dans
`docs/renders/rockets/` ; documentation : `docs/ROCKET-LAUNCHER-KIT.md`.

La couleur du tir suit celle de la tourelle (`GameShipModule.shot_frame_for`) :
Laser 1-5 rouge (trame 0 de `Bullet_1`), Laser 6-20 bleu (feu de bouche bleu
et faisceau cyan/bleu), Riffle rouge-orangé (trame 0), ALIENGUN rouge
(trame 0), Plasma vert (trame 5) et arme artisanale violette (trame 2). Le feu
de bouche garde la même famille (trame 0 rouge-orangé, trame 1 bleu).

Le démarrage normal affiche l'écran de chargement pendant **2 secondes**
(`LoadingScreen.LOADING_DURATION_SECONDS`), puis ouvre `main_menu`
automatiquement, sans action utilisateur. La vidéo `loading.ogv` a été
**retirée le 21 décembre 2026** (licence non documentée) et le code du lecteur
vidéo (lecteur, flux, fondu audio, signal `finished`) a été **retiré le
23 décembre 2026** : le fond est uni (`#0b0618`), et le nom du jeu
« Galaxy Siege: Reborn » apparaît en fondu au milieu de l'écran (label TTF,
alpha 0 → 1 entre 0,15 et 0,90 s). La durée de 2 s est la seule condition de
sortie automatique. Un clic, un appui tactile, une touche, un bouton de joypad
ou Retour permet seulement de passer plus tôt, après 0,35 s.
La scène `main_menu.tscn` est préchargée en arrière-plan de façon non
bloquante pendant ces 2 s ; si elle n'est pas prête au saut ou à la fin des
2 s, le routeur la charge normalement, sans attente supplémentaire. Le splash
Godot est désactivé (`boot_splash/show_image=false`, presets Android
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
appliquent la même règle à leurs boutons et panneaux d'origine.
`tools/square_ui_corners.py` (PIL/numpy) remplit les coins arrondis ou
chanfreinés des panneaux HD (`assets/sprites/hd`) par un joint en onglet
depuis les bords et met à jour leur manifeste (`sha256`). Il ne traite plus les
boutons : les 53 PNG de `assets/sprites/hd_buttons/` et leur manifeste sont
générés par `tools/build_original_buttons.py` (23 décembre 2026), nés à coins
vifs (panneaux sombres, bordure d'accent, icônes vectorielles, `origin:
"original"`).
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
et les résultats sont réutilisés par toutes les scènes. Pendant l'écran de
chargement, `LoadingScreen` appelle `Router.start_route_preload("main_menu")`
(requête `ResourceLoader.load_threaded_request`) et sonde le résultat avec
`Router.poll_route_preload()` : l'ouverture du menu ne paie plus la compilation
de sa scène. `Router.goto` consomme le résultat ou solde la requête au saut,
pour ne jamais laisser un chargement actif. Aucune autre scène n'est chargée
en arrière-plan avec `ResourceLoader` : un chargement encore actif retardait
fortement toute bascule synchrone demandée entre-temps (plus de 600 ms
mesurés) ; les autres routes restent chargées au clic et les retours profitent
des caches de scènes, de textures et de fonds.

Le gel du premier lancement du hangar et de la partie a été réduit sans
ajouter de préchargement de scène ni toucher à la durée de l'écran de
chargement (`LoadingScreen.LOADING_DURATION_SECONDS` reste 2,0 s). Mesures
fenêtrées 1920×1061 (sondes temporaires, même protocole avant/après) :

- **Hangar** : chargement de scène et compilation des scripts 448 → 376 ms
  (popup de conteneurs et tutoriel chargés au premier usage), préparation
  `_ready` 240 → 143 ms (fond HD décodé directement depuis le WebP source,
  234 → 164 ms pour le chargement complet, et plus de décodage PNG 1× avant
  de choisir la version HD), soit environ 702 ms cumulés contre 866 à 928 ms.
- **Partie** : conversion de l'atlas de variation du terrain 365 → 189 ms
  (table de luminance de 256 entrées, octets identiques, et cache statique
  partagé entre les vues), nébuleuses retraitées gardées dans un cache LRU
  statique de deux entrées (principale et accent) et ancre du rendu mesurée
  à 468 → 294 ms. Pour un lancement interactif, les images nécessaires aux
  apparences sont préchauffées sur le thread principal (65 à 105 ms selon les
  tailles présentes), puis la composition des corps d'aliens (231 ms pour le
  petit niveau 1) part sur un thread qui publie chaque taille dès qu'elle est
  prête : la première vague n'attend que la sienne. Sur la même machine, le
  premier affichage interactif passe de 1 011 ms (apparences synchrones) à
  861 ms, et le rendu du terrain d'une partie suivante de 419 à 5-6 ms.
- Seul le monitoring (F3, debug) n'est plus préchargé par `GameScreen` ;
  aucun `ResourceLoader` n'est laissé actif entre deux bascules.

Le voile de transition de `Router` démarre à 84 % d'opacité au lieu d'un noir
plein et s'efface en 0,12 s avec une sortie douce (`TRANS_SINE`/`EASE_OUT`),
ce qui raccourcit la bascule perçue ; chaque nouvelle bascule tue le tween
précédent pour que des clics rapides ne se disputent pas l'alpha du voile.

### Licences et provenance

Le code de reconstruction n'accorde aucune licence (tous droits réservés),
qu'il soit dans un dépôt privé ou public. Les ressources extraites des APK
commerciaux Galaxy Siege 3 et Galaxy Siege 2 (MyPlayYard) et de Space Arena
(HeroCraft) restent la propriété de leurs ayants droit : aucune licence n'est
accordée et aucune redistribution publique n'est autorisée. Le VFX Free Pack
de CodeManu et les 65 MP3 sont sous CC0 1.0 Universal (domaine public) ; la
police Days One et l'atlas bitmap texture 16 (généré par
`tools/build_original_font_atlas.py`) sont sous SIL Open Font License 1.1. Le
code, les docs, l'icône, les planètes IA, les kits et les 214 sprites
top-level sont propriété du projet (tous droits réservés). Les notices
complètes sont dans `THIRD_PARTY_NOTICES.md`, `LICENSE` et `licenses/` à la
racine. Le dépôt distant `Valoux-sec/galaxy-siege-3` est **public** : au
25 décembre 2026, `assets/` (1 071 fichiers,
163,4 Mio) contient encore 521 fichiers hérités de Galaxy Siege 3 (162 PNG
décompilés, 359 PNG HD) ; les 53 PNG de boutons HD et leur manifeste sont des
créations originales (`tools/build_original_buttons.py`) ; les 13 JSON `Data/`
ont été reformulés dans le schéma projet (`reborn.*`, 0 dérivé listé) ; `apk-work/`,
`apk2-work/`, `space-arena-assets/`, l'APK et les outils de dev ne sont plus
suivis par Git (copies locales, `.gitignore`) mais restent dans l'historique.
Les 5 presets incluent `LICENSE`, `THIRD_PARTY_NOTICES.md`, `licenses/*` et
`assets/fonts/OFL-DaysOne.txt`, et excluent `apk-work/*`, `apk2-work/*`,
`space-arena-assets/*`, `docs/*`, `tools/*`, `android/*`, `build/*`,
`galaxy-siege-3.apk`, `GalaxySiege3.exe`, `game.js`, `index.html` et
`styles.css` ; `python tools/check_export_hygiene.py` contrôle ces règles,
classe la provenance (originaux / licence établie / hérités) et `--strict`
échoue tant qu'il reste un héritage. Aucune version distribuable 100 % propre
n'est prête : il faut remplacer les 521 PNG restants et réécrire l'historique
(voir `docs/COMMERCIAL_READINESS.md`).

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
  case et que les tuiles à bosse s'alignent sur les tuiles carrées. Depuis le
  22 décembre 2026, ces quatre atlas sont des créations originales de
  `tools/build_original_world_art.py` (HD zoom 4 et replis 1x) : masques
  d'autotile analytiques pour les 16 variantes (coins ouverts 3/6/9/12, lobes
  7/11/13/14, bords ondulés 1/2/4/8, bandes 5/10, base arrondie commune) et
  motifs périodiques propres à chaque atlas (circuit, plaques, nervures,
  alvéoles) ; `tools/smooth_terrain_tiles.py` n'est plus utilisé pour ces
  fichiers. La grille, la collision et `fingerprint()` restent inchangés. La Faille
  n'a pas de tirage : `Tiles_s1` y reste utilisé. Pour les marges latérales
  des écrans larges (paysage 20:9, 21:9), `TerrainGenerator.render_variant()`
  prolonge le terrain par des colonnes décoratives hors du monde
  (`SIDE_PAD` = 12 cases de chaque côté) : le bruit et l'autotile
  continuent, les colonnes de bord ne montrent plus de coupure et la grille
  jouable, la collision et `fingerprint()` restent inchangés. Dans la Faille,
  seul le sol de la rangée du bas se prolonge, sans mur latéral.
- **Variations de fonds et de terrain** : `GeneratorPalettes.ZONE_PALETTES`
  définit 8 ambiances, une par tranche de 16 niveaux (cyan, violet, émeraude,
  ambre, cramoisi, solaire, glace, royal). En jeu, `GameView` superpose deux
  nébuleuses teintées (la principale et une secondaire décalée de 3 dans la
  table des 10 images), une poussière d'étoiles déterministe, une bande de sol
  colorée et des tuiles de terrain teintées par ambiance d'une couleur unie :
  toutes les cases et tous les cadres (bordures 1 à 14 comme tuiles pleines 0
  et 15) reçoivent la même teinte `terrain` pour le secteur, sans variation
  par case ni damier, donc les côtés de la carte forment une bande lisse et
  uniforme. L'atlas de terrain est converti en luminance neutre (cache par
  atlas) sur tous les pixels, y compris transparents, pour que la teinte donne
  une vraie couleur sans liseré rose de filtrage ou de mipmap.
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
  source unique utilisée par le rendu, le placement et les tests. Les grappins
  des niveaux 1 à 3 sortent du module (pince au bout d'un fil au niveau 1,
  drones sans câble aux niveaux 2-3, sans flamme au repos : leur flamme n'est
  dessinée qu'en vol par `GameView._draw_grabbers`) ; l'aimant des niveaux 4
  et plus reste
  fixe sur le vaisseau, dessiné une seule fois par sa couche statique, sans
  fil, tige ni copie au bout d'un câble, et attire les ressources dans son
  rayon. La capture de référence `grabber-magnet-level4` montre l'aimant
  niveau 4 sur un vaisseau cabine/grappin/réservoir avec un cristal à portée
  (46 px pour un rayon de 300) ; son rapport mesure l'absence de pince, de
  tige et de couche mobile, l'ancrage du module au vaisseau après translation
  et le rapprochement de 30 px du cristal en 12 mises à jour.
- **Environnements de niveau** : `LevelEnvironment` (dans
  `GameController.level_environment`, activé par `environments_enabled`)
  attribue de façon déterministe un environnement aux niveaux hors tutoriel
  (0–2 neutres) : cycle strict astéroïdes → turbulence → gravité, donc trois
  niveaux consécutifs toujours distincts ; la Faille et les tests de boss
  (`environments_enabled = false`) restent neutres. L'intensité croît de 0,75
  (niveau 3) à 1,25 (niveau 127). **Astéroïdes** : première annonce à
  360 frames, puis 90 frames de télégraphe suivies de 480 frames d'attente
  avant l'annonce suivante (cycle de 570 frames, première entrée à
  450 frames), avec couloir pointillé et balise sur le bord d'entrée, puis
  1–2 rochers (rayon 12–20 px, 1 ou 2 PV, plafond 8) qui naissent hors du
  cadre 820 et de ses marges 20:9 (`view_margin`, synchronisée par `GameView`)
  avant de traverser le terrain ; un impact retire
  `round(5 × intensité)` PV au module touché, un tir allié non laser/arc/rail
  détruit le rocher, les tirs ennemis le traversent. **Turbulence** : calme
  300 frames (240 avant la première), annonce 90 frames avec quatre flèches
  dans le sens de la rafale (8 directions), rafale 180 frames qui ajoute
  `direction × 0,0045 × intensité` à la vélocité du vaisseau. **Gravité** :
  deux puits alignés sur le centre du monde (rayon 230 px, centres à 34 % et
  68 % de la hauteur) attirent le vaisseau de `0,005 × intensité` par frame
  tant qu'il est dans le rayon. Rendu vectoriel sans nouvelle texture dans
  `GameView` (polygones, arcs, lignes) ; les repères et télégraphes restent
  dessinés dans les profils faible, moyen et élevé, seules les traînées de
  rafale varient (5/8/12) et les détails des rochers/anneaux s'ajoutent
  au-dessus du profil faible. HUD : badge coin haut gauche (nom, icône, état,
  alerte pulsée, y compris pendant une vague de rochers active) et annonce
  centrée 240 frames, 12 libellés EN/FR/RU ; le pointeur d'objectif glisse
  sous le badge. `--verify-game` couvre attribution, timings exacts, plafond,
  impact, tir allié/ennemi, départ hors cadre 20:9, poussée, attraction
  (centre du puits compris), budget mobile et largeur des 12 libellés dans
  les trois langues ; `--verify-screens` audite le HUD des trois environnements
  et des états calme/rafale/rochers actifs sur canevas strict.
- **Ennemis/vagues** : `EnemySystem`, `WaveManager`, `AlienSettings` ; trois
  tailles, espion, vagues et plafond. La population qui arme le verrou caméra
  de vague et les plafonds suit `Unit.enemies` de l'AS3 (aliens vivants et
  unités de la base éveillées, cœur compris) : `AlienSpy` n'y figure jamais
  et un espion vivant ne bloque donc plus la caméra après la vague.
  **Rôles étendus** (19 décembre 2026, hors AS3) : `alien_fast`, `alien_tank`,
  `alien_ranged` et `alien_support`, attribués sans RNG supplémentaire par
  `EnemyLevelConfig.role_for_spawn` (ordinal par taille ; niveau 0 neutre ;
  rapide dès le niveau 2, distance dès le niveau 3, résistant et soutien aux
  niveaux 5 et 6). Chaque attaque est télégraphiée avant effet : ruée 32 images,
  coup lourd 42 images (blindage 20 %, PV ×1,6), visée 42 images à 150–280 px,
  soin 48 images (20 % des PV maximaux dans 170 px). `GameView` dessine
  télégraphes et marqueurs en primitives vectorielles. **Phase 3** (19 décembre
  2026) : les rôles gagnent des comportements distincts — fureur sous 50 % des
  PV pour le rapide, le résistant et le tireur (vitesse ×1,25, cadence ×1,15,
  événement `enemy_enraged`), zigzag du rapide et récupération exposée après
  une ruée manquée (24 images, +25 % de dégâts subis), ciblage de la cible la
  plus éloignée encore à portée pour le tireur (changement de côté après tir),
  surcharge des alliés soignés par le soutien (+15 % de vitesse et de cadence
  pendant 90 images, `apply_overcharge`) ; `--verify-enemies` couvre **903**
  contrôles dont **55** dédiés aux rôles (46 + 9 renforts phase 3), et la
  matrice d'équilibrage intègre leur charge sur les 128 niveaux.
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
**Phase 3 — paliers, télégraphes, vulnérabilité et récompense** (19 décembre
  2026, hors AS3) : `BossController.phase` garde les valeurs AS3 (0 dormant,
  2 actif, 3 détruit) et `combat_stage` porte les trois paliers de
  `EnemyLevelConfig.BOSS_STAGES` : assaut (> 66 %), pression (≤ 66 %),
  dernier souffle (≤ 33 %). Chaque palier lance après un délai une vague de
  1, 2 puis 3 zones télégraphiées (orbe, nova, déluge ; rayon 64/68/72 px,
  télégraphe 54/50/46 images, impact 18) avant d'ouvrir une fenêtre de
  vulnérabilité de 120/96/72 images : faisceaux, rayons, parties et bras sont
  réellement figés (`_pause_hazards()`) et le cœur subit +50 %, +75 % puis
  +100 % de dégâts. La récompense de boss est `rewardBonus = 4 + niveau/8 +
  1 si ≥ 4 faisceaux + 1 si rayons`, plus 1 cristal par palier franchi (0 à 2),
  créditée une seule fois par `BossController.claim_reward()` et
  `GameState.record_boss_reward()` (garde `boss_reward_recorded`) avant `win()` ;
  le rapport de combat et la récompense en attente conservent
  `bossBonus`/`bossStages`. `GameView` dessine pips de palier, halo doré de
  vulnérabilité et zones de télégraphe ; événements `boss_phase_changed`,
  `boss_vulnerable`, `boss_vulnerable_end`, `boss_strike_telegraph`,
  `boss_strike_hit`, `boss_strike_resolved`. `--verify-enemies` passe de 856
  à **890** contrôles (+34 dont 31 dédiés : 9 renforts, 16 paliers, 6 paliers
  2 et 3), `--verify-game` ajoute 2 contrôles de récompense/rapport (1162), et
  l'audit comporte 16 contrôles par niveau (`rolesAssigned`, `bossPhases`,
  `bossTelegraphs`, `bossVulnerability`, `bossRewards` compris) soit
  **2 048** contrôles. Sa sonde comportementale par niveau franchit réellement
  les paliers 2 et 3, lance les 3 zones télégraphiées 46 images, attend
  l'impact, vérifie la vulnérabilité 72 images avec faisceaux, rayons et
  parties figés, la reprise, la victoire par projectile et le crédit unique de
  la récompense de base + 2 paliers (`bossStageReached = 3`,
  `bossRewardGranted = base + 2`). La matrice lit les paliers publiés dans
  `docs/audit/levels.json` (`bossStageSpecs`) et compte la récompense effective
  `effectiveReward = récompense + bossRewardBonus` : avec le supplément
  tardif de 496 cristaux (niveaux 64 à 128), le total des récompenses de
  niveau vaut 11 883 cristaux et le budget effectif **13 473** cristaux
  (base 11 387 + supplément tardif 496 + bonus de boss 1 590, maximum 21
  par niveau), après rechargement des niveaux à leur rangée réelle `level_y`
  (passe du 23 décembre 2026).
- **Progression** : `ShipState`, `ProgressRules`, carte 128 niveaux, boutique,
  récompenses et trophées.
- **Défi quotidien et configurations** : `scripts/progression/daily_challenge.gd`
  (date locale, graine déterministe, 5 cristaux par vague plafonnés à 25) et
  `scripts/ship/ship_configs.gd` (trois instantanés nommés, sauvegarde et
  chargement validés par `ShipStats.entries_for_ship`, chargement transactionnel,
  comparaison par `ShipStats.evaluate`). Le portail Faille affiche la carte du
  jour et le hangar un panneau modal CONFIGS (sauver, charger, comparer A/B) ;
  23 libellés EN/FR/RU ajoutés (312 clés UI).
- **Rapport de combat et records personnels** : `scripts/game/battle_report.gd`
  construit un rapport depuis la télémétrie réelle de `GameState` (dégâts
  infligés et reçus réellement appliqués, tirs joueurs, tirs touchés sans
  double compte par projectile, dégâts par arme, ennemis par rôle). Trois
  objectifs secondaires facultatifs (sans perte +3, rapide +2, précision
  ≥ 50 % sur au moins 5 tirs +2, plafond +7 cristaux) alimentent un bonus
  ajouté à la récompense en attente et sauvegardé avec le rapport ; le
  panneau de fin est refondu (voir 4.8) autour de `win_panel_model.gd` et
  `game_win_skin.gd` : statistiques réelles en tuiles, objectifs, modules et
  ressources, ventilation des récompenses animée et cartes d'amélioration
  complètes ; le bandeau secteur porte le temps et le record personnel (★ si
  battu, omis si le score est nul) ; la défaite affiche le même rapport sans
  récompense. Seuls les impacts réellement appliqués comptent (un plomb sorti
  sans toucher n'émet aucun impact), chaque chaîne Tesla porte le numéro d'un
  seul tir, les tirs créés dans la frame du coup fatal sont comptés avant la
  victoire et une récompense migrée sans rapport reste neutre (ni objectif ni
  bonus inventés). Les captures `victory`, `victory-single`, `victory-boss`,
  `defeat` et les références de jeu ont été régénérées et comparées à 0 pixel
  d'écart. `ShipState` conserve les records par niveau et les totaux de
  carrière (11 libellés EN/FR/RU, 386 clés UI), affichés en deux lignes dans
  l'écran records.
- **Historique économique et rééquilibrage (19 décembre 2026)** :
  `ShipState` passe au schéma `saveVersion` 6 avec `economyHistory` (100
  entrées glissantes `{seq, kind, currency, amount, balance, detail}` ; types
  `buy`, `sell`, `upgrade`, `craft`, `reward`, `farm`, `daily`, `gather`,
  `loot` ; monnaies `crystal`, `R`, `G`, `B` ; montant signé et solde après
  opération). La migration v5 → v6 initialise un historique vide ; les
  opérations passent par `_record_economy()` (plafond 100, crédits nuls ou
  négatifs ignorés, séquences relues normalisées uniques et croissantes) et
  `credit_crystals(amount, kind, detail)` (type inconnu refusé avant crédit)
  pour les
  crédits de jeu (récompense de niveau et de boss, Faille, défi quotidien,
  collecte, butin). L'écran records ajoute un bouton HISTORIQUE (masqué tant
  que l'historique est vide, donc rendu par défaut inchangé) et un panneau
  paginé de 7 entrées avec gains et dépenses sur les 100 dernières opérations (libellé « 100 dernières »), solde courant,
  PRÉCÉDENT/SUIVANT (souris, tactile, clavier, manette, Échap/B pour fermer)
  et 18 libellés EN/FR/RU (386 clés UI × 3 langues). Équilibrage :
  supplément tardif `+max(0, (niveau - 63) // 4)` dans
  `ProgressRules.level_reward` (niveaux 64 à 128, +496 cristaux ; total des
  récompenses de niveau 11 883, budget effectif **13 473** = base 11 387 +
  supplément tardif 496 + bonus de boss 1 590) ; paliers cosmétiques du
  vaisseau `[0, 0, 80, 140, 200, 270, 360, 470, 600, 750, 930]` soit
  **3 800** cristaux (28,2 % du budget effectif, contre 5 250 = 40,5 %) ;
  correction de `ProgressRules.roll_award` qui n'atteignait jamais les index
  hauts (HEAL 56, CALL 57 et NUKE 55 sont désormais tirables, avec un seul
  `rng.g()`, une courbe quadratique étalée sur n² valeurs et un biais vers
  les petites fortunes). Modules premium et IAP inchangés (PLASMA 36 et
  cabines 1 à 3 hors achats en cristaux) ; le NUKE (55) passe aussi de
  `maxLevel` 2 à 3 dans `AWARDS` : son niveau 3 (prix 600), prévu par le
  catalogue mais auparavant inatteignable, devient récompensable et
  achetable. Tests : `--verify-ship` 338,
  `--verify-farm` 192, `--verify-progress` 373, `--verify-screens` 694,
  `--verify-crystal-return` 275, `--verify-reward-recovery` 71, total 15
  suites **5 099** contrôles, 0 échec. Limites : pas de session jouée à la
  main ni de test Android réel.
- **Équilibrage des niveaux (phase 4)** : `scripts/audit/balance_simulation.gd`
  (`--balance-sim`) simule les 128 niveaux avec les données réelles et quatre
  archétypes (`defensive`, `offensive`, `balanced`, `long_range`) ; il écrit
  `docs/balance-simulations.json`. Hypothèses explicites : 25 crédits
  d'amorçage (le budget réel de départ est 0), plafond de module `1 + niveau/3`
  (déblocage réel par récompenses), coût cumulé des récompenses, arrondi
  `ceil()` par ennemi (PV et dégâts avant rôle) et par partie du boss appliqué
  comme au runtime (espions et cœur non mis à l'échelle). `tools/balance_rules.py`
  centralise seuils et sources ; `tools/balance_overrides.py` recalcule les
  overrides (`--write`) et `tools/balance_matrix.py` fusionne les résultats
  dans `docs/balance-matrix.{md,csv,json}` : indice
  `D = P50(pression) × sqrt(P50(temps de destruction) / 120 s)`, repérage des
  extrêmes (`D > 5,5`, fin de campagne `D < 0,20` au-delà du niveau 60),
  groupes triples (`patternKey`, 8 groupes / 18 répétitions variées) et paires
  résiduelles documentées (14). Chaque niveau est chargé à sa rangée réelle
  `level_y` (`MapModel.level_center_y`) dans l'audit et la simulation.
  `Data/levels.json > balance.overrides` porte 62 corrections reproductibles
  (45 niveaux difficiles, 3 niveaux faciles tardifs, 18 variations, bornées
  [0,25 ; 4,0], plancher difficile ×0,30, niveau 17 à ×0,30) ;
  `LevelManager` expose `balanceOverride`,
  `EnemyLevelConfig._apply_balance_scales` applique les bornes,
  `EnemySystem.spawn_alien` transmet les échelles à `EnemyAlien.setup_alien`
  (avant `_apply_role`) et `BossController.setup` met à l'échelle les PV des
  parties. La Faille et les configurations sans override restent à 1,0.
  Résultat simulé (rejoué le 23 décembre 2026 avec la rangée réelle `level_y`
  et la correction de « RÉSIST. ») : D max 41,34 → 5,09 (D min/médiane/max
  0,06/1,77/5,09), plus aucun niveau au-dessus de 5,5, plus aucun niveau tardif
  sous 0,20, répétitions triples variées (14 paires résiduelles). La formule `ShipStats.resistance` (et son miroir
  `tools/balance_matrix.py`) ne compte plus les PV des boucliers
  (`round(hull)` seul). Tests ciblés : `--verify-progress` 373 contrôles
  et `--verify-enemies` 903, soit 15 suites **5 099** contrôles, 0 échec ;
  audit 128/128 (2 048 contrôles). Limite : modèle analytique déterministe,
  validation manuelle non faite.
- **Sauvegarde** : JSON `user://galaxy_siege_ship.json`, écriture atomique
  `.tmp`, secours `.bak`, validation `gs3.ship/1`, schéma `saveVersion` 6
  (migrations v1 à v5 → v6 : défi quotidien, configurations, rapports de
  combat et records, puis historique économique ajoutés), réparation
  persistante et lecture **transactionnelle**.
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
  (`WORLD_RENDER_SCALE_CAP = 5.0`). Les fonds 3× remplacés ci-dessus évitent
  les grands agrandissements flous.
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
- **Inventaire de la boutique** : `ShopOverlay._inventory_modules()` ne liste
  que les modules du stock (`location == "store"`) ; les modules installés
  dans le vaisseau n'apparaissent pas dans l'inventaire de la boutique et
  restent vendables depuis le hangar.
  Un inventaire vide affiche l'aide d'achat (`UI_SHOP_BUY_OR_DRAG`) et accepte
  le dépôt d'une carte.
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
  Sa grille s'ajuste à la fenêtre pour montrer les 20 niveaux et les 20 types
  ensemble, sans défilement (échelle 1:1 dans le rendu 2000 × 1700, réduite
  dans une fenêtre plus petite ; aperçu ×3 à droite).

- **Équilibrage des armes et modules (phase 2)** : `ShipStats.evaluate` et `tools/balance_matrix.py` partagent le même modèle réaliste : dégâts de synergie arrondis à l'entier (`max(1, round(base × bonus))`), recharge `max(1, floor(max(délai, 10) × échelle))` puis bonus de cadence `CABIN_1` (`int(cd − cd/4 × n)`, min 1), balles d'une salve espacées de 10 images (9 avec Feu concentré, puis bonus `CABIN_1`), cycle `recharge + (balles − 1) × espacement`. Le LASER chargé (niveaux 6-20) enchaîne `36` images de charge puis `18 + 6 × (niveau − 6)` images de faisceau, plafonné à 102 images au niveau 20 (auparavant 42 images dès le niveau 10) ; la matrice lit `Data/ship_modules.json` (variante B) et applique le plancher de PV de `ModuleCatalog._with_hp_progression`. La synergie Feu concentré applique sa remise de 10 % après le plancher de 10 images et réduit l'espacement des salves à 9 images. Le type 35 (Alien Gun) entre dans les récompenses à partir du niveau 20 (`fortune` 0,75, plafond 20) et dans les caisses ; le type 36 (Plasma) et les cabines `CABIN_1/2/3` restent premium sans achat IAP, signalés dans la matrice et exclus des classements de rendement jouable. La matrice calcule aussi les prix/PV réels des modules spéciaux 55/56/57, documente la formule CRAFTED et indique le niveau minimal des profils (budget cumulé et `minLimit`). Identités réelles : ROCKET = roquette lourde mono-cible qui cible le plus gros ennemi (pas de dégâts de zone), RAILGUN = trait perforant aligné, SCATTER = éventail non guidé à courte portée, TESLA = chaîne sans temps de vol. Capacités au-delà de 100 du grappin (max 101 par niveau) et croissance PV/capacité d'origine conservées. La parité avec `tools/balance_matrix.py` est verrouillée par `docs/ship-parity.json` (25 cas générés par `tools/ship_parity.py`, vérifiés par `check_docs.py` et confrontés à `ShipStats.evaluate` par 3 contrôles `--verify-ship` 310) ; elle a révélé et corrigé le multiplicateur Bouclier en réseau appliqué deux fois lorsqu'un bouclier touchait deux boucliers.

- **Retours visuels et confirmations (phases 7 à 9)** : le hangar anime le vaisseau sans dépendance lourde (halo des réacteurs, respiration de la sélection et du cercle de portée, éclats de montée et d'action), plafonne son redessin à 30 i/s et fige horloge et effets en mode rendu ; sa fiche remplace la ligne d'aide par l'écart réel de statistiques (`ShipStats.format_delta`) du module du stock sélectionné. La boutique ajoute les écarts colorés de la fiche face au meilleur module possédé du même type (reload inversé, aucun écart à niveau égal) et une confirmation modale YES/NO avant achat ou vente ; l'atelier compare l'aperçu au meilleur module type 50 possédé et demande confirmation avant fabrication. Les actions réussies émettent des éclats courts (achat, vente, fabrication). Les helpers partagés vivent dans `scripts/ui/screen_fx.gd` (pulsation, progression, éclats, panneau de confirmation) ; les API directes `_purchase_item`, `_sell_module` et `craft()` restent immédiates. Confirmation : souris, tactile, clavier (flèches/Tab, Entrée/Espace, Échap) et manette (A/B, croix). 6 libellés EN/FR/RU (386 clés), 19 contrôles `--verify-hangar-ui` et 18 `--verify-progress` dédiés ; effets nuls au repos, donc rendus de référence inchangés.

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

Les 13 JSON reformulés portent les schémas `reborn.*` et sont produits par
`tools/reformulate_data.py` (déterministe, idempotent). L'ancien convertisseur
`tools/convert_apk.py` a été retiré le 25 décembre 2026. `Data/generator_parts.json` et `Data/ship_modules.json`
complètent le catalogue, et `render_screens.json` n'est qu'une table de routes
de rendu (§4).

`--verify-data` contrôle **12 fichiers, 205 textures, 65 sons, 0 référence non
résolue**. Avertissements connus : 402 entrées `HISTORY:*`, 3 textures sans
sprite et 1 animation sans sprite.

### Bordures de décor : une seule source HD

Les quatre bordures de décor sont servies par les textures HD de
`assets/sprites/hd/` : `Space_StarB` (texture 25) et `Space_StarF` (texture 27)
sont des créations originales de `tools/build_original_world_art.py` (champ
d'étoiles sur fond bleu pur (0, 0, 255), frondaisons bleues périodiques avec
bordure exacte, versions HD et 1x) depuis le 22 décembre 2026, tandis que
`Pic_grid` (94) et `Pic_mapLine` (95) restent ré-exportés par
`tools/build_hd_sprites.py`. C’est l’unique producteur de ces textures. `HangarAssets.hd_sprite_texture()` est leur seul
propriétaire (la carte y accède via l’accès générique `HangarAssets.texture()`) :
`SceneView` dessine `l1`, `l2` et `grid` à leur taille logique d’origine
(256 × 256, 64 × 64), et `MapOverlay` dessine la ligne des liens.
`tools/build_original_world_art.py` donne à `Space_StarF` (texture 27) un
raccord périodique exact (somme de sinus de fréquences entières, flou
gaussien périodique par FFT, dernière colonne et dernière ligne copiées de la
première) : le raccord `l2` est mesuré à 0 par `--verify-screens`, sous
l'écart interne ; le manifeste HD marque ce record `seamless`. `SceneView` découpe chaque tuile `MFillSprite` au cadre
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

Les anciens outils `tools/sync_export_assets.py`, `tools/convert_apk.py` et
`tools/build_generator_assets.py` ont été retirés le 25 décembre 2026 : ils
dépendaient de `apk-work/`, absent du dépôt. Les générateurs produisent les
assets procéduraux à partir des données et sources conservées.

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
"$GODOT" --headless --path . -- --balance-sim
```

Analyses d'équilibrage et de poids (reproductibles, sans modifier les ressources) :

```bash
python tools/balance_overrides.py    # vérifie/regénère Data/levels.json > balance.overrides (--write)
python tools/balance_matrix.py      # docs/BALANCE-MATRIX.md, balance-matrix.csv/.json
# (lit docs/balance-simulations.json produit par --balance-sim)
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

Résultat de référence (rapports du 23 décembre 2026) : toutes les suites
passent, 0 échec.

| suite | contrôles |
| --- | ---: |
| `--verify-ship` | 338 |
| `--verify-hangar-ui` | 456 |
| `--verify-game` | 1189 |
| `--verify-farm` | 192 |
| `--verify-progress` | 373 |
| `--verify-screens` | 694 |
| `--verify-ui-geometry` | 69 |
| `--verify-modules` | 59 |
| `--verify-map-nav` | 123 |
| `--verify-crystal-return` | 275 |
| `--verify-reward-recovery` | 71 |
| `--verify-user-path` | 134 |
| `--verify-audio` | 130 |
| `--verify-enemies` | 903 |
| `--verify-generators` | 93 |
| **Total** | **5 099** |

`--verify-data` passe aussi : voir §3. L'audit des niveaux passe **128/128**
(**2 048** contrôles). Les rapports des suites sont écrits dans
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

Le rapport du 20 décembre 2026 donne **11/11 OK** (`report.ok = true`,
`rawOk = true`, aucune erreur) : 1 scène passe sous les seuils et 10 écarts
connus sont documentés dans `knownDifferences` de `Data/render_screens.json`
(source unique lue par `tools/compare_renders.py` et
`scripts/menu/screens_renderer.gd`) et acceptés uniquement lorsqu'ils dépassent
les seuils tout en restant sous leurs plafonds `maxMeanAbs` / `maxPctOver16`
(publiés dans `knownDifferenceLimits`). Les dix écarts connus bornés sont :
`hangar` (`meanAbs` 4,146 ; `pctOver16` 6,095 % ; plafonds 4,40 ; 6,50 %),
`mapScene` (17,158 ; 89,183 % ; 17,50 ; 90,00 %), `trophyRoom` (3,913 ; 8,132 % ;
4,20 ; 8,80 %), `shop` (9,860 ; 17,524 % ; 10,10 ; 18,20 %), `settings` (5,537 ;
13,035 % ; 5,60 ; 13,50 %), `craft` (4,421 ; 9,268 % ; 4,80 ; 10,00 %),
`level1` (48,270 ; 41,173 % ; 49,50 ; 44,00 %), `mainMenu` (4,228 ; 6,939 % ;
4,60 ; 7,60 %), `recordsRoom` (12,096 ; 11,148 % ; 12,50 ; 11,50 %) et
`details` (4,109 ; 8,351 % ; 4,40 ; 8,70 %). Les
écrans `mapScene`, `trophyRoom`, `shop`, `settings`, `craft` et `level1` ont
aussi un écart connu depuis le 18 décembre 2026 parce que leurs décors de
scène SWF dessinaient les anciennes planètes de fond `Space_p1/p2/p3`,
remplacées par les planètes redessinées sur une base commune, puis régénérées
par IA le 20 décembre 2026 (images originales, voir
`docs/ART-INSPIRATION-APK.md`) ; leurs références gardent les anciennes
planètes du SWF et les plafonds de `craft` et `level1` sont relevés en
conséquence. Le
terrain de jeu utilise depuis le 22 décembre 2026 les atlas originaux de
`tools/build_original_world_art.py` (masques d'autotile et motifs
périodiques), à la place des atlas hérités lissés par
`tools/smooth_terrain_tiles.py` (contours continus, coins arrondis, lobes
fondus dans le bord) : l'écart connu `level1` et ses plafonds sont mis à
jour, et sa référence garde les anciens bords à coins à 90°. Les châssis de modules régénérés à coins vifs le 18 décembre 2026
(`tools/build_module_bases.py`) ajoutent un petit écart sur `hangar`, `shop`
et `level1` : leurs plafonds sont relevés en conséquence et leurs références
gardent les anciens châssis. Les captures fraîches du 19 décembre 2026
intègrent les animations d'arrière-plan (nébuleuses, étoiles filantes,
aurore, météores, poussière, braises) dont la phase varie selon l'instant de
capture, ainsi que le résumé chiffré du vaisseau ajouté au hangar et le bouton pause ajouté au HUD le 19 décembre 2026 : les écarts
et plafonds de `mapScene`, `trophyRoom`, `hangar`, `craft`, `shop` et `level1`
sont mis à jour dans `Data/render_screens.json` et le rapport de comparaison
régénéré le 19 décembre 2026. Les planètes de carte et de fiche (`Pic_mapStar`)
régénérées par IA le 19 décembre 2026 ajoutent un écart connu sur `mapScene` et
`details` (la référence garde les anciennes planètes à plat) :
`Data/render_screens.json` et le rapport sont mis à jour en conséquence. Les
planètes de fond `Space_p1/p2/p3` régénérées par IA le 20 décembre 2026
(§4.4 de `docs/ART-INSPIRATION-APK.md`) mettent à jour les métriques des
décors concernés et les plafonds de `craft` et `level1` ;
`Data/render_screens.json`, le rapport et les références de jeu sont
régénérés le 20 décembre 2026. La
référence `mainMenu` restaurée est celle
d'avant la refonte à coins vifs et garde les anciens boutons rouges de la
scène, remplacés par les boutons sombres à icônes vectorielles le 18 décembre
2026, le bouton « Plus de jeux », retiré le même jour, et l'ancien vaisseau de
la scène, masqué car le fond en contient déjà un : elle n'est plus identique au
rendu généré.
Le seul autre écran reste sous les seuils : `winroom` (0,438 ; 0,143 %).
Passe du 22 décembre 2026 après remplacement des tuiles `Tiles_s1..s4`, des
décors `Space_StarB_pic`/`Space_StarF_pic` et des replis 1x des planètes
`Space_p1..p3` : `--render-screens=docs/renders/screens` (13 écrans, 0 échec)
puis `compare_renders.py --strict --threshold-pct 0.2` donnent **11/11 OK**
(`winroom` 0,438 / 0,143 % sous les seuils) ; plafonds ajustés pour `shop`
(13,9 / 35,0 % pour 12,82 / 33,82 %), `settings` (10,4 / 35,5 % pour
9,07 / 34,35 %), `craft` (9,0 / 30,5 % pour 7,78 / 29,18 %) et
`trophyRoom` (6,6 / 17,0 % pour 5,79 / 15,25 %) ; les autres restent sous
leurs plafonds (`hangar` 15,402 / 40,363 sous 16 / 42 ; `mapScene` 51,336 /
97,815 sous 52 / 99 ; `level1` 83,956 / 98,307 sous 90 / 99 ; `details`
35,370 / 78,140 sous 36,5 / 80 ; `recordsRoom` 12,096 / 11,148 sous 12,5 /
11,5 ; `mainMenu` 47,433 / 86,200 sous 48,5 / 88). Captures avant/après :
`docs/renders/replacement/`. `farm` et `modules` sont rendus sans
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

**Rendus de jeu.** `--render-game` produit les 36 captures de partie dans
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
# 1. Régénère les 36 captures ; les anciennes références ne bloquent pas.
"$GODOT" --path . -- --render-game=docs/renders/game --no-game-compare

# 2. Contrôle visuel des PNG de docs/renders/game/, puis fige les captures
#    listées par le rapport (le dossier contient d'autres PNG, hors rapport).
for name in $(grep -o '"file": "[^"]*"' docs/renders/game/render-report.json \
    | cut -d'"' -f4); do
  cp "docs/renders/game/$name" docs/renders/game/baseline/
done

# 3. Relance la comparaison : toutes les captures doivent rester sous le seuil.
"$GODOT" --path . -- --render-game=docs/renders/game
```

`golden-report.json` doit donner `"ok": true` : pour chacune des 36 captures,
`"diff"` reste sous le seuil 0,002 et `"changedPixels"` compte les pixels
différents au-delà de 16 niveaux par canal. En pratique, après refonte des
références, la plupart des captures retombent à 0 pixel ; un léger bruit de
rendu (GPU, arrondis) peut laisser quelques pixels isolés sous le seuil par
capture (constaté le 22 décembre 2026 : `level1-combat` 159 px pour un diff de
0,000404, `level1-flight` 18 px pour 0,000046) sans faire échouer la passe.
Un écart au-dessus du seuil sur une seule capture fait échouer la passe (code
de sortie 1) : la capture n'est pas déterministe, ou une référence n'a pas
été copiée. `baseline/` doit contenir
exactement les captures du rapport : supprimer la référence d'une capture
retirée. Versionner ensemble les captures, `baseline/` et le rapport. La
Les rendus forcent la langue `default` sans la persister : les captures ne
dépendent pas de `user://galaxy_siege_locale.json`.

**Captures de contrôle des correctifs visuels.** Le harnais
`tools/capture_control_fixes.tscn` produit sept PNG 820 × 480 et
`docs/renders/control/capture-report.json` : bandeau de vague centré
(`wave-banner.png`), historique des cristaux sous CLOSE
(`records-history.png`), Faille sans jauge de carburant (`farm-hud-fr.png`),
confirmation d'extraction FR et RU (`farm-extract-confirm-fr.png`,
`farm-extract-confirm-ru.png`), carte finale au repos sans Annuler
(`map-final.png`) et même carte déplacée avec Annuler (`map-panned.png`). Le
rapport vérifie le centre réel du bandeau, l'écart CLOSE/solde, le carburant
masqué en Faille, les textes FR/RU distincts et la visibilité des boutons de
carte. Lancer sans `--headless` :

```bash
"$GODOT" --path . res://tools/capture_control_fixes.tscn
```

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

Passe d'optimisation mesurée le 20 décembre 2026 sur la même RTX 4060
(1920 x 1200, 42 ennemis, graine 12345). Le banc `--bench-farm` restait plafonné
à 60 i/s par l'hôte (toutes phases autour de 16,7 à 17 ms) : la comparaison a
donc utilisé une sonde CPU fenêtrée sur `Performance.TIME_PROCESS` (médiane de
300 images après échauffement, audio Dummy, vsync coupé), dans les mêmes
conditions avant et après. Sur l'écran de Faille de référence (42 ennemis,
1 projectile, 10 effets, 245 draw calls) : `full_active` passe de 5,405 à
4,501 ms en médiane (moyenne 7,690 → 6,980 ms) et `draw_only` de 4,222 à
3,486 ms (moyenne 4,634 → 3,736 ms) ; `hud_only` de 1,943 à 1,623 ms ;
`controller_step_only` reste à 0,374 ms (0,373 avant). Les changements portent
sur des profils d'ennemis partagés sans copie profonde, une grille de variantes
et une liste de tuiles du terrain mémorisées par révision, des plans de dessin
de modules et une poussière d'étoiles mis en cache, des transformations
groupées pour les liens, réacteurs, champs de force, ennemis et effets, ainsi
que le gel du monde et du HUD pendant la pause. La dispersion entre passes est
plus large sur `full_active` (médianes de 4,50 à 5,08 ms selon la charge de
l'hôte, contre 3,38 à 3,57 ms en `draw_only`) ; cette passe ponctuelle utilisait
une sonde temporaire non conservée dans le dépôt. Les rendus `--render-game`
restent identiques au pixel près (30 captures, 0 pixel d'écart à cette date) et
`--verify-game` passe ses 1184 contrôles.

Passe ciblée terrain et poussière d'étoiles mesurée le 20 décembre 2026 sur la
même RTX 4060, avec une sonde fenêtrée temporaire (écran de Faille de démo,
graine 12345, mode rendu seul sans HUD ni ennemis, 1 200 images, vsync coupé,
audio Dummy, fenêtre demandée 1920 x 1080, fenêtre et viewport réels
1920 x 1061) : la préparation de `_draw` passe de 805–806 à 513–514 µs et
l'intervalle d'image médian de la vue de 1,85–1,86 à 1,40 ms (référence sans
dessin : 0,61–0,63 ms). La poussière d'étoiles passe de 338–340 à 54–55 µs de
préparation : les 26 cercles antialiasés (52 commandes) sont remplacés par
3 maillages de cercles préconstruits par rayon (0,7 / 0,95 / 1,2 px), réutilisés
avec translation et modulate ; la géométrie reprend les 64 segments et la
couronne de 1,25 px de `RendererCanvasCull::canvas_item_add_ellipse`, arrondis
float32 compris. Le terrain passe de 39–46 à 28–29 µs : les tuiles non nulles
restent dessinées par `draw_texture_rect_region` dans le même ordre et avec la
même formule de position (ce tracé garde la parité pixel sur tous les
alignements), mais la liste par colonne est compactée en tableaux plats
(lignes triées, bornes de colonnes) et les variantes d'autotile ne sont
recherchées qu'à la reconstruction. En mode poussière seule, l'intervalle médian
passe de 1,15–1,17 à 0,74–0,76 ms ; le mode terrain seul reste autour de
0,64 ms contre 0,61–0,63 ms sans dessin. La parité pixel du terrain et de la
poussière a aussi été contrôlée par comparaison directe avec l'ancien tracé en
cadrage étendu 1680 x 720 (marge latérale 150 px, `SIDE_PAD`) et après
incrément de `render_revision`, avec 0 pixel d'écart. La dispersion entre passes
est de quelques pour cent ; cette passe ponctuelle utilisait une sonde
temporaire non conservée dans le dépôt. Les rendus `--render-game` restent
identiques au pixel près (30 captures, 0 pixel d'écart à cette date) et `--render-screens`
avec `compare_renders.py` restent au même niveau.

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

### 4.7 Correctifs et perfectionnement du 19 décembre 2026

- **Audio — polyphonie** : `Audio` gère un pool global de 16
  `AudioStreamPlayer` au maximum et 3 voix simultanées par identifiant d'effet.
  Une quatrième demande du même identifiant coupe la voix la plus ancienne de
  cet effet, puis la plus ancienne du pool s'il est saturé ; `stop_sfx` libère
  toutes les voix de l'identifiant et `stop_all_sfx` annule aussi les effets
  différés (`schedule_sfx`) en incrémentant une génération de scène. Les
  vibrations restent facultatives via `game_haptics.gd`. `--verify-audio`
  passe à 123 contrôles (dont 3 voix par identifiant, vol, plafond 16 et arrêt
  ciblé).
- **Sauvegardes — export/import** : `ShipState.export_code()` produit
  `GS3-SAVE-1:<16 hex SHA-256>:<base64 déflaté>` (JSON interne
  `gs3-save-export`, version 1, borné à 4 Mio). `import_code(code, savePath)`
  vérifie préfixe, longueur, checksum, décompression et validation
  transactionnelle `ShipState.from_dict`, puis écrit de façon atomique en
  conservant `.bak` avant d'adopter le profil ; codes d'erreur `empty`,
  `format`, `checksum`, `invalid`, `save_failed`, `ok`. Côté interface,
  l'écran Réglages ajoute deux boutons discrets Exporter/Importer la
  sauvegarde (copie et lecture du presse-papiers, message d'état localisé
  EN/FR/RU, 6 clés UI, total 386 clés × 3 langues) ; un import valide demande
  une confirmation explicite avant de remplacer la progression (copie `.bak`
  conservée), un import invalide ou un presse-papiers vide ne modifie pas le
  profil. `--verify-ship` passe à 310 contrôles (dont 9 contrôles d'échange et
  migration v6) et `--verify-screens` à 681 (dont 12 contrôles UI d'échange,
  confirmation d'import et audit strict des nouveaux libellés).
- **Formats mobiles** : les tests 21:9 (2520 × 1080, largeur logique 1120,
  échelle uniforme 2,25) complètent les tests 20:9 sur les écrans hors partie,
  la zone sûre Android simulée avec encoche, la partie (campagne et Faille),
  le portail Faille et le hangar ; aucune déformation n'est acceptée.
- **Exports et licences** : `tools/check_export_hygiene.py`, appelé par
  `tools/verify_all.sh`, vérifie les 5 presets (exclusions, inclusions,
  cibles distinctes, icônes originales, identité Android) et signale les
  ressources commerciales encore dans `assets/`, les archives commerciales
  suivies et l'historique Git ; l'option `--strict` échoue tant que ces
  ressources restent présentes.
- **Limites** : ces vérifications sont headless ; aucun appareil Android,
  aucune écoute audio complète et aucune session humaine n'ont validé ces
  changements.

### 4.8 Correctifs ciblés du 20 décembre 2026

- **Écran de fin de mission refondu** : `scripts/game/win_panel_model.gd`
  calcule toutes les valeurs depuis la télémétrie réelle de `GameState` ou le
  rapport sauvegardé avec la récompense en attente (durée lue dans
  `report.frames`, jamais dans `state.time_frames` remis à zéro à la reprise ;
  précision `N/A` si 0 tir ; « — » pour un rapport hérité sans télémétrie ;
  ventilation exacte `crystalsBefore`/`lootCrystals`/`baseCrystals`/
  `performanceBonus`/`bossBonus`/solde final, modules vivants et butin).
  `scripts/game/game_win_skin.gd` dessine la fenêtre sombre à coins vifs
  (titre, secteur, tuiles de combat, objectifs, système, récompenses animées,
  cartes d'amélioration entièrement tactiles avec nom réel des options,
  aperçu du module, niveau avant → après, statistiques avant/après, coût et
  état disponible / trop chère / déjà possédée / indisponible, bouton primaire
  CONFIRMER L'AMÉLIORATION ou CONTINUER). Le HUD de combat n'est plus dessiné
  derrière la fenêtre et ne répond plus au pointeur ; un clic sur une carte ne
  sélectionne que la carte, le bouton primaire engage seul la récompense
  (`_claim_in_progress` et `_outcome_claimed` bloquent tout double crédit) ;
  au clavier/manette, le premier A/Entrée sélectionne et déplace le focus sur
  le bouton, le second confirme. L'ancienne chaîne `UI_WIN_*` compacte est
  remplacée par les libellés de la nouvelle hiérarchie (386 clés UI au total,
  EN/FR/RU) ; 38 contrôles `--verify-game` dédiés et l'audit visuel multilingue
  de `--verify-screens` couvrent les neuf cas demandés, l'héritage, la reprise,
  le HUD masqué et les ratios 4:3, 16:9, 16:10, 20:9, 21:9 et portrait ;
  `--verify-reward-recovery` passe à 70 contrôles. Les captures `victory`,
  `victory-single`, `victory-boss` et `defeat` ont été relues puis figées dans
  `docs/renders/game/baseline/` (36 captures, 0 écart).
- **Écrans 20:9** : la winroom étire l'art utile de l'animation 195 (754 px sur
  817, marge transparente exclue) sur toute la largeur logique, centre les
  textes et décale la croix, son halo et la zone cliquable `extra` vers le bord
  droit ; à 820×480 la référence est inchangée. L'atelier place les cristaux
  enfants des emplacements (`anim:145/146/147`) et leurs compteurs dans la
  gouttière centrale, tandis que les cristaux racine de la colonne d'ajout
  (`root-anim:145/146/147`) restent dans `extra` à droite.
- **Données et combat** : validation de sauvegarde renforcée (cristaux et
  ingénieurs ≥0, niveaux bornés, `maxCompleted` recalculé, modules fabriqués
  et `paidPrice` bornés, configurations validées par le catalogue avec
  statistiques recalculées, import AS3 transactionnel, modules débloqués
  filtrés catalogue/niveaux/dédoublonnés avec repli sur les modules de départ,
  conteneurs limités à -30/-20/0..43 avec liste `TYPE_ARRAY` exigée) ;
  `ShipStats.resistance = int(round(hull))` ne compte plus les PV des boucliers
  et `tools/balance_matrix.py` suit la même formule ; `docs/ship-parity.json`,
  `Data/levels.json` (62 overrides, 45 difficiles, 3 faciles tardifs, 18
  variations, plancher ×0,30), `docs/balance-simulations.json` et
  `docs/BALANCE-MATRIX.md` régénérés (D max 41,34 → 5,09) ; plafond
  `ENEMY_CAP = 130` documenté ; rendu du module lab N1–N20 complet ; cible du
  tutoriel hangar étape 1 sur le panneau STOCK ; ordre de dessin objectif →
  coque → ennemis → boss (espions et aliens moyens visibles au-dessus de la
  coque) ; captures ennemies `spy`, `shield-rays` et `boss-destruction`
  fidèles (11 captures, 0 échec).
- **Interface et audio** : cibles tactiles ≥32 px logiques (≥44 px rendus à
  l'échelle mobile) pour Passer tutoriel (32), CONFIGS (32), fermeture de
  l'historique records (32) et précédent/suivant (32, `HISTORY_CONTROLS_BOTTOM`
  40) ; `Audio.set_modal(true/false)` appelé symétriquement sur les
  confirmations et modales (réglages, records, boutique, atelier, popup
  conteneur) avec libération dans `_exit_tree`.
- **Captures de jeu** : `victory-boss` (niveau 3, boss à deux pièces, défaite
  réelle en trois paliers) vérifie que le panneau d'amélioration propose deux
  choix lisibles, que la récompense de boss (base + 2) est créditée et qu'un
  choix débloque le module en ajoutant les cristaux ; `--render-game` produit
  36 captures, 0 échec et 0 écart (`golden-report.json`), dont les quatre
  nouvelles captures des paliers 3 (`weapon-rocket-level15`, `-level15-flight`,
  `weapon-rocket-level20`, `-level20-flight`).
- **Documentation** : dates d'état au 20 décembre 2026 et build Windows au
  16 décembre 2026, placeholder `@@ROLE307@@` remplacé par 3 305,
  sous-compteurs F09/F10/F14/F17/F19/F20 alignés sur les rapports ;
  `tools/check_docs.py` et `tools/check_counters.py` OK ; 15 suites,
  **5 099 contrôles**, 0 échec. Passe du 23 décembre 2026 : écritures
  atomiques `UxState`/`Localizer`/`Audio` via `App.write_text_atomic` et pause
  audio sur `APPLICATION_PAUSED`/`RESUMED`, couvertes par `--verify-screens`
  (694) et `--verify-audio` (130) ; retrait du code vidéo mort de l'écran de
  chargement, `App.VERSION` alignée sur `0.10.0` et `tools/apktool.jar` sorti
  du suivi Git ; README, alignement documentaire et workflow GitHub Actions.
  Durcissement du 23 décembre 2026 : routeur transactionnel, validation des
  modules fabriqués, des prix payés et des configurations, `maxCompleted`
  recalculé, import AS3 transactionnel et drapeaux CLI de développement
  refusés hors build debug (28 contrôles `--verify-ship`, 2
  `--verify-progress`, 11 `--verify-screens`).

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

Le 25 décembre 2026, le même preset `Android AAB Release` et le script
`tools/export_android_aab.sh` ont exporté l'AAB release Reborn
`build/android/GalaxySiegeReborn-0.10.1-release.aab` (versionCode 1011,
versionName 0.10.1, 151 243 202 o, SHA-256
`35d03f1e0e4a0cf4d9df890c9a10b013a9bd13bdfedf938f6ef5dbe28b2b2f1f`, package
`galaxysiegereborn.apk`, nom affiché `Galaxy Siege: Reborn`) ; l'APK universel
`build/android/GalaxySiegeReborn-0.10.1-release.apk` (300 696 905 o, SHA-256
`9a4286d7072f7eefb3c6867c0d871f1c781eb17242417fc0471fd7f0b49ef780`) en est
dérivé avec `tools/export_android_apk.sh` et `bundletool` (`aapt` et `apksigner`
OK).

Le 18 décembre 2026, le même preset `Android AAB Release` et le même script
`tools/export_android_aab.sh` ont réexporté l'AAB de la nouvelle fiche Google
Play avec le code de version 1006. Cet AAB a été réexporté le 21 décembre 2026
depuis l'arbre courant : `build/android/GalaxySiegeReborn-0.10.0-release.aab`
(159 132 753 o, SHA-256
`af0e167231b63bdb7b9b04fcb4306977b2b4058e45471b8b3de9f71c6999cdca`,
package `galaxysiegereborn.apk`, nom affiché `Galaxy Siege: Reborn`, versionCode
1009 (1000 et 1001 étaient déjà utilisés sur Google Play ; 1002 à 1008 ont
servi aux exports précédents), versionName 0.10.0). Contrôles statiques de
l'AAB : `bundletool validate`, `jarsigner -verify`, manifeste (`versionCode=1009`,
package `galaxysiegereborn.apk`, label `Galaxy Siege: Reborn`, minSdk 24,
targetSdk 36, `screenOrientation=11`, `allowBackup=false`). Le contenu embarqué
de l'AAB 1009 porte 151 scripts `.gdc`, 28/29 fichiers `Data` identiques aux
sources (`Data/render_screens.json` exclu), `Data/ui_texts.json` à 386 clés
par langue EN/FR/RU, `Data/ui/recordsRoom.json` avec retour 72 × 52 et croix
`CLOSE_RECT`, `Data/ux_texts.json` à 101 clés par langue, `skills-lock.json`
absent, `assets/video/loading.ogv` (1 691 976 o), `assets/sprites/turrets/manifest.json`
identique à la source avec 67 textures de tourelles importées (67 `.ctex`),
les 41 PNG du kit lance-roquettes (20 roquettes, 20 boîtiers, flamme plasma)
importés (41 `.ctex`, 82 entrées `roquette_*`), la texture importée de
`GA_cell` identique à la source, sans script de test, renderer ni
`screen_layout_audit` ; il inclut le rapport de combat détaillé, les objectifs
secondaires et le bonus de performance, les records personnels et de carrière
persistants (sauvegarde v6 avec historique économique), les panneaux de fin
victoire/défaite à 6 lignes, l'écran records enrichi, la polyphonie audio
(16 voix), l'export/import de sauvegarde, le cadrage 21:9, l'écran de chargement
vidéo avec son délai de secours (splash Godot désactivé), le tutoriel
multilingue EN/FR/RU, les correctifs du parcours utilisateur et des écrans
mobiles, le retrait du bouton « Plus de jeux » et du code mort RetroUI/demo,
les effets du kit de tourelles 60/61/62, la tuile HD `GA_cell` sans lettre H,
l'atelier des modules à 20 niveaux visibles, le kit lance-roquettes complet,
la migration du dossier `user://` depuis « Galaxy Siege 3 » et les correctifs
d'audit du 21 décembre (projectile CABIN_2 consommé au contact, musique de
récompense restaurée, minuterie d'extraction Faille en temps simulé, rebase
des effets, noms localisés, tutoriel hors arbre). La notice
`VFX Free Pack/README.md` reste exclue du preset release et de l'AAB (contenu
source retiré le 25 décembre 2026). Aucun appareil ou
émulateur n'a permis de l'exécuter ; la clé reste la clé de test locale. L'APK
universel `build/android/GalaxySiegeReborn-0.10.0-release.apk` (256 978 677 o,
SHA-256 `d9f6803de466f218ef8a2b67d2aeb9d0832e32cffb84b04e7808d811e4bcc94f`,
package `galaxysiegereborn.apk`) reste présent ; il est dérivé de l'AAB
précédent (versionCode 1005), n'a pas été régénéré pour le code 1009 et a été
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
différent de la source courante : 13 160 o, SHA-256 `8515f5b2ec70dcc21fe6feb2a1e7f66652cc304e401c70e7e3775644be0f82f8`)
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


