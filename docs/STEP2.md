# Étape 2 — Générateurs de textures

> Journal historique. Les commandes ci-dessous utilisent `$GODOT` ; définissez-le
> avec `GODOT="${GODOT:-godot}"` ou le chemin complet du binaire console.

Statut : **implémentés, reproductibles et documentés**. Les quatre générateurs
procéduraux identifiés dans le SWF sont portés en GDScript et exécutables sans
gameplay : armes/tourelles, modules, roquettes (base + feu) et aliens. Le jeu de
validation contient **12 seeds distinctes par catégorie**, soit 72 textures,
et passe les contrôles de dimensions, d'alpha, de reproductibilité et de
sensibilité à la seed.

Cette étape ne touche ni au vaisseau joueur, ni aux ennemis en jeu, ni à la
progression, ni au hangar.

## 1. Périmètre et résultats

| Élément | Résultat |
| --- | --- |
| Générateurs portés | `generateGun` / `getGunTextureFrame`, `getModuleFrame`, `generateRocket`, `Galaxy.generateAlien` |
| Catégories du jeu de validation | armes, modules, roquettes, aliens |
| Seeds distinctes | `7, 42, 99, 123, 777, 1337, 2221, 7960, 8099, 92173, 54330, 266226` |
| Textures rendues | **72 PNG** + manifeste (12 armes, 12 modules, 12 roquettes dont 6 avec feu, 36 aliens) |
| Reproductibilité | même seed + mêmes paramètres = **PNG identiques**, vérifié dans le processus et entre deux processus |
| Preview | atelier `generator_lab`, route `generators`, capture 1280 × 720 |
| Tests | `--verify-generators` OK, `tools/validate_generators.py` OK, étape 1 non régressée |

Les images sont des **assemblages procéduraux de symboles vectoriels Flash**
rendus en PNG par FFDec, pas des sprites finis choisis dans une banque. Les
détails, yeux, spikes, mâchoires, échelles, rotations, positions et couleurs
sont calculés par les algorithmes d'origine.

## 2. Sources AS3 et dépendances

Fichiers décompilés utilisés :

| Fichier | Fonctions / données |
| --- | --- |
| `apk-work/decompiled/scripts/scripts/Player.as` | `getGunTextureFrame`, `getModuleFrame`, `generateGun`, `generateRocket`, `recreateTextures`, couleurs et points de tir |
| `apk-work/decompiled/scripts/scripts/Galaxy.as` | `generateAlien`, `generateAlienBody`, `aplyColorsToTexture`, `drawWithBorder`, `aliensColor`, `borderFlt`, `shadowFilter` |
| `apk-work/decompiled/scripts/scripts/Random.as` | LCG `g()`, `rnd()`, `seed()` |
| `apk-work/decompiled/scripts/scripts/gameObjects/Gun.as` | types d'armes et seeds initiales |
| `apk-work/decompiled/scripts/scripts/gameObjects/Module.as` | animation de module 51, mirroring, `_baseImage` |
| `apk-work/decompiled/scripts/scripts/MapGenerator.as` | Perlin Flash — **hors périmètre**, non porté ici |

Dépendances internes retrouvées :

```text
Gun.updtaeView
  -> Player.getGunTextureFrame(type, seed, level)
       -> Random.seed(seed)
       -> generateGun(type, level, 0.06, false, détails)
            -> enfants de la base : Random.g() par enfant
            -> si level > 11 : Random.seed(Random.g() + level*17)
            -> corps : scale = 1 + min(level,11) * facteur
            -> détails : _ship_detail_s ou _alien_details1
       -> Galaxy.aplyColorsToTexture(45, couleur, border 1, frame, 64, 64)

Module
  -> Player.getModuleFrame(type, seed, level)
       -> Random.seed(seed + level)
       -> generateGun(type, level, 0.05/0.07, mirror, _ship_detail_s)
       -> + _hp_back_bg
       -> Galaxy.aplyColorsToTexture(51, couleur, border 1, frame,
            [_module_base2, texture générée])

Player.recreateTextures
  -> Random.seed(7)
  -> 10 × generateRocket(50, level)
       -> Galaxy.aplyColorsToTexture(50, rocketColor, border 2, ..., shadow=true)
  -> pour chaque roquette : _module_fire + roquette filtrée
  -> SEED = Math.random()*100000 (contexte global ; non utilisé par le port)

Galaxy.recreateTextures(seed)
  -> Random.seed(seed + 1332)
  -> 6 × rnd() (matrice de fond), 1 × g() (tileset), 6 × rnd() (aliensColor)
  -> generateAlienBody(eyeSeed, baseAlien, aliensColor, taille)
       -> generateAlien(baseAlien, taille, eyeSeed)
       -> colors border 2, frame 0 puis frame 1
```

