# AUDIT — Galaxy Siege 3 (APK 1.1.0) et état du projet

> **Document historique — analyse initiale de l'APK avant reconstruction.**
> Pour l'état courant de la reconstruction (15 décembre 2026), voir
> `docs/audit/README.md`, `TECHNICAL.md` et `docs/COMPARAISON-ORIGINAL-RECONSTRUCTION.md`.
>
> Phase 1 — état des lieux avant toute reconstruction.
> Toutes les valeurs citées ici proviennent de l'APK (`galaxy-siege-3.apk`, `assets/Executorandroid.swf`,
> 427 classes ActionScript décompilées) ou des données d'éditeur extraites du SWF. Les points non
> vérifiables sans exécuter le jeu original sont signalés explicitement en §8.

---

## 0. Résumé exécutif

**Verdict : la reconstruction fidèle est techniquement réaliste et bien documentée.** L'APK ne contient pas
seulement des images : il contient **tout le jeu sous forme de données** — scènes complètes (positions,
tailles, animations, musiques), registre de textures, définitions d'objets, polices, textes, sons — plus
427 classes ActionScript qui contiennent les formules de gameplay. Nous avons extrait ces données.

Trois constats changent radicalement l'approche par rapport à la « première version » existante :

1. **Le projet existant n'est pas un projet Godot.** C'est une page HTML5 (`index.html` + `game.js`,
   1 832 lignes) qui réinterprète le jeu : 33 PNG, statistiques approximées, boss inventé, pas de carte,
   pas de boutique, pas d'atelier, pas d'audio, pas de polices, pas de tactile. Il faut donc **créer le
   projet Godot de zéro** et réutiliser ses données uniquement comme repère.
2. **Les graphismes du jeu original sont générés au runtime**, pas seulement pré-dessinés : les armes, les
   modules et les aliens sont assemblés procéduralement (spikes, yeux, mâchoires, mains, matrices de
   couleur) à partir de 205 textures de base. Reproduire « les mêmes vaisseaux et les mêmes ennemis »
   impose de **porter le générateur de textures**, pas juste de copier des PNG.
3. **La progression est un générateur déterministe de 128 niveaux** (X = 0…127), pas une liste de niveaux
   dessinés. La fidélité dépend donc d'un **RNG reproduit au bit près** (LCG maison
   `r = r*1500130885 + 1645853339 >> 6`), seul point réellement incertain à ce stade (§8.1).

État des ressources : **62 sons, 2 polices TTF, 289 symboles, 766 images de sprites (105 animés),
679 formes vectorielles, 205 textures, 127 objets, 11 scènes complètes, 143 clés de texte EN + RU**.
Aucun son, aucune police et aucune interface n'existent aujourd'hui dans le dépôt.

---

## 1. Inventaire des assets récupérables

Inventaire détaillé, ligne par ligne : **`docs/ASSET-INVENTORY.md`** (généré par `tools/gen_inventory.py`).

### 1.1 Ce qui est récupéré et où

| Catégorie | Volume | Emplacement | Qualité |
| --- | --- | --- | --- |
| Scripts ActionScript | 427 `.as` | `apk-work/decompiled/scripts/scripts/` | source décompilée complète |
| Sprites (MovieClips) | 766 PNG, 105 animés | `apk-work/decompiled/sprites/` | frames rendues par FFDec |
| Formes vectorielles | 679 SVG | `apk-work/decompiled/shapes/` | vecteurs originaux (redimensionnables) |
| Bitmaps | 2 (`147.png`, `331.jpg`) | `apk-work/decompiled/images/` | originaux |
| Sons / musiques | 62 MP3 | `apk-work/decompiled/sounds/` | originaux |
| Polices | `Days.ttf`, `Walibi0615.ttf` | `apk-work/extract/data/fonts/` | TTF originaux |
| Registre de textures | 205 entrées (id, classe, rect) | `1_greest_xml.bin` | données d'éditeur |
| Définitions d'objets | 127 objets | `8_objects_xml.bin` | données d'éditeur |
| Scènes complètes | 11 scènes, 413 nœuds | `5_scenes_xml…bin` (985 Ko) | **layouts exacts** |
| Textes | 143 clés EN + section RU | `3_text_txt…bin` | originaux |
| Sons (registre id → classe) | 62 entrées | `2_sounds_xml.bin` | données d'éditeur |
| Polices (métriques bitmap) | 155 et 189 glyphes | `4_fonts_xml.bin` | données d'éditeur |
| Mapping classe → id SWF | 289 symboles | `symbolClass/symbols.csv` | données d'éditeur |

Aucune ressource n'a été perdue : les 8 blobs `DefineBinaryData` du SWF ont été extraits
(`tools/ffdec/ffdec.jar -export binaryData,symbolClass,font`). Les SVG sont la meilleure qualité
disponible (vecteurs) ; les PNG sont des rendus de frames à l'échelle du jeu.

### 1.2 Inventaire par système de jeu

**Vaisseau / modules** — `Module_base`, `Module_baseC`, `Module_base_c`, `Module_dead`, `Module_gun`,
`Module_rock`, `Module_shield_f`, `Module_eng_fire`, `Module_btn_*`, les 9 `ModuleT_*` (variantes de
tourelles), `Ship_engine`, `Ship_magnet`, `Ship_zahvat`, `Ship_eff_razryad`,
`Ship_cab1`, `Ship_droid_1`, `_module_base2`, `_module_fire`, `_ship_detail_s` (25 frames), `_rocket_details`.

**Armes / projectiles** — `Bullet_1` (18 frames), `Bullet_beam` (18), `Bullet_shoot`, `_rocket_details`,
`Pic_expl_s`, `Pic_flash`, `Pic_flashMid`, `Pic_meleBeam`.

**Ennemis** — `alien_L` (taille 1), `alien_M` (8), `alien_B` (64), `alien_d`, `alien_spy`,
`Alien_spy_head`, `Enemy_s/m/b`, `_enemy_hand` (25 frames), `_enemy_neck` (13), `_enemy_eye` (13),
`_enemy_jaws` (14), `_enemy_spike` (20), `enemyHand_1..4`, `enemyBody`, `_alien_details1`.

**Boss (base alien)** — `lair_h` (cœur), `lair_b` (bloc), `lair_e` (œil), `lair_s` (tourelle),
`lair_c`, `lair_`, 11 éléments `Lair_*`, 4 variantes de tiges (`lair_i_p…p5`), 5 paires d'yeux
(`lair_i_el…el5` / `er…er5`), `lair_link`, `Lair_shield`, `Lair_shoot`, `Lair_egg`, `Lair_eye`,
`Lair_past`, `Lair_pipes*`.

