# Inspiration d'art : les APK décompilés (19 décembre 2026)

Relecture visuelle des trois APK présents dans le dépôt pour choisir des
références et préparer des régénérations par IA. Les images des APK restent
sous droits (voir `THIRD_PARTY_NOTICES.md`) : elles servent uniquement de
référence de composition, de lumière et de matière. Une image régénérée doit
être originale, sans pixel recopié, sans logo ni vaisseau reconnaissable.

| Source | Emplacement | Volume utile |
| --- | --- | --- |
| Space Arena 3.35.0 (HeroCraft) | `space-arena-assets/` | 3 533 entrées, 3 334 fichiers uniques |
| Galaxy Siege 2 (MyPlayYard) | `apk2-work/decompiled/` | 617 PNG, 503 SVG, 58 MP3 |
| Galaxy Siege 3 (MyPlayYard) | `apk-work/` + `assets/` | 205 textures, 766 frames, 289 symboles |

Pour parcourir les images de Space Arena, ouvrir `space-arena-assets/gallery.html`
dans un navigateur : galerie miniature filtrable, sans serveur.

## 1. Space Arena : la référence principale

3 533 entrées pour 3 334 fichiers uniques après dédoublonnage : 2 243
sprites (2 143 fichiers), 916 textures (895), 331 ressources Android (315),
36 maillages (33) et 7 polices. Côté contenu : 83 noms de vaisseaux de base
(variantes `_peace` comprises) et 319 sprites de skins, 33 portraits de
pilotes, 72 icônes de modules au format `NxM` (73 noms avec `back16x9`, qui
est un fond).

Ce qui est inspirant : un rendu 3D pré-calculé, une lumière directionnelle
nette, du métal sombre avec des accents cyan et orange, et des silhouettes
lisibles même en petit. Cela complète bien l'identité « Reborn » actuelle
(panneaux sombres, coins vifs, planète orange de `fonddujeu.png`).

### 1.1 Planètes, espace et ambiances

| Asset | Chemin | Ce qu'il montre | Piste de régénération |
| --- | --- | --- | --- |
| `Loadingscreen_bg` (1024²) | `space-arena-assets/main/sprites/Loadingscreen_bg_-73645213452.png` | Limbe bleu d'une planète vu de l'orbite, halo atmosphérique | Fond de chargement, décor de carte |
| `Back_loading` / `Back_loading_2` (1536×2048) | `space-arena-assets/scenes/textures/Back_loading_2.png` | Bombardement orbital : planète fissurée par une explosion orange, flotte de vaisseaux jaunes au premier plan | Illustration de chargement ou de fin (`BG_theend`) |
| `decor_planet_banner_3` (400×390) | `space-arena-assets/main/sprites/decor_planet_banner_3_-91921443365.png` | Planète en croissant, terminateur net, liseré bleu | Fiches Détails et planètes de carte |
| `planet_01` (402×759) | `space-arena-assets/main/textures/planet_01_-51634705942.png` | Géante gazeuse à moitié dans l'ombre | Planètes de carte |
| `decor_destoyedplanet` (536×576) | `space-arena-assets/main/sprites/decor_destoyedplanet_-26750820985.png` | Lune éclatée avec débris | Planète verrouillée ou détruite |
| `decor_banner_nightplanet` (1024×853) | `space-arena-assets/main/sprites/decor_banner_nightplanet_580748202472.png` | Face nuit d'une planète, lumières dorées | Fond de carte |
| `CosmosTile` (1024²) | `space-arena-assets/main/sprites/CosmosTile_298884118318.png` | Fond spatial sombre et sobre | Fond de tuile |
| `Elegance_03` (1024²) | `space-arena-assets/main/textures/Elegance_03_235986064932.png` | Anneau noir et rose, trou noir stylisé | Effet de boss ou de saut |
| `BannerBack1/3` (980×435) | `space-arena-assets/main/sprites/BannerBack1_467067211465.png`, `.../BannerBack3_-83264070668.png` | Nébuleuses bleue et rouge | Bandes de décor, fonds d'écran |
| `BannerBack5` (985×440) | `space-arena-assets/main/textures/BannerBack5_856257867867.png` | Nébuleuse verte étoilée | Bande de décor |
| `starkiller` (785×777) | `space-arena-assets/main/sprites/starkiller_-31474066739.png` | Station sphère blindée à lumières rouges | Base ennemie de niveau 10 |

### 1.2 Vaisseaux et bannières