Les générateurs dépendent donc des **mêmes pièces** et des **mêmes tirages**
que l'original. Les caches d'atlas (`keyToFrame`, `frameToKey`) ne changent pas
l'algorithme de génération ; ils attribuent seulement un index de texture à une
combinaison `(type, level, seed)`. Ils ne sont pas nécessaires pour cette étape.

### 2.1 Autres générateurs identifiés, hors périmètre

L'analyse du SWF a aussi identifié les générateurs procéduraux suivants ; ils ne
sont volontairement pas portés dans cette étape :

- `MapGenerator.generateMap` : terrain par bruit de Perlin Flash, biais de
  bordure, couloir central et autotile (étape 4, gameplay/carte) ;
- `Background.createBGtextures` : palettes et textures de fond selon la seed ;
- `Player.makeLetter` et `AlienBaseGenerator` : lettres du logo et base alien
  (boss), qui relèvent des étapes 5/7 ;
- les animations/assemblages de modules et de vaisseau construits par le
  hangar, qui relèvent de l'étape 3.

Ces éléments sont mentionnés pour éviter de les confondre avec les quatre
générateurs de textures couverts ici ; ils ne sont ni approximés ni remplacés
dans cette étape.

## 3. RNG ActionScript

`Random.as` :

```text
r = r * 1500130885 + 1645853339 >> 6;   // r est un uint 32 bits
return r / 7493;                        // retour int, troncature
rnd = g() % 200 / 199
```

Le port est dans `scripts/generators/as3_random.gd` :

- état 32 bits non signé ;
- produit calculé puis ramené à 32 bits, décalage arithmétique de 6 bits comme
  `ToInt32`/uint d'AS3 ;
- retour `int(state / 7493.0)` ;
- `rnd()` et `hash()` séparés.

**Correction importante effectuée pendant l'étape** : la première version
appelait `seed(seed_value)` à l'intérieur de `_init`. En GDScript, `seed` entre
en collision avec la fonction globale `seed()` ; l'état restait à 0 et toutes
les seeds produisaient les mêmes détails. La méthode est maintenant
`set_seed()` et un contrôle `rng.state == 7` après `AS3Random.new(7)` fait
partie de `--verify-generators`.

La sémantique exacte du RNG reste le point d'incertitude historique de l'audit
(`docs/AUDIT.md` §8.1) : selon que le runtime AS3 replie le produit modulo 2³²
avant le décalage ou passe par un `Number` double, les séquences divergent. Le
port suit l'hypothèse 32 bits décrite ci-dessus ; elle doit être validée sur un
appareil ou avec des valeurs observées dans l'original.

## 4. Pièces et convention d'ancrage

### 4.1 Extraction

`tools/build_generator_assets.py` utilise FFDec pour exporter les SVG de frames
et lit les PNG correspondants. Il produit `Data/generator_parts.json` :

- **bases** : `33, 34, 36, 37, 38, 39, 41, 45, 50, 51, 52, 54, 138, 163` ;
- **pièces** : `_ship_detail_s` (25 frames), `_rocket_details` (6),
  `_alien_details1` (5), `_enemy_spike` (20), `_enemy_eye` (13),
  `_enemy_jaws` (14), `_enemy_hand`, `_enemy_neck`, `_module_base2`,
  `_module_fire`, `_hp_back_bg`.