**Décors** — `BG_mainMenu`, `BG_theend`, `BGG_1`, `Space_p1..p3`, `Space_StarB_pic`, `Space_StarF_pic`,
`Tiles_s1..s4` (4 tilesets), `GA_groundPart`, `GA_cell`, `GA_lockedCell`, `GA_noise`, `mapItem`,
`map_hl`, `map_link`, `map_lock`, `map_star`, `Pic_mapStar`, `Pic_mapLine`, `Pic_grid`, `mapItem`.

**Interface** — 35 `UI_*` (jauges, portraits de hangar/map/shop/engineer, titres, boutons, icônes de
cristaux), 59 `Pic_*` (panneaux, boutons, sliders, tooltips, trophées, grille, verrous, cristaux),
12 `Letter_*` (logo animé du titre), `Font_clip`, `Font_clip_title` (textes bitmap animés),
5 boutons `Btn_*` (back, craft, launch, map, settings, shop, view), `A_easy/mid/hard` (étoiles de
difficulté), `Help_*`, `SplashClass`, `UI_colorpicker`, `UI_joystick`.

**Effets** — `Exposion_big_g` (8 frames), `exp_a_s`, `exp_a_b`, `exp_fire`, `exp_module`, `bulletB`,
`beamM`, `scream`, `particleG`, `nuclear`, `nuclear2`, `splash`, `splashFader`, `eff_showWave`, `eff_hideWave`, `eff_hide`, `eff_e`, `eff_healWave`, `scream`, `star`, `arrow`, `pointer_bad/good`.

**Ressources ramassables** — `res_C`, `res_R`, `res_G`, `res_B`, `res_f` (carburant), `res_cont`
(conteneur), `res_enginer` (ingénieur), `res_aust` (pilote), `Res_container`.

**Audio** — 62 MP3 : 18 musiques (`Mus_*`, avec paires intro/boucle), 1 alerte (`And_alert`),
43 effets (`Snd_*` : tirs, lasers, roquettes, explosions, cristaux, modules, boucliers, boss, UI).
Mapping id → classe dans `docs/ASSET-INVENTORY.md` §3.

**Polices** — `Days.ttf` (35 Ko, 155 glyphes) et `Walibi0615.ttf` (24 Ko, 189 glyphes), avec les atlas
bitmap correspondants (textures 15 et 16) et les métriques par glyphe.

### 1.3 Ce qui manque dans le dépôt aujourd'hui

`assets/sprites/` ne contient que **33 PNG (170 Ko)** : quelques modules, 8 images d'explosion,
3 ennemis, 2 fonds d'étoiles. **Manquent : 100 % de l'audio, les 2 polices, toute l'interface, tous les
boss, tous les décors de terrain, les 4 tilesets, les 289 symboles nommés, les animations de titre, les
effets, et l'intégralité des données.**

### 1.4 Droits

Les ressources restent la propriété de l'éditeur (MyPlayYard / ayant-droits). L'extraction est faite pour
un usage de reconstruction privée ; **aucune redistribution publique** (APK, dépôt public, store) ne doit
être faite sans autorisation. Le dépôt distant `Valoux-sec/galaxy-siege-3` est public depuis sa mise en ligne : cette exposition n'autorise pas la redistribution des ressources commerciales, qui restent exposées dans `assets/` et dans l'historique Git. Les notices de provenance et
de licence sont dans `THIRD_PARTY_NOTICES.md`, `LICENSE` et `licenses/` à la racine ; elles couvrent
Galaxy Siege 3, Galaxy Siege 2, Space Arena, le VFX Free Pack (CC0 1.0) et la police Days One (OFL 1.1).

---

## 2. Analyse des fichiers et des données

### 2.1 Nature technique de l'APK

| Élément | Valeur |
| --- | --- |
| Package / nom | `com.myplayyard.gs3` — « Galaxy siege 3 » |
| Version | 1.1.0 (`versionNumber` 1.1.0) |
| Runtime | **Adobe AIR 31.0**, profil `mobileDevice` |
| Contenu applicatif | `assets/Executorandroid.swf` (9,2 Mo) |
| Résolution / fréquence | **820 × 480, 60 fps**, `aspectRatio=landscape`, `autoOrients=true` |
| Rendu | `renderMode=direct` (GPU), repli logiciel présent (`SoftwareR`) |
| Android | minSdk 9, targetSdk 26, `armeabi-v7a` seulement, permissions BILLING + stockage |
| Extensions AIR | Google Games, Android IAB, Google Services, RateBox |
| Publicité | AdMob présente en code (`AdMobManager`) mais désactivée dans le manifeste |

Le jeu tourne donc en **paysage uniquement**, sur une scène fixe de 820×480 mise à l'échelle.

### 2.2 Architecture interne du jeu original (essentiel pour le portage)

Ce n'est pas un jeu Flash « dessiné à la main » : c'est un **moteur 2D maison, piloté par données**,
avec un éditeur intégré.

- `MEngine`, `MStage`, `MScene`, `MDisplayObject(Container)`, `MSprite`, `MMovieClip`, `MButton`,
  `MTextField`, `MTile8x8`, `MTileGrid`, `MSlice9`, `MFillSprite` : moteur de rendu et d'interaction.
- `Lib` désérialise les scènes/objets depuis XML via un système de **réflexion** (`reflections_xml` :
  champs typés par classe). `Lib.loadObject("shipLink")` instancie un objet par son nom.
- `Reests` = registres : `greest` (textures), `sreest` (sons), `oreest` (classes), `Reests.greest.items[id]`.
- `Player` **génère les textures** des modules et des armes au démarrage (`generateGun`), en combinant
  une base (`ModuleT_*`), un corps redimensionné par le niveau, et des détails aléatoires, puis applique
  une `ColorMatrixFilter` (couleur propre à chaque type) et écrit le résultat dans l'atlas (`MT`).
- `Galaxy` **génère les aliens** : corps (`alien_L/M/B`) + spikes + yeux + mâchoires + mains, teintés par
  une matrice de couleur dérivée du seed ; la silhouette est ensuite cuite en texture.
- `TextureCreator`, `MTexture`, `MT.overwriteTexture` : atlas dynamiques (frames indexées par type+seed+
  niveau, avec cache `keyToFrame` — un module visuellement unique par combinaison).
- `MTextField` + `MFont` : rendu de texte par glyphes découpés dans un atlas, à partir des TTF.
- `Settings` : sauvegarde `SharedObject` nommée `megabyte<gameID>` (+ une « permanente »).

**Conséquence pour Godot** : l'architecture cible doit séparer (a) les *données* (JSON issu de l'APK),
(b) les *générateurs procéduraux* (textures, aliens, armes, cartes), (c) le *jeu* (scènes, unités,
armes), (d) la *progression/sauvegarde*. C'est exactement ce que propose la §6.

### 2.3 Données d'éditeur extraites (à convertir en JSON pour Godot)