| Asset | Chemin | Ce qu'il montre |
| --- | --- | --- |
| `Elk_banner` (800×641) | `space-arena-assets/main/sprites/Elk_banner_-26752890767.png` | Frégate sombre à moteurs cyan |
| `ElkMk2-3d` (512×427) | `space-arena-assets/main/sprites/ElkMk2-3d_-59803267714.png` | Vue trois quarts, métal bleu nuit |
| `Falcon_banner` (705×470) | `space-arena-assets/main/sprites/Falcon_banner_915883639690.png` | Vaisseau plat à bandes jaunes |
| `Acolyte_3d` (701×470) | `space-arena-assets/main/sprites/Acolyte_3d_657849143832.png` | Chasseur gris et rouge |
| `Vulture_3d` (962×700) | `space-arena-assets/main/sprites/Vulture_3d_-61575002452.png` | Appareil anguleux vert et jaune |
| `Banner_ship1` (514×330) | `space-arena-assets/main/sprites/Banner_ship1_-65032280888.png` | Vaisseau-usine à réacteurs rouges |

Ces rendus sont la meilleure référence pour un vaisseau « vitrine » (écran de
chargement, bannière de boutique) ou pour les vaisseaux ennemis.

### 1.3 Modules et icônes

72 icônes de modules au format `NxM`, dessinées en 3D avec châssis métallique,
boulons et cœur lumineux. Notre hangar possède déjà des modules HD redessinés
(`cockpit.png`, `laser6..10.png`, `railgun_tier1..3.png`,
`scatter_tier1..3.png`, `tesla_tier1..3.png`…) : ces assets servent
de contrôle de style, pas de remplacement direct. Les neuf tourelles 60/61/62
ont été générées en vue de dessus le 20 décembre 2026 avec le modèle d'image
Gemini via l'outil de génération d'images, sur fond vert chroma retiré
localement (détourage alpha, réduction LANCZOS, 512 px de large), dans cette
veine (contour sombre, blindage cel-shaded, lueurs cyan, orange et violette).
Art original : aucun pixel des APK n'est réutilisé et aucun logo n'est repris.
La chaîne de détourage et de recadrage est archivée dans
`tools/postprocess_extension_turrets.py` avec les prompts des neuf rendus.

Exemples : `Shield2x2_-30320269588.png`, `Reactor4x4_313197424449.png`,
`Laser_2x4_710077634803.png`, `Engine2x3_-32789081755.png`,
`WarpEngine2x2_-17686725968.png`, `Repairbay2x2_-35956139640.png`,
`SentryLaser1x1_624785935238.png`, `FusionTurret4x4_-80651812237.png`,
`Railgun_2x2_01_-62611836385.png`, `PointDefense2x2_-10610051099.png`,
`Ballistic3x3_248189947259.png`, `Solar3x3_763474867658.png` (tous dans
`space-arena-assets/main/sprites/`).

### 1.4 Portraits, interface, effets

- **Pilotes** : `space-arena-assets/pilots/sprites/avatar_pilot_01..33` (33
  portraits 3D) et surtout `space-arena-assets/avatars/textures/char_01_tex_…`
  à `Char_08_tex_…` (8 planches 1024² de personnages 3D : têtes, tenues,
  membres). Référence pour les portraits `UI_*_portr` du jeu, encore en aplat
  vectoriel : `UI_map_portr` (78) est dessiné sur la carte, `UI_eng_portr`
  (156) sur l'atelier quand un module est sélectionné (`craft_skin.gd`) ;
  `UI_hang_portr` (115), `UI_shop_portr` (166) et `UI_mech_portr` (167)
  existent en HD mais ne sont plus dessinés (fiche du hangar sans portrait,
  HUD de boutique remplacé).
- **Interface** : `BasicWindow_395209736871.png` (bouton vertical clair
  arrondi), `BannerBackSliced_728429491957.png` (cadre carré arrondi blanc,
  9 parties), `FrameGradient_677370197899.png` (contour de pilule verticale),
  `OfferInternalCell_464062931373.png` (carte carrée claire à coins
  chanfreinés) et `GreyGlowBackground_684579534780.png` (panneau sombre à
  liseré cyan et coins métalliques, proche de nos panneaux sombres).
- **Icône d'application** : `space-arena-assets/apk-res/mipmap-xxxhdpi-v4/app_icon.png`
  (192²) : un vaisseau coupé en deux, moitié coque, moitié grille de modules
  allumés. Idée forte, directement liée à notre hangar.