Les PNG FFDec sont **recadrés sur les pixels visibles**. Le SVG de frame donne
la translation du premier groupe ; on en déduit la position du coin haut-gauche
du PNG dans le repère du symbole Flash :

```text
origine_crop = (-tx, -ty)          // valeur "origin" du JSON
ancre_dans_le_PNG = -origine_crop  // utilisée par GenImageOps.blit
```

Exemple : `ModuleT_laser` a un crop de `27 × 13` et une origine
`(18.5, 25.8)`. Son PNG doit donc être placé avec son coin haut-gauche à
`(18.5, 25.8)` quand son point d'enregistrement est à `(0,0)`, et tourner
autour du point d'enregistrement. Une première version utilisait `+origine`,
ce qui collait toutes les pièces en haut à gauche ; l'ancre a été corrigée et
les planches `parts-*.png` ont été inspectées après correction.

`childCalls` est le nombre de `<use>` directs dans la frame 1. Il est utilisé
pour consommer les appels `Random.g()` que `generateGun` et `generateAlien`
font sur chaque enfant de la base, avant de générer les détails.

`bodyOrigin` est le point d'enregistrement du `<use id="body">` de la frame 1,
relevé dans le même SVG (`matrix(…, tx, ty)`). `generateGun`,
`generateModule` et `generateRocket` ne changent que l'échelle de cet enfant :
la mise à l'échelle doit donc se faire autour de `bodyOrigin`, sinon l'art
dérive de plusieurs pixels vers les niveaux élevés (9,6 px au niveau 5 pour le
laser) et le balayage de `shootPoint` sur la ligne médiane tombe à côté du
canon.

### 4.2 Limite d'assemblage des bases

L'original construit la base comme un MovieClip dont les enfants sont remis à
une frame aléatoire :

```text
1 + Random.g() % child.totalFrames
```

Le port consomme ces appels mais dessine le PNG aplati de la **frame 1**. Les
variantes internes des enfants de base ne sont donc pas reproduites ; les
détails, spikes, yeux, mâchoires et roquettes le sont, eux, avec leurs frames
aléatoires. Cette limite est volontairement signalée : les silhouettes sont
structurellement fidèles, mais une texture de base peut différer de la variante
exacte qu'aurait produite l'original pour la même seed.

## 5. Algorithmes portés

### 5.1 Armes et tourelles — `TextureGenerator.generate_gun`

Correspondance des bases et des palettes :

| Base | Type | Détail | Couleur | Corps | Miroir | Bordure |
| ---: | --- | --- | --- | ---: | --- | ---: |
| 39 | Laser | `_ship_detail_s` | `laserColors` | 0.06 | non | 1 |
| 37 | Rifle | `_ship_detail_s` | `riffleColors` | 0.06 | non | 1 |
| 41 | Alien gun | `_alien_details1` | `alienColor1` | 0.06 | non | 1 |
| 163 | Plasma | `_ship_detail_s` | `plasmaColors` | 0.06 | non | 1 |
| 34 | Lance-roquettes | `_ship_detail_s` | `rocketLauncherColors` | 0.06 | non | 1 |
| 45 | Custom / gun | `_ship_detail_s` | `customColors` | 0.06 | non | 1 |
| 51 | Cabine | `_ship_detail_s` | `cabinColor` | 0.05 | non | 1 |
| 52 | Bouclier | `_ship_detail_s` | `shieldColor` | 0.07 | oui | 1 |
| 138 | Bouclier 2 | `_ship_detail_s` | `shieldColor2` | 0.07 | oui | 1 |
| 54 | Carburant | `_ship_detail_s` | `fuelColor` | 0.07 | oui | 1 |

Enchaînement exact de `generateGun` :

1. `Random.seed(seed)` est fait par l'appelant.
2. Pour chaque enfant MovieClip de la base : `gotoAndStop(1 + g() % totalFrames)`.
   Le port consomme un `g()` par `childCalls`.