| Blob | Contenu exploitable |
| --- | --- |
| `5_scenes_xml` | 11 scènes : arbre complet (classe, position, échelle, animation, texte, musique, couleur de fond). C'est le **layout exact de chaque écran**, y compris le HUD de jeu. |
| `8_objects_xml` | 127 objets : valeurs par défaut (HP, bounds, animation, delay, taille) — ex. `lair_h` HP 25 / bounds 17, `lair_e` HP 13 / delay 169, `lair_b` HP 20 / bounds 25. |
| `1_greest_xml` | 205 textures : id, classe source, largeur/hauteur, point milieu. |
| `4_fonts_xml` | Glyphes (l, r, t, b normalisés) pour 2 polices. |
| `3_text_txt` | 143 clés : noms de modules, descriptions, UI, achievements. EN par défaut + RU. |
| `2_sounds_xml` | 62 sons, id → classe (`Snd_gun1` = 22, `Mus_hangar` = 11, etc.). |
| `6_reflections_xml` | Schéma des champs sérialisés (permet d'écrire un convertisseur générique). |
| `7_classes_xml` | Registre des classes instanciables. |

Exemples de textes originaux (à réutiliser tels quels) : `#CABIN_1 GATOR`,
`#CABIN_1_EXD "Increases fire-rate of whole ship by 25%"`, `#CRYST_R "Crystals of damage"`,
`#DANGERLEVEL "danger level"`, `#WAVE`, `#CRAFTED "Homemade gun"`, `#COMPLETE "MISSION COMPLETE"`.

### 2.4 Sauvegarde originale (à reproduire, avec versionnage en plus)

`SharedObject` clé/valeur, format texte. Clés reconstituées :

`crystals` (monnaie, encodée négativement ×−3 −7), `crystalsR/G/B`, `portSize` (13 par défaut, max 45),
`ingenersCount` (3), `currentLevelX/Y`, `completedLevelX/Y`, `maxCompletedLevelNum`,
`SHIP` (modules du vaisseau : `type,level[,crafted stats],cellX,cellY` séparés par `#`),
`playerStore` (modules en stock), `UNLOCKEDMODULES` (paires type/level), `CONTAINERS` (file de conteneurs),
`HAS_<type>_<level>` (achats premium), `b<type>-<level>` (badges « nouveau »), `BUYHELPED`,
`triesCounter`, `score`, `<x>|<y>c` (niveau terminé), `<x>|<y>_rs` (ressources laissées au sol).

Le système de sauvegarde original n'a **aucune version de schéma** : la reconstruction doit en ajouter
une (§6.6) sans changer les données conservées.

---

## 3. Cartographie fonctionnelle du jeu

### 3.1 Flux d'écrans (scènes réellement présentes)

```
mainMenu (16 nœuds, musique 4)
 ├─ CONTINUE → hangar
 ├─ Trophées → trophyRoom
 ├─ Réglages → settings
 └─ moreGames → classement Google Play (absent)
hangar (68 nœuds, musique 11)         ← écran central, on y revient toujours
 ├─ Btn_map    → mapScene (32, musique 12)
 │                └─ planète → details (58, musique 41) / ok → level1
 ├─ Btn_shop   → shop (51, musique 13)
 ├─ Btn_craft  → craft (91, musique 13)      [si ingénieurs > 3]
 ├─ labBtn     → atelier de fabrication
 ├─ Btn_settings → settings (16, musique 40)
 ├─ Btn_view   → trophyRoom (37) / recordsRoom (22)
 └─ Btn_launch → level1 (28 nœuds, musiques 9/8, 61/60 ou 58/8 selon le niveau)
                  ├─ victoire → win_panel → hangar (+ carte si niveau déjà fini)
                  ├─ boss tué → MISSION COMPLETE → win_panel
                  └─ défaite (plus de cabine) → hangar
winroom (9) — écran de fin après le niveau 127
```

Le `MainMenu.as` original ne définit pas de bouton `NEW GAME` : la remise à zéro est déclenchée par `WinRoom` (voir `docs/COMPARAISON-ORIGINAL-RECONSTRUCTION.md` §3.2.9). Aucun écran n'est un placeholder : chacun a son layout, ses animations et sa musique dans les données.

### 3.2 Boucle de jeu

Grille du vaisseau **9 × 5 cases de 50 px**, centre (4,2) ; les cases sont débloquées par `portSize`
selon un ordre précis (tableau `p` de `Hangar`, 45 cases max). Le vaisseau doit contenir au moins
une cabine, un réservoir et une capacité > 0, sinon le placement est refusé (`shipIsWrong`). La
connexité n'est pas testée par cette fonction ; elle n'est qu'un diagnostic visuel. On glisse les
modules depuis le stock vers le port, on les revend à moitié prix
(`TRASH2`), on lance la mission.

En mission : le vaisseau est poussé par la physique (pas de déplacement direct), les tourelles visent et
tirent seules, la caméra suit avec inertie, les aliens arrivent par vagues depuis les bords, le boss
(cœur alien) attend au fond de la galaxie, la mission est gagnée quand le cœur meurt.

### 3.3 Paramètres vérifiés (extraits du code, pas d'estimation)

**Déplacement du vaisseau** (`Ship.as`)
- `SPEED = 0.015` par frame, appliqué à `xSpeed/ySpeed` ; frottement `×0.99` par frame ; inertie en
  rotation (`rSpeed → 0`, `×0.95`).
- Carburant : `−0.005`/frame en poussée (seulement si `lockScreenCounter ≤ 0`) et `−0.0015`/frame au
  repos → ~1 000 frames de poussée par réservoir de 5 ; à sec, moteurs coupés et alerte `MECHANIC`.
- Caméra : `xSpeed += -(ship.x + ship.xSpeed*100 + layer.x - 375)/90`, puis `×0.7` ; idem en Y avec
  `ySpeed` borné ≥ 0 ; bornes `boundLeft/Right/Up/Down`.

**Modules** (13 types + 3 consommables ; valeurs niveau 1 exactes)

| type | nom | prix | PV | cadence | balles | dégâts | portée | carburant | capacité | effet |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 0 | CABIN | 45 | 25 | – | – | – | – | – | – | contrôle 1 |
| 1 | CABIN_1 (GATOR) | 5 | 7 | – | – | – | – | – | – | cadence +25 % |
| 2 | CABIN_2 (BISON) | 5 | 8 | – | – | – | – | – | – | dégâts −25 % |
| 3 | CABIN_3 (Guepard) | 5 | 6 | – | – | – | – | – | – | vitesse ×1,3 |
| 5 | FUEL | 3 | 4 | – | – | – | – | +5 | – | réservoir |
| 10 | RIFFLE | 3 | 12 | 90 | 2 | 1 | 135 | – | – | mitrailleuse |
| 15 | LASER | 5 | 5 | 90 | 1 | 1 | 210 | – | – | rayon rapide |
| 20 | SHIELD | 5 | 25 | – | – | – | 40 | – | – | régén. + arc visuel |
| 25 | GRABBER | 8 | 5 | 30 | – | – | 90 | – | 6 | aspiration |
| 30 | ROCKET | 7 | 5 | 250 | 1 | 6 | 150 | – | – | explosion |
| 35 | ALIENGUN | 14 | 10 | 90 | 2 | 2 | 180 | – | – | techno alien |
| 36 | PLASMA | 14 | 20 | 70 | 2 | 10 | 220 | – | – | orbe lente |
| 40 | SHIELD2 | 90 | 600 | – | – | – | 80 | – | – | bouclier lourd |
| 50 | CRAFTED | calculé | 5+2(R+G+B) | – | B | R+1 | 95+25G | – | – | arme fabriquée |
| 55 | NUKE | 100/300/600 | 20 | – | – | – | – | – | – | bouton, dégâts de zone |
| 56 | HEAL | 50·(n²/2+1) | 15 | – | – | – | – | – | – | soin |
| 57 | CALL | 100/300/600 | 10·n | – | – | – | – | – | – | soutien |

**Croissance des statistiques** — algorithmique, pas une formule simple :
`ParametersSet.getValues()` boucle `niveau−1` fois, effectue **2 pas aléatoires** par niveau sur des
`ParameterRange` (ordre d'avancement dépendant de l'ordre des setters), avec
un facteur fixe `1 + 0,409·k` (`stepMin + stepRange`) appliqué quand le tirage `fortune` du paramètre
réussit. Le prix, lui, **n'est pas dans `all`** (`setPrice()` ne fait pas `all.push`) : il ne subit aucun
pas aléatoire et ne croît que par `priceStep(level)` = `+ startLevel·max(2,level)/3`. Le tout est amorcé
par `Random.seed(type·12567)` : **les stats sont déterministes et propres à chaque type**.
Table calculée (niveaux 1-10, et 1-20 pour les armes 10/15/30) : `docs/MODULE-TABLE.md` — à valider contre l'affichage du hangar (§8.1).

**Combat** (`Unit`, `Gun`, `Bullet`)
- Réduction de dégâts : `dégâts − dégâts/4 × nbCabinShield`, minimum 1 ; si dégâts = 1 et bouclier > 0,
  25 % de chances d'annuler.
- Cadence : `currentDelay −= currentDelay/4 × nbCabinsTactiques`.
- Tourelles : rotation 0,07 rad/frame (roquette ÷2) ; tir **seulement** si l'écart d'angle ≤ rotation ;
  ciblage recalculé toutes les 16 frames (roquette → cible la plus grosse, laser → les tireurs, sinon
  la plus proche) ; 10 frames entre deux balles, puis `delay`.
- Projectiles : vitesse 5 (laser ×2, décalé de 3 pas, `scaleX ×4`), échelle `0,2 + √dégâts×0,4` ;
  la balle **poursuit** sa cible (réorientation à chaque frame) et explose sur `bounds²`.
- Bouclier : régénération `min(5, HP/20)` toutes les 60 frames quand `time % 60 == 30`. L'APK ne montre
  aucune absorption globale dans le code ; le joueur a confirmé en jeu que **tout le rond** du champ bloque
  et renvoie les tirs (§8.3) ; projectiles et rayons de la base sont bloqués, et cette règle
  est implémentée dans le port.
- Boss : `heart` PV = `25 + 25 × niveau`, bounds 17 ; parties `lair_e/s` 13 PV + niveau×13 ;
  dégâts des parties = `1 + niveau/10` ; verrouillage caméra dès 500×300 px ; musique boss
  (intro 7/55/57, boucle 6) ; à la mort : ~11 explosions, panneau de victoire, récompense.

**Ennemis** (`AlienSettings`)
- 3 tailles : 1 (`alien_L`), 8 (`alien_M`), 64 (`alien_B`), bounds 15/24/35.
- `HP = puissanceVague × max(1, taille/2)` ; `puissanceVague = 0,07` (Galaxy élève la puissance de la
  vague selon le niveau).
- `niveau/5 + √taille` modificateurs aléatoires : +1 dégâts, +10 portée (max 250), +0,02 vitesse,
  `delay ×0,95`, `attackSpeed +0,1`.
- Taille 1 → kamikaze aléatoire (dégâts ×2) ; tailles > 1 → 50 % tireurs ; taille 64 → portée +30,
  dégâts `+6 + niveau/4`.
- Déplacement : cible globale sinusoïdale autour du vaisseau (`globalTargetX/Y`), oscillation propre
  (`wavePower/waveFrequ`), camikaze = accélération frontale ; mort → ressources.

**Vagues** (`Wave`)
- `2 à 4` vagues + une vague globale, alimentées par `galaxyPower = 26 + 20 × niveau`, réparties
  `0,28` chacune ; spawn ordonné le long de `galaxySize` ; plafond **130 ennemis** simultanés.
- Composition : `bigCount = round(rnd × puissance/16)`, puis `mid = round(rnd × reste/4)`, le reste en
  petits — donc les gros apparaissent surtout aux niveaux élevés.

**Génération de galaxie** (`MapGenerator`, `Galaxy`)
- `W = 18 + min(8, niveau/10)` colonnes de 50 px ; `H = 2 × (min(30,niveau) + aléa + 25)`, plafonné 128.
- Terrain par **bruit de Perlin** (BitmapData.perlinNoise, 5-12 octaves) + biais de bordure, seuil 13 ;
  couloir central dégagé en bas ; spawn du vaisseau en `W×25, H×50 − hauteur`, base alien en `W×25, 825`.
- Autotile : bitmask 4 voisins (1/2/4/8) → 16 variantes, 4 tilesets (`Tiles_s1..s4`) choisis par le seed ;
  cellules isolées remplacées aléatoirement par la variante 15.
- Le tileset est tiré dans `Galaxy.recreateTextures` (`Random.g() / 117 % 4` sur le flux `seed + 1332`,
  index dans `[26, 31, 35, 43]`), pas dans la génération du terrain : l'empreinte du terrain n'en dépend pas.
  `GeneratorPalettes.tileset_index` porte ce tirage, `TerrainGenerator.tileset_index` le stocke et
  `GameView._draw_terrain` dessine l'atlas correspondant.
- Ressources : cristaux (3 couleurs, 3 % de rares), carburant `min(4, niveau/2)`, un conteneur
  à 28 % si niveau > 1, ingénieurs et pilotes (1 par unité, plafonnés par `40 − stock` et
  `45 − portSize`). La reconstruction garantit en plus une caisse par planète ; l'instantané
  des ressources et l'état terminé de la planète évitent de la régénérer : voir
  [`COMPARAISON-ORIGINAL-RECONSTRUCTION.md`](COMPARAISON-ORIGINAL-RECONSTRUCTION.md) §4.3.
- Graine : `seed = x·17 + y·1825 + 266226` (`levelNum = x`).

**Progression** — 128 niveaux (x 0…127), 3 rangées par colonne (Y = `3·x mod 5 − 2` ± 1). Un niveau est
jouable si `maxCompletedLevelNum ≥ niveau − 1`. La carte affiche 9×5 planètes autour de la position,
espacées de 210×120 px, avec liens, verrous, étoile de difficulté (1-7) et survol. Récompense :
`10 + rand(7) + niveau/2 + niveau/10` cristaux. Niveau 127 → `winroom`.

**Économie**
- Monnaie principale : cristaux (les « gems ») ; 3 cristaux de couleur (`R` dégâts, `G` portée, `B` vitesse)
  servent uniquement à l'atelier.
- Prix des modules : calculés (table §3.3) ; revente = moitié ; les modules premium sont des achats IAP
  (`PLASMA1/3/5/10`, `CABIN_15/25/35`, prix 0,99 $ à 3,99 $), les packs de cristaux `CRYST_1..4`
  donnent 100/250/700/2000 cristaux + 10/25/70/200 de chaque couleur.
- Ingénieurs : 1 par module fabriqué, +1 par `res_enginer` ramené ; pilotes : +1 case de port par
  `res_aust` (max 45) ; `portSize` de départ 13, `enginersCount` 3.
- Conteneurs : file `CONTAINERS`, ouverture → module du niveau indiqué.

**Atelier** (`CraftRoom`)
- On répartit des cristaux R/G/B entre les ingénieurs disponibles (un cristal = un ingénieur occupé),
  puis on lance la fabrication (rayons, phase de 200 frames) :
  module type 50, niveau `R+G+B−2`, dégâts `R+1`, portée `95+25G`, balles `B`, PV `5+2(R+G+B)`,
  prix `4(R+G+B)` ; les cristaux sont consommés et le module part dans le stock.

**Boutique** (`ShopItem`) — 3 groupes (`WEAPONS`, `SERVICES`, `PREMIUM`), badge « nouveau », aide au
premier achat, alerte sur l'icône boutique quand un module débloqué est abordable, restauration des achats.

**Achievements** (`AchievementButton`) — 5 succès : `BUILD45` (Builder), `KILL3BOSS` (Hunter),
`SAVE20` (Rescuer), `UPGRADE20` (Huge gun), `WINNER` (Free the galaxy), avec notifications, trophée,
salle des records et soumission de score.

**Audio** — musiques par écran (données des scènes) : hangar 11, carte 12, boutique/atelier/trophées 13,
réglages 40, menu/titre 4, détails 41, jeu : intro/boucle selon `niveau % 3` → (9,8), (61,60), (58,8).
Système `Music` avec intro puis boucle, fondu, volume par scène et par réglage utilisateur.

**Interface** — layouts exacts dans les données (ex. `descFrame` du HUD en 352,426 ; panneau de hangar
68 nœuds ; atelier 91 nœuds avec `platform`, `ray1/ray2`, `flash1/2`, compteurs de cristaux).
Textes via la police bitmap et 143 clés localisées EN/RU, plus 143 clés FR ajoutées.

**Contrôles** — souris/tactile : le vaisseau suit le doigt/curseur par rapport à sa position
(`GameplayScene.update` : au clic, `Keys.is_up/down/left/right` selon la position relative au vaisseau,
zone morte de 20 px) ; **pas de joystick virtuel utilisé en jeu**, bien que `UI_joystick` existe dans les
données. Drag & drop dans le hangar, pinch/scroll non nécessaire.

---

## 4. Fonctionnalités déjà présentes dans la première version

Première version = **HTML5/Canvas**, `game.js` (1 832 lignes), `index.html`, `styles.css`.
Pas de Godot, pas de tactile, pas d'export.

| Présent | Détail |
| --- | --- |
| Menu, hangar, jeu, pause, résultat | écrans HTML stylés (CSS maison, pas les assets originaux) |
| Grille de vaisseau 9×5, 50 px | placement/suppression par clic, connexité vérifiée |
| 13 types de modules | table de types avec prix/PV/dégâts/portée/cadence |
| Améliorations de niveau | niveaux 1-3, coût approximatif `1,3^(n−1)` |
| Mission | arène 2000×1200, caméra, vagues, boss « vaisseau amiral » |
| Projectiles et tourelles | ciblage auto, balles, roquettes avec zone, laser |
| Cristaux ramassables et monnaie | une seule monnaie, aspiration par rayon |
| Dégâts par module, PV, destruction | barres de PV dessinées |
| Carburant | jauge et consommation |
| Vagues et difficulté croissante | formule `26 + 20×secteur` (correcte) |
| Sauvegarde locale | `localStorage`, version de clé `gs3-remake-v1` |
| HUD, toasts, pause, résultat | textes français inventés |
| 33 sprites | rendus de l'APK, dessin procédural de secours |

**Ce n'est pas une base Godot réutilisable** : c'est une maquette jouable qui a servi à valider des idées.
Elle contient aussi des divergences de conception (boss inventé, bouclier à réserve globale, secteurs
linéaires au lieu de la carte, statistiques approchées) qui devront être **remplacées**, pas conservées.

---

## 5. Fonctionnalités manquantes (écarts à combler)

### P0 — bloquant pour « même jeu »

1. **Projet Godot 4 complet** (aucun fichier `.tscn`, `.gd`, `project.godot` n'existe).
2. **Données de l'APK non intégrées** : scènes, objets, textures, textes, sons, polices (0 % importé).
3. **Générateur de textures procédural** (armes/modules/aliens) : sans lui, ni les vaisseaux ni les
   ennemis ne ressemblent à l'original.
4. **Carte de 128 niveaux** avec déverrouillage, noms générés, difficulté, détails de planète.
5. **Hangar réel** : port 9×5 à déblocage progressif (13→45), stock, drag & drop, revente, descriptions,
   compteurs carburant/capacité/contrôle, effets d'arrivée/départ du vaisseau.
6. **Boss alien complet** (cœur + parties + tiges + yeux + tourelles, verrouillage caméra, musique boss,
   panneau de victoire).
7. **Terrain** : Perlin, autotile 4 tilesets, collisions avec les bordures, décor de fond (`bgGround`),
   parallaxe planètes/étoiles.
8. **Économie réelle** : prix calculés par niveau, 3 cristaux de couleur, conteneurs, ingénieurs, pilotes.
9. **Audio** : 18 musiques (intro/boucle), 43 effets, volumes, transitions.
10. **Textes et polices d'origine** (143 clés EN/FR/RU, 2 TTF bitmap).
11. **Interface d'origine** : 9 écrans restants (carte, boutique, atelier, détails, trophées, records,
    réglages, winroom, splash/logo animé).
12. **Sauvegarde compatible** : toutes les clés originales + versionnage + écriture atomique.
13. **Contrôles tactiles** Android et gestion pause/reprise.

### P1 — fidélité de comportement

14. Formules exactes de croissance des stats (remplacer `1,3^n`).
15. Génération procédurale des aliens (tailles, modificateurs, kamikazes, tireurs).
16. Système de vagues complet (2-4 + vague globale, 130 max, spawn par distance).
17. Ciblage par type d'arme, recul des tourelles, poursuite des projectiles.
18. Autotile et collisions par module (rebonds, `particleG`).
19. Effets : explosions, débris de modules (`LosedDetail`), flashs, secousses de caméra, `eff_showWave`.
20. Achievements + trophées + records.
21. Atelier de fabrication d'armes.
22. Modules consommables (nuke/heal/call) avec boutons.
23. Réglages (musique/effets), écran de fin, écran de records.
24. Localisation EN/FR/RU (le français est une option ajoutée, hors fidélité APK).

### P2 — plateforme et industrialisation

25. Exports Windows et Android reproductibles (`export_presets.cfg`, signature, keystore hors dépôt).
26. Adaptation d'échelle (820×480 → écrans 16:9/18:9/4:3), safe areas, encoches.
27. Performances mobiles (atlas, pool d'objets, pas d'allocation par frame).
28. Pipeline de ré-extraction documenté (script unique) et validation croisée avec l'original.
29. Décision sur IAP/publicité/analytics/Google Play (probablement **exclus** : hors périmètre d'un
    remake privé, et dépendances AIR non portables).

---

## 6. Architecture Godot 4 proposée

### 6.1 Principes

- **Godot 4.4+, GDScript**, rendu `gl_compatibility` (meilleure couverture Android/anciens GPU),
  `canvas_items` stretch, viewport de référence **820×480**, `keep` aspect, paysage verrouillé.
- **Les données de l'APK sont la source de vérité** : conversion en JSON (une fois, scriptée), chargées
  au démarrage ; aucun chiffre de gameplay en dur dans les scripts.
- **Générateurs procéduraux isolés** dans `Scripts/Gen/`, testables et mis en cache sur disque.
- **Un seul axe de simulation 60 Hz** (`_physics_process`) pour reproduire les constantes originales
  exprimées « par frame ».
- Sauvegarde **JSON versionnée et atomique**, indépendante du format SharedObject mais conservant les
  mêmes champs.

### 6.2 Arborescence

```
Godot/                                   (nouveau projet, dossier galaxy-siege-3/)
├── project.godot
├── export_presets.cfg
├── Assets/
│   ├── Sprites/          # frames PNG exportées (sprites/, images/)
│   ├── Vectors/          # SVG (formes) pour décors et UI redimensionnables
│   ├── Backgrounds/      # BG_mainMenu, BG_theend, BGG_1, Space_*
│   ├── Tiles/            # Tiles_s1..s4 + GA_* (atlas)
│   ├── Ships/            # Module_base*, ModuleT_*, Ship_*
│   ├── Enemies/          # alien_L/M/B, _enemy_*
│   ├── Lair/             # lair_*, Lair_*
│   ├── Weapons/          # Bullet_*, _rocket_details, beamM
│   ├── Effects/          # exp_*, eff_*, particleG, star, splash
│   ├── UI/               # UI_*, Pic_*, Btn_*, Letter_*, Font_clip
│   ├── Audio/Music|Sfx/  # 62 MP3
│   └── Fonts/            # Days.ttf, Walibi0615.ttf + atlas bitmap
├── Data/
│   ├── modules.json      # types, stats de base, ordre des paramètres, prix
│   ├── enemies.json      # tailles, bounds, formules, modificateurs
│   ├── levels.json       # W/H, perlin, tilesets, récompenses, spawn
│   ├── scenes/           # 11 layouts convertis (positions, tailles, animations)
│   ├── texts.json        # 143 clés EN/RU (généré)
│   ├── texts_fr.json     # 143 clés FR (overlay)
│   ├── ui_texts.json     # 311 libellés UI EN/FR/RU (overlay)
│   ├── sounds.json       # id → ressource
│   ├── textures.json     # 205 enregistrements greest
│   ├── achievements.json
│   └── balance/          # table calculée des stats par niveau (validation)
├── Scenes/
│   ├── Main/             # Boot, Splash, MainMenu, Router
│   ├── Gameplay/         # Gameplay.tscn, Camera, World, HUD
│   ├── Ships/            # Ship.tscn, Module.tscn, Gun.tscn
│   ├── Enemies/          # Alien.tscn, Lair.tscn, LairPart.tscn
│   ├── Weapons/          # Bullet.tscn, Rocket.tscn, Beam.tscn
│   ├── Levels/           # Galaxy.tscn, Terrain.tscn
│   └── UI/               # Hangar, Map, Shop, Craft, Details, Records, Trophy, Settings, Win
├── Scripts/
│   ├── Core/             # Game, SceneRouter, Rng, AtlasBuilder, InputRouter, Settings
│   ├── Data/             # Database, ModuleDef, EnemyDef, LevelDef, TextDb
│   ├── Gen/              # GunTextureGen, AlienGen, SkinPalette, ColorMatrix
│   ├── Player/           # Ship, Module, Gun, Cargo
│   ├── Enemies/          # Alien, Lair, LairPart, WaveDirector
│   ├── Weapons/          # Bullet, Rocket, Damage
│   ├── Progression/      # Economy, MapModel, Craft, Achievements
│   ├── Save/             # SaveSystem, SaveMigrations
│   └── UI/               # écrans + composants (drag, compteurs, panneaux)
├── Tools/                # convertisseurs Python (APK → Data/), validateurs
└── Export/               # builds (hors versionnement)
```

### 6.3 Autoloads (singletons)

| Autoload | Rôle |
| --- | --- |
| `Game` | état global (écran courant, seed, mode pause) |
| `Db` | charge `Data/*.json`, expose des dictionnaires typés |
| `Rng` | **LCG original** (`seed`, `g`, `rnd`, `hash`) reproduit à l'identique |
| `Atlas` | génération/caches de textures (armes, modules, aliens, palettes) |
| `Audio` | musiques intro/boucle, effets, volumes, fondu |
| `Save` | chargement/écriture atomique, migrations, valeurs par défaut |
| `Text` | `MLocale` : `Text.g("CABIN_1_EXD")` |
| `Router` | transitions d'écrans avec les effets d'origine (`splash`, `HIDE/SHOW wave`) |
| `Settings` | volumes, langue, plein écran, préférences locales |

### 6.4 Rendu et simulation

- **Vaisseau** : `Node2D` + `Module` (Sprite2D) + `Gun` (Sprite2D rotatif) ; les positions viennent de la
  grille (case × 50) ; la caméra applique la formule de suivi originale ; le HUD (carburant, cristaux,
  ciblage) est un `CanvasLayer` en coordonnées 820×480.
- **Terrain** : `TileMapLayer` avec 4 tilesets de 50 px et un atlas de 16 variantes ; le bitmask est
  calculé au chargement (même règle que `refreshMapTileView`, y compris la variante isolée aléatoire).
- **Génération de textures** : `Image` + opérations de couleur (matrices équivalentes à
  `ColorMatrixFilter`), composition des détails avec les mêmes tirages RNG, puis `ImageTexture`.
  Les sprites de modules/armes sont **générés par combinaison (type, niveau, seed)**, comme l'original,
  avec cache persistant (`user://cache/`).
- **Collisions** : pas de moteur physique ; tests cercle/boîte explicites (bounds, grille) pour conserver
  les mêmes sensations et les mêmes valeurs (pas de tuning Godot).
- **Ordre de rendu** : reproduit par `z_index`/ordre des enfants selon les scènes extraites
  (fond → parallaxe → terrain → modules → projectiles → effets → HUD → panneaux).

### 6.5 Contrôles multiplateformes

`InputRouter` traduit trois sources vers les 8 intentions originales (haut/bas/gauche/droite + clic,
pause, modules) : clavier (ZQSD/flèches — attention AZERTY), souris (suivi relatif comme l'original),
tactile (doigt posé n'importe où : même logique de zone morte de 20 px autour du vaisseau), et boutons
d'écran uniquement là où l'original en a (pause, modules consommables, nuke/heal/call).
Le hangar utilise le drag & drop tactile avec les mêmes seuils (25 px de rayon, 625 px² de tolérance).

### 6.6 Sauvegarde

```json
{
  "version": 1,
  "crystals": 0, "crystalsR": 1, "crystalsG": 1, "crystalsB": 1,
  "portSize": 13, "engineers": 3,
  "level": {"x": 0, "y": 0}, "completed": {"x": -1, "y": 0}, "maxCompleted": 0,
  "ship": [{"type": 10, "level": 1, "cx": 4, "cy": 2}],
  "store": [], "unlocked": [[5,1],[10,1],[15,1],[25,1]],
  "containers": [], "premium": [], "seen": [], "achievements": [],
  "tries": 0, "score": 0, "levels": {"0|0": {"done": true, "resources": "..."}}
}
```

Écriture : `user://save.json.tmp` → `save.json` (rename), copie de secours `.bak`, validation de schéma,
migrations `v1→v2…`, valeurs par défaut identiques à l'original (`crystals 0`, `portSize 13`,
`engineers 3`, `maxCompleted 0`). Sur Android : `NOTIFICATION_APPLICATION_PAUSED`/`WM_GO_BACK_REQUEST`
→ sauvegarde immédiate ; reprise sans perte.

### 6.7 Exports

- **Windows** : x86_64, embed PCK, icône 256, plein écran/fenêtre, `Alt+Entrée`, résolutions adaptatives.
- **Android** : `arm64-v8a` + `armeabi-v7a`, minSdk 24, targetSdk 34, paysage, `immersive`, keystore
  externe, APK/AAB ; textures ETC2/ASTC si disponibles.
- **Un seul projet**, deux presets ; `Export/` ignoré par git.

---

## 7. Plan de développement détaillé et priorisé

Chaque étape se termine par **un build exécutable** et une **recette de vérification**. Aucune étape ne
« simplifie » une mécanique : les valeurs viennent des données ou sont marquées comme inconnues.

### Étape 0 — Pipeline de données (1-2 j)
Convertir les 8 blobs + sons + SVG/PNG en un dossier `Data/` propre et versionné ; écrire
`Tools/convert_apk.py` reproductible ; produire `Data/textures.json`, `scenes/*.json`, `texts.json`,
`sounds.json`, `modules.json`. **Critère** : conversion idempotente, aucun asset perdu (compteurs 289 /
766 / 62 / 2), diff stable.

### Étape 1 — Squelette Godot + rendu de référence (2-3 j)
Projet, autoloads, router, viewport 820×480, écran de test qui affiche **chaque scène extraite** avec ses
positions et ses textures (outil de comparaison visuelle). **Critère** : superposition exacte avec les
layouts d'origine ; captures côte à côte disponibles.

### Étape 2 — Générateurs de textures (4-6 j)
Port de `Player.generateGun`, `generateRocket`, `Galaxy.generateAlien`, `ColorPicker`, matrices de
couleur, atlas + cache. **Critère** : un module et trois aliens générés pour 10 seeds produisent des
silhouettes et palettes cohérentes avec les captures de l'original.

### Étape 3 — Vaisseau, grille, hangar (5-7 j)
Port 9×5 à déblocage progressif, connexité, stock, drag & drop, revente, compteurs, descriptions et
textes localisés, entrée/sortie du vaisseau. **Critère** : construire un vaisseau identique à celui du
tutoriel original, sauvegarder/recharger sans perte.

### Étape 4 — Boucle de jeu (7-10 j)
Déplacement, carburant, caméra, terrain Perlin + autotile, collisions, tourelles, projectiles, dégâts par
module, ramassage, HUD. **Critère** : une mission sans ennemi est jouable et se comporte comme l'original
(vitesses, inertie, consommation mesurées).

### Étape 5 — Ennemis, vagues, boss (7-9 j)
Alien AI et génération, vagues 2-4 + globale, 130 max, base alien (cœur, parties, tiges, yeux), verrouillage
caméra, musique, panneau de victoire, récompenses. **Critère** : niveau 0 et niveau 60 terminables avec la
même difficulté perçue ; compteur de vagues et récompenses conformes.

### Étape 6 — Progression, carte, économie (6-8 j)
128 niveaux, carte 9×5 défilante, verrous, noms générés, détails, boutique, conteneurs, ingénieurs,
pilotes, atelier, achievements. **Critère** : progression complète de 0 → quelques niveaux avec achats et
déblocages, sauvegarde/reprise à tout moment.

### Étape 7 — Audio, effets, finitions visuelles (3-5 j)
Musiques intro/boucle par écran, 43 effets, volumes, transitions `splash`/`eff_showWave`, logo animé,
trophées, records, réglages, winroom. **Critère** : chaque écran a sa musique et ses sons d'origine.

### Étape 8 — Android et Windows (4-6 j)
Contrôles tactiles, safe areas, pause/reprise, performances, presets d'export, tests sur appareil réel,
APK signé + exe. **Critère** : 60 fps stables sur mobile milieu de gamme, aucune perte de sauvegarde en
arrière-plan, deux builds reproductibles.

### Étape 9 — Validation de fidélité (en continu, +3-4 j)
Comparaison systématique avec l'original : tableau de contrôle (vitesses, cadences, dégâts, prix,
récompenses, durées de niveau, positions d'UI, sons). Le suivi est tenu dans
`docs/COMPARAISON-ORIGINAL-RECONSTRUCTION.md` ; tout écart corrigé ou documenté.

Ordre imposé : 0 → 1 → 2 → 3 → 4 → 5 → 6 → 7 → 8. Les étapes 5 et 6 peuvent partiellement se chevaucher
(le boss ne dépend pas de la carte).

---

## 8. Points inconnus ou à valider (honnêteté de l'audit)

1. **Sémantique exacte du RNG AS3.** `Random.g()` fait `r = r*1500130885 + 1645853339 >> 6` sur un
   `uint`. Selon que le runtime AS3 replie modulo 2³² ou passe par un `Number` (double) avant `ToInt32`,
   la séquence diffère — donc les stats de niveau > 1 et les cartes générées diffèrent. Deux variantes
   sont calculées (`docs/module_stats.json`, clés `A` et `B`). **Validation prévue** : comparer la table
   calculée aux valeurs affichées par le hangar/boutique de l'original (écran de description d'un module
   de niveau 3-5) et à une capture de carte pour un même niveau. C'est le seul point bloquant réel.
2. **Statistiques exactes par niveau** : découlent de (1) ; la table `docs/MODULE-TABLE.md` est marquée
   « calculée, à vérifier ». Les PV/prix de niveau 1 sont certains.
3. **Rôle réel du module bouclier (type 20/40).** Le code ne montre qu'une régénération de ses propres PV
   et l'affichage d'un arc ; aucune absorption globale. **Confirmé par le joueur le 3 décembre 2026** : le
   comportement perçu est que le rond entier bloque les lasers et les renvoie, pas seulement quand un tir
   vise le bouclier. Le port applique donc cette règle (blocage sur le cercle, renvoi vers l'extérieur,
   dégâts encaissés par le bouclier) et non la lecture littérale de l'APK.
4. **Sort des modules détruits en cas de défaite** (perte définitive ? réparation gratuite ?) : dépend de
   l'état de `playerStore` sauvegardé ; à vérifier sur appareil avant de figer.
5. **Valeurs de `premPrices` vs prix réels du store** : les libellés IAP (0,99-3,99 $) sont dans le code,
   mais les prix affichés venaient de Google Play. Sans objet si l'IAP est exclu.
6. **Textes RU** : présents mais non vérifiés visuellement (police cyrillique dans `Walibi0615` ?).
7. **Aspect « plein écran » sur Android** : `autoOrients` + `landscape` dans l'APK. Le choix initial
   était `keep` + barres noires ; le port remplit désormais toute la largeur via `StageLayout`, avec
   proportions conservées sur les formats très éloignés (voir `docs/audit/WINDOWS.md`).
8. **Contenu coupé / non utilisé** : `UI_joystick`, `Lair_egg`, `AlienBeamer`, `nuclear2`, `recordsRoom`
   semblent partiellement inutilisés ; ne pas les inventer dans le jeu, mais les conserver.
9. **Version du jeu** : l'APK est 1.1.0 ; s'il existe des mises à jour avec des niveaux ou modules
   supplémentaires, cet audit ne les couvre pas.
10. **Performances** : la génération procédurale de textures coûtait cher au démarrage sur mobile ;
    le port devra pré-générer et mettre en cache (choix d'implémentation, sans impact sur le rendu).

---

## 9. Risques et recommandations

| Risque | Impact | Mitigation |
| --- | --- | --- |
| RNG non bit-exact | Cartes/stats différents → fidélité rompue | Étape 0 : harnais de test + validation par captures ; deux variantes prêtes |
| Génération procédurale mal comprise | Silhouettes/vaisseaux « pas pareils » | Port littéral des algorithmes, comparaison image par image sur 20 seeds |
| Données XML mal interprétées | UI décalée, objets absents | Convertisseur générique piloté par `reflections_xml` + rendu de contrôle (étape 1) |
| Dépendances AIR (IAP, ads, Google Play) | Non portables | Exclure du périmètre, remplacer les prix IAP par des déblocages internes **si** l'utilisateur le demande explicitement |
| Assets lourds (SVG/PNG) | Temps de chargement Android | Atlas + cache + préchargement par écran |
| Droits | Interdiction de diffusion | Builds privés uniquement, pas de store sans autorisation |
| Périmètre « fidélité totale » vs temps | Projet long | Priorisation P0→P2 ci-dessus, builds jouables à chaque étape |

**Recommandation** : démarrer par l'étape 0-2 (données + générateurs) car tout le reste en dépend, puis
valider le RNG le plus tôt possible avec l'original sous les yeux (ou des captures fournies par
l'utilisateur). Ne pas commencer par l'UI, qui est la partie la plus visible mais la moins risquée.

---

## 10. Annexes

### A. Commandes de ré-extraction (reproductibles)

```bash
# Décompilation AS3 / sprites / sons / formes
java -jar tools/ffdec/ffdec.jar -export script,image,shape,sprite,sound apk-work/decompiled apk-work/apk/assets/Executorandroid.swf

# Données d'éditeur + polices + mapping des symboles
java -jar tools/ffdec/ffdec.jar -export binaryData,symbolClass,font apk-work/extract/data apk-work/apk/assets/Executorandroid.swf

# Inventaires et tables
python tools/gen_inventory.py        # docs/ASSET-INVENTORY.md
python tools/compute_module_stats.py # docs/MODULE-TABLE.md + docs/module_stats.json
```

### B. Fichiers de référence produits par cet audit

- `docs/ASSET-INVENTORY.md` — inventaire complet (565 lignes, généré).
- `docs/MODULE-TABLE.md` — table des stats par niveau (calculée).
- `docs/module_stats.json` — variantes RNG A/B pour validation.
- `apk-work/extract/data/` — les 8 blobs, 2 TTF, `symbols.csv`.
- `apk-work/decompiled/` — 427 scripts, 423 sprites (766 images), 679 SVG, 62 MP3.

### C. Correspondance écran → scène → musique

| Écran | Scène (données) | Nœuds | Musique |
| --- | --- | --- | --- |
| Titre / menu | `mainMenu` | 16 | 4 |
| Hangar | `hangar` | 68 | 11 |
| Carte | `mapScene` | 32 | 12 |
| Détails planète | `details` | 58 | 41 |
| Boutique | `shop` | 51 | 13 |
| Atelier | `craft` | 91 | 13 |
| Réglages | `settings` | 16 | 40 |
| Trophées | `trophyRoom` | 37 | 13 |
| Records | `recordsRoom` | 22 | — |
| Mission | `level1` | 28 | 9/8, 61/60 ou 58/8 selon le niveau |
| Fin | `winroom` | 9 | 4 |

---

*Audit réalisé à partir de l'APK fourni. Aucun développement de jeu n'a été lancé : les étapes 0 à 9
attendent la validation de cet état des lieux.*