- **Effets** : `Explosion_001_163734631427.png` (`duplicateassetisolation/textures/`),
  `ExplosionBlue_86.png` et `Smoke03_4096_74.png` (`scenes/textures/`),
  `Lightning_606349127451.png`, `BattleVictoryDecorLight_-43860629865.png`
  (halo de victoire doré, 1024²).

## 2. Galaxy Siege 2 : compléments ciblés

617 PNG, 503 SVG, 58 MP3 et 1 JPG dans `apk2-work/decompiled/`. La plupart des
éléments sont des versions antérieures de ceux de Galaxy Siege 3. Cinq
pièces sortent du lot :

| Asset | Chemin | Intérêt |
| --- | --- | --- |
| Fin cinématique | `apk2-work/decompiled/sprites/DefineSprite_40_BG_theend/1.png` | Silhouettes humaines dans un hangar traversé par la lumière : bonne base pour une fin illustrée |
| Planète de victoire | `apk2-work/decompiled/sprites/DefineSprite_582_BG_win_planet/1.png` | Arc de planète bleue couvert de cristaux |
| Planète de glace | `apk2-work/decompiled/sprites/DefineSprite_100_GA_bg_planet2/1.png` | Planète bleue tourbillonnante, lisible en petit |
| Fond de boss | `apk2-work/decompiled/sprites/DefineSprite_584_Boss_bg/1.png` | Masse organique verte, contraste avec les fonds spatiaux |
| Titre et modules | `apk2-work/decompiled/sprites/DefineSprite_410_Title_title/1.png`, `.../DefineSprite_337_Title_mod_1/1.png` à `DefineSprite_399_Title_mod_9/1.png` et `DefineSprite_345_Title_mod_10/1.png` | Logo et pièces du vaisseau titre |

## 3. Galaxy Siege 3 : ce qui reste à moderniser

L'art d'origine est déjà intégré (205 textures, 766 frames, 289 symboles,
65 MP3). Les éléments encore proches du style Flash, par ordre d'intérêt :

1. `DefineSprite_568_Pic_mapStar` (7 planètes, 499² en HD) : planètes de la
   carte et de la fiche Détails. Forme circulaire simple, cadrage constant,
   aucune animation à refaire. **Meilleur premier lot.**
2. `assets/icons/*` : l'icône actuelle vient de l'APK (vaisseau blanc et
   chiffre « 3 » de MyPlayYard), inadaptée à la fiche « Galaxy Siege Reborn ».
3. `UI_map_portr` et `UI_eng_portr` (carte et atelier) : portraits encore en
   aplat ; `UI_hang_portr`, `UI_shop_portr` et `UI_mech_portr` ne sont plus
   dessinés mais restent dans les assets HD.
4. `DefineSprite_981_BG_theend` : fond de fin en HD mais au trait d'origine.
5. `Space_p1..3` : planètes de fond (l'anneau de `Space_p1` et les rendus de
   partie rendent ce lot plus coûteux).

## 4. Lot prioritaire proposé