3. `body.scaleX = body.scaleY = 1 + min(level, 11) * facteur`, appliqué
   **autour du point d'enregistrement de l'enfant `body`** (`bodyOrigin` :
   (32,32) pour un canevas 64 × 64, (31,16) pour la roquette 64 × 32), pas
   autour de l'origine du symbole. L'art du canon reste ainsi centré dans la
   texture à tous les niveaux.
4. `rows = level + 1`; si `level > 11` :
   `Random.seed(Random.g() + level * 17)` et `rows = 11`.
5. `midPoint = -MT.midX[base] * bodyScale` si la valeur existe, sinon 0.
6. Rendu de la base dans un canvas `rect.width × rect.height` : la base
   aplatie est placée à `bodyOrigin + (origin − bodyOrigin) × bodyScale`,
   où `origin` est la position de la frame dans le repère du symbole.
7. Scan de la ligne `height / 2` : première et dernière colonnes opaques,
   puis `left = first + 1`, `right = last - 1`. Si la ligne est vide, le port
   reprend l'ancien repli `left = 0`, `right = width - 1` ; l'art étant
   centré (étape 3), aucun canon livré ne le déclenche.
8. `shootPoint = right - rect.width / 2` (hors mode miroir).
9. Pour chaque rangée :
   - `count = 1` si miroir, sinon
     `1 + ((g() % 50)² / 833)` (division entière AS3) ;
   - `scaleY = (0.9 + rnd()*0.2) * (1 + min(level,11) * facteur / 5)` ;
   - `scaleX = scaleY` (les deux commencent à la même valeur) ;
   - `angle = rnd()*20 + 5` ;
   - `angleStep = -9 + rnd()*4` ;
   - `x = left + rnd()*(right-left)` ;
   - `xStep = 3 + rnd()*6` ;
   - `frameSeed = g()` ; frame de détail = `frameSeed % totalFrames + 1`.
10. Pour chaque détail, deux copies sont ajoutées : haut avec
    `scaleY = -scaleY`, rotation `+angle` ; bas avec `scaleY = +scaleY`,
    rotation `-angle`. Les deux positions verticales partent de
    `height / 2` et s'écartent tant que le pixel correspondant de la base est
    opaque.
11. En mode miroir, deux copies supplémentaires sont ajoutées à
    `width - x`, avec `scaleX` négatif et les rotations inversées ; le détail
    utilisé est toujours `_ship_detail_s` comme dans l'original.
12. Après chaque détail : `scaleY *= 0.9`, `angle += angleStep`,
    `x += xStep * scaleY`; on s'arrête si `x > right`.
13. `Galaxy.aplyColorsToTexture(45, couleur, 1, frame, 64, 64)` :
    bordure **type 1** `GlowFilter(0x640000, 1, 1.99, 1.99, 11, 1)` + matrice couleur.
    Les modules utilisent aussi le type 1 ; les aliens et les roquettes utilisent
    le type 2 (`1 × 1.1`).

Le résultat expose `shootPoint`, `midPoint`, `baseScale`, le nombre de pièces
et la taille. Les armes sont rendues en **64 × 64**.

### 5.2 Modules — `TextureGenerator.generate_module`

`getModuleFrame(type, seed, level)` :

1. `Random.seed(seed + level)`.
2. Même `generateGun` que ci-dessus, avec :
   - facteur de corps `0.05` pour la cabine, `0.07` pour les autres ;
   - miroir actif pour `52`, `138`, `54` ;
   - détails `_ship_detail_s`.
3. Ajout de `_hp_back_bg` à la texture générée.
4. `Galaxy.aplyColorsToTexture(51, couleur, 1, frame, -1,
   [_module_base2, texture])` : `_module_base2` est dessiné **sans filtre**,
   la texture générée est dessinée **filtrée avec bordure 1**. Les deux sont
   dans un canvas 64 × 64.

Le `frame` de cache original est un index d'atlas, pas une propriété visuelle.
Le port renvoie directement l'image et les métadonnées (`shootPoint` nul en
mode miroir, `midPoint`, `baseScale`).

### 5.3 Roquettes — `TextureGenerator.generate_rocket`

`generateRocket(50, level)` :

1. `bodyScale = 1 + min(level, 11) * 0.08`.
2. `rows = int(level / 2) + 1`; si `level > 11`, reseed
   `g() + level*17` et `rows = 11`.
3. La base est dessinée à `bodyScale` dans un canvas **64 × 32**.
4. La plage de détails est `32 - 6` à `32 + 7` : `generateRocket` utilise
   `_loc4_.scaleX` (l'échelle du MovieClip complet, 1) et non l'échelle du
   corps. C'est une correction de portage importante.
5. Pour chaque rangée :
   - `scale = 0.8 + rnd()*0.2 * bodyScale` ;
   - `angle = rnd()*10` ;
   - `x = left + rnd()*(right-left)` ;
   - `frameSeed = g()` ; détail `_rocket_details` ;
   - copies haut/bas autour de `height/2`, avec écartement tant que la base
     est opaque.
6. `aplyColorsToTexture(50, rocketColor, 2, ..., shadow=true)` :
   - deux copies bordées `GlowFilter(0x640000,1,1,1.1,11,1)` aux offsets
     `(-4,-2)` et `(-4,+2)` ;
   - `shadowFilter` Flash : matrice ne gardant que `alpha * 0.5` ;
   - copie normale bordée par-dessus.
7. Pour le feu (`with_fire=true`), `_module_fire` est dessiné **sans filtre**
   à `x = 32 - 7*bodyScale`, `y = 16`, à `bodyScale`, puis la roquette filtrée
   est dessinée par-dessus. C'est l'ordre du tableau
   `[moduleFireClip, _loc3_]` de `recreateTextures`.

### 5.4 Aliens — `TextureGenerator.generate_alien`

`Galaxy.generateAlien(base, size, eyeSeed)` avec les bases :

| Taille | Base | Canvas | Facteur de spikes |
| ---: | ---: | --- | ---: |
| 2 (petit) | 33 (`Enemy_s`) | 64 × 64 | 1 |
| 3 (moyen) | 36 (`Enemy_m`) | 128 × 128 | 2 |
| 4 (grand) | 38 (`Enemy_b`) | 128 × 128 | 3 |

Enchaînement :

1. Le **seed des yeux** est un paramètre externe (`param3` dans AS3) ; il vient
   de `Random.g()` dans `Galaxy.recreateTextures`, pas de `generateAlien`.
   Le port l'accepte explicitement (`eyes_seed`) ; en appel autonome il dérive
   une valeur déterministe sans consommer le flux de spikes.
2. Consommation des `childCalls` de la base (2 pour les trois bases).
3. `spikeRows = size * 2`; si `(g() & 0x7F) < 60`, `spikeRows--`.
4. Pour chaque rangée de spikes :
   - `count = 1 + ((g() % 50)² / 833)` (même division entière) ;
   - `scale = 0.7 + rnd()*0.3 * ((size-2)+1)` ;
   - `angle = (rnd()*0.8 + 0.2) * π` ;
   - `angleStep = 0.2 + rnd()*0.4` ;
   - `frameSeed = g()` ; frame `_enemy_spike`.
5. Chaque spike est une paire haut/bas ; les deux partent du centre
   `(width/2, width/2)`, avancent le long de `(cos(angle), -sin(angle))` tant
   que la base est opaque, puis sont dessinés avec les rotations opposées.
6. Yeux : frame `eyesSeed % 13 + 1`; `scale = 0.8 + rnd()*0.2` ;
   `angle = -0.2 + rnd()*0.4`; recherche d'une position x/y dans la moitié
   supérieure de la base (jusqu'à 256 essais) ; yeux du haut et du bas.
7. Mâchoires (taille > 2 et `g() & 1`) : frame `g()%14+1`, recherche d'une
   position à partir de `eye.x + 5 + rnd()*30` sur la ligne médiane, 30 essais
   maximum. La mâchoire est ajoutée **avant** les yeux, comme dans l'original.
8. `aliensColor` : `Random.seed(seedPalette + 1332)`, 6 `rnd()`, 1 `g()`, puis
   6 `rnd()` pour les trois lignes de la matrice
   `[rnd*0.7, rnd*0.7+0.2, 1, 0, 0]`.
9. `aplyColorsToTexture(base, aliensColor, 2, 0, ...)`, puis calcul de
   `attackPoint` sur l'image finale : depuis le centre, on avance tant que le
   pixel est opaque, puis `x - 4 - width/2`.

Les aliens sont rendus en **64 × 64** (taille 2) ou **128 × 128** (tailles 3/4).

### 5.5 Filtres Flash

| Élément | Implémentation | Statut |
| --- | --- | --- |
| `ColorMatrixFilter` | `GenImageOps.apply_color_matrix`, offsets `/255`, clamp | exact sur la formule |
| Bordure type 1 | `GlowFilter(0x640000, 1, 1.99, 1.99, 11, 1)` | glow approximé par flou de boîte séparable |
| Bordure type 2 | `GlowFilter(0x640000, 1, 1, 1.1, 11, 1)` | idem |
| Ombre roquette | deux copies bordées + alpha × 0.5 | structure exacte, glow approximé |
| Composition alpha | `GenImageOps._blend_pixel` en alpha non prémultiplié | approximation CPU |

Le flou exact de `GlowFilter` (qualité, noyau, gestion du canal alpha) n'est pas
documenté dans le SWF. Le port utilise un flou de boîte de rayon
`ceil(blurX)`/`ceil(blurY)` et une force de 11 ; les contours sont donc très
proches mais pas bit-à-bit.

## 6. API et fichiers

```text
scripts/generators/
  as3_random.gd          LCG et test de seed
  image_ops.gd           canvas, blit transformé, alpha, matrices, glow, métriques
  palettes.gd            matrices de couleur exactes et aliensColor
  texture_generator.gd   les quatre générateurs et les filtres roquette
  generator_batch.gd     jeu de 72 entrées, rendu, vérification
scripts/autoload/
  generator_assets.gd    chargement/cache des PNG + origines/childCalls
scripts/viewer/
  generator_lab.gd       atelier interactif
scenes/
  generator_lab.tscn     route `generators`
Data/
  generator_parts.json   métadonnées d'ancrage (schéma projet reborn.generator-parts/1)
tools/
  build_generator_assets.py   extraction FFDec + origines
  make_generator_contacts.py  planches de contrôle
  validate_generators.py      contrôle Pillow indépendant
docs/renders/generators/
  validation/                 72 PNG + manifest.json
  validation-*.png            planches par catégorie
  generator-lab.png           capture de l'atelier
  verify-report.json          rapport GDScript
  validation-report.json      rapport Pillow
```

API principale :

```gdscript
var gun := TextureGenerator.generate_gun(39, 7, 2)
var module := TextureGenerator.generate_module(51, 42, 3)
var rocket := TextureGenerator.generate_rocket(5, 777, true)
var alien := TextureGenerator.generate_alien(3, 8099, 1339, 42)
```

Chaque résultat contient `image`, `width`, `height`, les paramètres et les
points utiles (`shootPoint`, `midPoint`, `attackPoint`, `details`, `spikes`,
`jaws`, `eyesSeed`, etc.). Les images renvoyées par `GeneratorAssets` sont en
cache : les appelants ne doivent pas les modifier ; les générateurs dessinent
dans un canvas neuf.

## 7. Outils

### Atelier interactif

```bash
"$GODOT" --path . -- --generator-lab
```

La route `generators` est aussi disponible via `Router.goto("generators")`.
L'atelier permet :

- de choisir la catégorie et le type/base ;
- de changer la seed, le niveau et la seed de palette des aliens ;
- de générer l'aperçu et lire dimensions, alpha, bbox, couleurs, points ;
- de comparer six seeds dans une bande de vignettes.

La capture de contrôle est
`docs/renders/generators/generator-lab.png` (1280 × 720). La capture UI doit
être lancée **avec une fenêtre** (pas `--headless`) : en headless,
`RenderingServer.frame_post_draw` ne se déclenche pas dans cet environnement.

### CLI de validation

```bash
# Test GDScript : 72 entrées, deux générations identiques, dimensions, alpha,
# sensibilité à la seed. Écrit verify-report.json.
"$GODOT" --headless --path . -- --verify-generators

# Rendu des 72 PNG + manifest.json (headless OK).
"$GODOT" --headless --path . -- \
  --render-generators=docs/renders/generators/validation

# Planches de contrôle (Pillow).
python tools/make_generator_contacts.py

# Contrôle indépendant des PNG et du manifeste.
python tools/validate_generators.py
```

### Régénérer les métadonnées

```bash
python tools/build_generator_assets.py
```

Le script nécessite Java + `tools/ffdec/ffdec-cli.jar` et le SWF extrait. Il ne
modifie pas les images et ne réécrit que `Data/generator_parts.json`.

## 8. Validation

### 8.1 Jeu de seeds

Même liste pour les quatre catégories :

`7, 42, 99, 123, 777, 1337, 2221, 7960, 8099, 92173, 54330, 266226`

Les armes couvrent les six bases ; les modules couvrent les quatre types ; les
roquettes alternent base seule et base + feu ; les aliens couvrent les trois
tailles pour chaque seed.

### 8.2 Résultats mesurés

Rapport `docs/renders/generators/validation-report.json` :

| Catégorie | Entrées | Seeds | Images distinctes | Couverture alpha | Couleurs visibles | Canvas |
| --- | ---: | ---: | ---: | --- | --- | --- |
| Armes | 12 | 12 | 12 | 0.1416 – 0.3010 | 286 – 627 | 64 × 64 |
| Modules | 12 | 12 | 12 | 0.6123 – 0.6162 | 896 – 1173 | 64 × 64 |
| Roquettes | 12 | 12 | 12 | 0.2104 – 0.4717 | 219 – 590 | 64 × 32 |
| Aliens | 36 | 12 | 36 | 0.1691 – 0.5503 | 381 – 2019 | 64/128 |

Les bboxes et couvertures sont cohérentes avec les pièces de départ et les
transformations (pas d'image vide, pas de débordement systématique). Les
planches sont :

- `docs/renders/generators/validation-guns.png`
- `docs/renders/generators/validation-modules.png`
- `docs/renders/generators/validation-rockets.png`
- `docs/renders/generators/validation-aliens.png`
- `docs/renders/generators/validation-overview.png`

### 8.3 Tests de reproductibilité

| Test | Résultat |
| --- | --- |
| `--verify-generators` : 72 × 2 générations, comparaison octet par octet | **OK**, 0 échec |
| Même seed + mêmes paramètres dans un second processus | **OK**, 72/72 SHA-256 identiques |
| Seeds 7 vs 42 pour chaque catégorie | **OK**, images différentes |
| Dimensions attendues (64², 64×32, 64²/128²) | **OK** |
| Alpha non vide / couverture minimale | **OK** |
| `tools/validate_generators.py` | **OK**, 0 échec |
| Étape 1 : `--verify-data` | **OK**, 12/12 JSON |
| Étape 1 : rendu des 11 scènes | **OK**, 11/11 PNG, comparaison aux rendus existants |
| Étape 1 : `tools/compare_renders.py` | **OK**, 11/11 |

### 8.4 Comparaison aux références disponibles

Les références disponibles sont :

- les **pièces FFDec** (`parts-base.png`, `parts-details.png`,
  `parts-alien.png`) : elles confirment les formes, les origines, les tailles de
  frames et les palettes brutes ;
- les **captures d'écrans** (`docs/renders/reference/craft.png`, `hangar.png`,
  `level1.png`) : elles confirment l'échelle et le style des modules/armes dans
  l'interface, mais **ne fournissent pas d'image générée pour une seed donnée**.

La comparaison est donc structurelle et visuelle :

- les modules produits ont la coque `_module_base2`, la barre de PV et les
  variantes de couleur attendues ; les rayons/tailles restent dans le canvas
  64 × 64 ;
- les roquettes ont la forme 64 × 32, le corps qui grandit avec le niveau, les
  détails `_rocket_details` et le feu bleu à gauche ;
- les aliens ont les yeux, spikes, mâchoires et palettes variables ; les
  tailles 2/3/4 utilisent bien 64/128/128 ;
- les armes couvrent les six bases et les palettes du code.

**Limite de validation** : aucune capture de l'original « seed → texture »
n'est disponible dans le dépôt. On ne peut donc pas affirmer que les 72 images
sont pixel-identiques aux textures originales ; on peut seulement vérifier que
les règles, les paramètres, les pièces et les dimensions sont ceux du code AS3.
Une validation humaine avec des captures de l'original (même seed, même
niveau, mêmes types) reste nécessaire.

## 9. Limites et incertitudes restantes

1. **Frames internes des bases non reproduites** (priorité haute) : les enfants
   des bases sont randomisés dans l'original ; le port consomme les appels mais
   utilise la frame 1 du PNG aplati. Les silhouettes de base peuvent donc
   différer de la variante exacte.
2. **GlowFilter approximé** : flou de boîte CPU, pas le noyau Flash exact ;
   les contours et l'intensité du rouge peuvent varier de quelques niveaux.
3. **Composition bitmap** : échantillonnage bilinéaire et alpha non prémultiplié
   en CPU, au lieu du rendu vectoriel/bitmap Flash. Les rotations et échelles
   sont géométriquement les mêmes, mais les franges peuvent différer.
4. **RNG global** : le port modélise une seed autonome par générateur. Dans le
   jeu, `Random` est un état global partagé entre la génération de la galaxie,
   des armes, des modules et des aliens. Les seeds d'yeux et certaines
   séquences dépendent de cet état ; l'API expose donc `eyes_seed` pour les
   aliens, mais les appels réels du jeu devront fournir la valeur issue du
   flux global.
5. **Sémantique 32 bits du RNG** : voir §3 ; variante A/B de l'audit non
   tranchée.
6. **Pas d'images originales par seed** : validation structurelle/visuelle
   seulement.
7. **Hors périmètre** : `MapGenerator` (Perlin Flash), les cartes, les mains et
   cous des aliens/boss, les modules de jeu et le gameplay. Les pièces
   `_enemy_hand`/`_enemy_neck` sont inventoriées mais ne sont pas utilisées par
   `Galaxy.generateAlien`.
8. **Cache d'atlas** : les frames originales sont indexées dans `MT` et
   réutilisées ; le port renvoie des `Image` directes. L'identité visuelle est
   la même, mais le cache/atlas de l'étape 3+ reste à concevoir.
9. **Cas `default` de `getGunTextureFrame`** : la couleur aléatoire via
   `ColorPicker` n'est pas exposée ; seules les bases connues du jeu sont
   supportées.

## 10. Fichiers touchés

Créés :

- `scripts/generators/{as3_random,image_ops,palettes,texture_generator,generator_batch}.gd`
- `scripts/autoload/generator_assets.gd`
- `scripts/viewer/generator_lab.gd`
- `scenes/generator_lab.tscn`
- `Data/generator_parts.json`
- `tools/{build_generator_assets,make_generator_contacts,validate_generators}.py`
- `docs/STEP2.md`
- `docs/renders/generators/*` (pièces, validation, planches, rapports, capture)
- `docs/renders/generators/validation/*` (72 PNG + manifest)

Modifiés :

- `project.godot` : autoload `GeneratorAssets`
- `scripts/autoload/app.gd` : options `--generator-lab`,
  `--verify-generators`, `--render-generators`, version étape 2
- `scripts/autoload/router.gd` : route `generators`
- `scripts/main.gd` : modes CLI et capture de l'atelier

Aucune scène de l'étape 1, aucun `SceneView`, aucun JSON source, aucun asset
extrait n'a été modifié.

## 11. Prochaine étape

Ne pas démarrer l'étape 3 (vaisseau, grille, hangar) avant validation humaine
de cette étape 2. La validation attendue porte en priorité sur :

- la fidélité des silhouettes d'armes/modules/aliens avec des captures de
  l'original pour les mêmes seeds ;
- la confirmation de la sémantique du RNG AS3 ;
- l'acceptation ou non de la limite des frames internes des bases.