| Priorité | Cible | Référence d'inspiration | Contraintes techniques | Gain |
| --- | --- | --- | --- | --- |
| 1 | 7 planètes `Pic_mapStar` | `decor_planet_banner_3`, `planet_01`, `decor_destoyedplanet` | 499×499 RGBA, disque centré sur ~88 %, alpha circulaire, pas de texte | Carte et fiche Détails |
| 2 | Icône de l'application | `apk-res/.../app_icon.png` + `fonddujeu.png` | Carré 1024, emblème dans les 62 % centraux, plein cadre, sans texte | Fiche Play et lanceur |
| 3 | Portraits `UI_map_portr` et `UI_eng_portr` | `pilots/sprites/avatar_pilot_01..33`, `avatars/textures/char_01..08` | Cadre logique 59×80, PNG HD 468×636 (460×636 pour l'atelier), fond sombre uni | Carte, atelier |
| 4 | Fin de niveau (`DefineSprite_981_BG_theend`) | `Back_loading_2`, `BG_win_planet` | Format 16:9, zone centrale libre pour les boutons (`winroom_geometry.gd`) | Écran de fin |
| 5 | Planètes de fond `Space_p2/p3`, effets | `Loadingscreen_bg`, `Elegance_03`, `Explosion_001` | Reprendre les masques alpha existants ; `game_view.gd`, `map_skin.gd`, `details_backdrop.gd` | Ambiance générale |

### 4.1 Identité des 7 planètes à conserver

| Frame | Thème actuel | Prompt court |
| --- | --- | --- |
| 1 | Océan et forêt | Deep teal oceans, emerald continents, white cloud swirls |
| 2 | Lave | Charcoal basalt crust, glowing red-orange lava rivers |
| 3 | Désert | Ochre sandstone plateaus, brown highlands, glowing yellow veins |
| 4 | Monde sombre | Deep violet and charcoal, pale mauve streaks, faint lilac rim |
| 5 | Cratères magenta | Magenta and violet surface covered with dark round craters |
| 6 | Géante orange | Rust-red and orange gas giant with diagonal storm bands |
| 7 | Vert et jaune | Olive-green terrain with bright chartreuse and golden patches |

### 4.2 Prompts prêts à l'emploi

Planètes (remplacer la dernière phrase par le thème du tableau ci-dessus) :

```text
Original game art, square 1:1 image: one single planet sphere, perfectly
centered, filling about 88% of the frame, isolated on a pure solid black
background (#000000), no stars, no nebula, no outer glow, no ring, no moon,
no text, no watermark. Stylized semi-realistic digital painting of <THÈME>.
Soft 3D lighting from the upper left, darker toward the lower right, crisp
clean circular silhouette, rich surface detail, 2D strategy game planet icon
that stays readable at small size.
```

Traitement après génération (`tools/build_ai_assets.py`) : détourer le disque
(seuil sur le noir, masque circulaire adouci sur 1 à 2 px), recadrer au carré,
réduire à 499×499 en alpha prémultiplié, vérifier sur fond sombre qu'aucun
liseré noir ne reste, puis remplacer
`assets/sprites/hd/DefineSprite_568_Pic_mapStar/1.png` à `7.png` et mettre à
jour l'entrée `space:96` de `assets/sprites/hd/manifest.json`.

Icône (variante « planète orange et vaisseau », à comparer à une variante
« grille de modules » inspirée de l'icône Space Arena) :

```text
Original mobile game app icon illustration, square 1:1, full-bleed. Flat
vector sci-fi art style with rich gradients and bold clean shapes, strong
readable silhouette. Main emblem centered and contained in the middle 62% of
the canvas: a huge glowing orange gas planet with swirling darker bands, and in
front of it a dark indigo-black silhouette of a blocky modular spaceship with
a small antenna and a bright cyan engine glow, flying toward the right. Deep
navy and dark purple space around, scattered tiny stars and embers, subtle
warm orange rim light. High contrast, cinematic, crisp. No text, no letters,
no numbers, no border, no rounded frame, no watermark, no copyrighted
characters.
```

### 4.3 Vérifications après intégration

- Planètes : remplacer `assets/sprites/hd/DefineSprite_568_Pic_mapStar/1.png`
  à `7.png` (lus par `map_skin.gd` et `details_backdrop.gd` via
  `HangarAssets.texture(96, frame)`), régénérer `docs/renders/screens`
  (`--render-screens=docs/renders/screens`), puis relancer
  `python tools/compare_renders.py --strict --threshold-pct 0.2 --force --note '...'`.
  Ajuster les plafonds et les raisons de `mapScene` et `details` dans
  `Data/render_screens.json`, puis `--verify-screens`, `--verify-map-nav`,
  `--verify-progress` et `python tools/check_visual_guard.py`. Mettre à jour
  `assets/sprites/hd/manifest.json` (entrée `space:96`), `docs/ASSET-INVENTORY.md`
  et `docs/audit/VISUAL.md`. Si `tools/build_hd_enemy_assets.py` est relancé,
  il ne doit pas écraser les planètes régénérées (même garde que `space:28..30`).
- Icône : adapter `tools/build_export_icons.py` (source originale au lieu de
  l'APK). Garder les noms et tailles exacts consommés par `export_presets.cfg`
  (`application/icon`, `launcher_icons/*` : `icon_192.png` 192², `icon_200.png`
  200², `icon.ico` multi-tailles, `icon_adaptive_foreground.png` et
  `icon_adaptive_background.png` 432²) et vérifiés par `tools/check_docs.py`.
  Mettre à jour `THIRD_PARTY_NOTICES.md` §3 et `docs/STEP8.md`.
- Noter dans le manifeste : outil, date, prompt, références d'inspiration,
  mention « image originale générée, aucun pixel repris ».

### 4.4 Planètes de fond (`Space_p1/p2/p3`, 20 décembre 2026)

Les trois planètes de fond des décors SWF et de la vue de jeu sont
régénérées par IA avec les mêmes contraintes que `Pic_mapStar` : image
originale sur fond noir pur, sphère centrée, aucun texte, aucune étoile.

| Texture | Source | Prompt court | Sortie |
| --- | --- | --- | --- |
| `Space_p1` (28) | `space_p1.jpg` (1248 × 832) | Planète bleu pétrole et turquoise à bandes nuageuses, large anneau doré vu de profil bas, fond noir pur | 728 × 476, globe et anneau détourés séparément |
| `Space_p2` (29) | `space_p2.jpg` (1024 × 1024) | Géante gazeuse ambre et cuivre, bandes crème et rousse, grande tempête tourbillonnaire, fond noir pur | 952 × 952, disque de 900 px |
| `Space_p3` (30) | `space_p3.jpg` (1024 × 1024) | Géante violette et rosée, bandes indigo, calotte polaire claire, fond noir pur | 976 × 952, disque de 900 px |

Traitement (`tools/build_background_planets.py`) : `Space_p1` combine un
masque elliptique opaque pour le globe et un masque de luminance (seuils 9 à
52) pour l'anneau et son halo ; `Space_p2` et `Space_p3` recadrent la sphère
mesurée sur la source puis appliquent un masque circulaire adouci de 900 px
avec prolongement des couleurs de bord. Les dimensions, les tailles
logiques (`Data/textures.json`) et les entrées `space:28..30` du manifeste
HD sont conservées ; `source: "ia"` y est ajoutée.

Vérifications : `--render-screens=docs/renders/screens`, puis
`python tools/compare_renders.py --strict --threshold-pct 0.2 --force`
(plafonds de `craft` et `level1` relevés dans `Data/render_screens.json`),
références `docs/renders/game/baseline/` refaites après
`--render-game=docs/renders/game --no-game-compare`, puis `--verify-screens`,
`--verify-map-nav`, `--verify-progress` et `python tools/check_visual_guard.py`.
Voir `docs/audit/VISUAL.md` et `docs/TECHNICAL.md`.

## 5. Ce qui n'est pas retenu

- Modules, tourelles et châssis : déjà redessinés en HD, rien à reprendre.
- Ennemis et boss : animations et boîtes englobantes verrouillées par les
  tests ; à traiter comme un lot dédié.
- Noms et designs reconnaissables de Space Arena (`TIE_Fighter`,
  `StarDestroyer`, logo) : à ne jamais reprendre.

## Statut

Étude et intégration terminées le 19 décembre 2026 ; planètes de fond
régénérées par IA le 20 décembre 2026.

- **7 planètes** (`p1.jpg` à `p7.jpg`) générées par IA à partir des prompts du
  §4.2, détourées et normalisées par `tools/build_ai_assets.py`, puis
  installées dans `assets/sprites/hd/DefineSprite_568_Pic_mapStar/1.png` à
  `7.png` ; l'entrée `space:96` du manifeste HD porte `source: "ia"`.
- **Planètes de fond** (`Space_p1/p2/p3`) : images originales générées par IA
  le 20 décembre 2026 (§4.4), sources `docs/art-sources/space_p1.jpg` à
  `space_p3.jpg`, normalisées par `tools/build_background_planets.py` ; les
  entrées `space:28`, `space:29` et `space:30` du manifeste HD portent
  `source: "ia"`. Rendus `docs/renders/screens/`, `docs/renders/game/` et
  `docs/renders/game/baseline/` régénérés ; plafonds et raisons des décors
  concernés mis à jour dans `Data/render_screens.json`.
- **Icône** : variante « planète orange et vaisseau » retenue (la variante
  « grille de modules » n'est pas retenue) ; `tools/build_export_icons.py`
  reconstruit `assets/icons/*` depuis `icon_reborn_1024.png`.
- **Sources reproductibles** : `docs/art-sources/` (dossier ignoré par Godot,
  `.gdignore`), provenance et commandes dans `docs/art-sources/README.md`.
- **Rendus** : `map.png` et `details.png` de `docs/renders/screens/`
  régénérés ; plafonds et raisons de `mapScene` et `details` mis à jour dans
  `Data/render_screens.json` (voir `docs/audit/VISUAL.md`).
- **Docs mises à jour** : `THIRD_PARTY_NOTICES.md`, `docs/ASSET-INVENTORY.md`,
  `docs/STEP8.md`, `docs/TECHNICAL.md`.
- `tools/build_hd_enemy_assets.py` ne ré-exporte plus `Pic_mapStar` et préserve
  `space:28..30` (planètes de fond) et `space:96`.
