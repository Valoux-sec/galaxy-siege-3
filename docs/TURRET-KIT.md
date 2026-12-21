# Kit de calques des tourelles 60/61/62 — Railgun, Scatter Cannon, Tesla Coil

Kit de sprites séparés pour les neuf tourelles HD des armes 60/61/62 (trois
paliers chacune), livré le 20 décembre 2026 dans `assets/sprites/turrets/`.
Chaque élément est un PNG indépendant à fond transparent, sur le canevas exact
de la tourelle source (512 px de large) : les calques se superposent à la même
origine `(0, 0)` et leur assemblage dans l'ordre `z` croissant redonne le PNG
source `assets/sprites/<famille>_tier<N>.png` **pixel pour pixel**.

Règle de production : aucun élément animable et aucun effet visuel n'est
fusionné avec le corps statique. Dès qu'un élément peut bouger, tourner,
apparaître, disparaître ou changer d'apparence, il a son propre PNG.

Manifeste version 2 (20 décembre 2026) : la progression des niveaux 1 à 20
passe par des déblocages échelonnés (`min_level`) et une croissance linéaire
(`scale_from`) des pièces secondaires et énergétiques ; le kit est branché
dans le hangar, l'atelier des modules et le jeu (`scripts/game/turret_kit.gd`).

## 1. Classement des composants

| Catégorie | Définition | Calques (tourelles) | Effets partagés |
| --- | --- | ---: | ---: |
| **A. Statique** | ne bouge jamais : socle, blindage, plaques, supports, grille fixe du foyer | 9 (`turret_base.png`) | — |
| **B. Animable** | tourne, recule ou pulse : canons, noyaux énergétiques | 27 | — |
| **C. Effets visuels** | apparaît, disparaît, scintille : canal d'énergie, lueurs, orbe, éclairs | 21 | 10 |

Total : 57 calques de tourelle (9 A, 27 B, 21 C) et 10 effets partagés (C),
soit 67 PNG + `manifest.json`.

- **Railgun** : `turret_base` (A) ; `turret_cannon` (B, orientation + recul) ;
  `turret_energy_core*` (B, noyau principal dès le niveau 1, puis
  `energy_core_rear` à 11 et `energy_core_left` à 19 ; l'optique avant
  `energy_core_front` arrive avec la coque du palier 3 au niveau 15) ;
  `turret_beam` (C, canal d'énergie entre les rails) ;
  `turret_muzzle_glow` (C, lueur des pointes et de la bouche).
- **Scatter Cannon** : `turret_base` (A, grille fixe du foyer comprise, foyer
  éteint et creux) ; `turret_energy_core` (B, feu du foyer **derrière** la
  grille, `z = 0`, il se voit à travers les barreaux) ;
  `turret_cannon_barrel1..N` (B, un calque par canon : 2, 3 puis 4, chacun
  avec son pivot et son recul) ; `turret_muzzle_glow_barrelN` ou
  `turret_vent_glow_barrelN` (C, une lueur par canon, alignée sur le sien).
- **Tesla Coil** : `turret_base` (A, logement du noyau et support de bobine) ;
  `turret_cannon` (B, bobines de cuivre et fourche) ; `turret_energy_core`
  (B, noyau violet du socle) ; `turret_energy_orb` (C, boule d'énergie entre
  les branches) ; `turret_lightning` (C, arcs et halo cyan-blanc autour de
  l'orbe, la fourche reste creuse sans l'orbe) ; tous trois grandissent avec
  le niveau.

Le détail par tourelle (calques, catégories, rôles, z, pivots, boîtes, nombre
de pixels opaques) est dans `assets/sprites/turrets/manifest.json`.

## 2. Calques par tourelle

Ordre d'assemblage : `z` croissant. Pivots en pixels du canevas `512 × H`.

| Tourelle | z | Cat. | Calque (`<famille>/tier<N>/`) | Pivot | Dès niveau | Croissance |
| --- | ---: | :---: | --- | --- | ---: | ---: |
| `railgun_tier1` | 5 | B | `turret_cannon.png` | (111, 102) | 1 | — |
|  | 10 | A | `turret_base.png` | (111, 98,5) | 1 | — |
|  | 15 | C | `turret_beam.png` | (336,5, 102) | 1 | 0,94 → 1 |
|  | 16 | C | `turret_muzzle_glow.png` | (487,5, 106,5) | 1 | — |
|  | 20 | B | `turret_energy_core.png` | (111, 98,5) | 1 | 0,9 → 1 |
| `railgun_tier2` | 5 | B | `turret_cannon.png` | (147,5, 100) | 1 | — |
|  | 10 | A | `turret_base.png` | (147,5, 96,5) | 1 | — |
|  | 15 | C | `turret_beam.png` | (339,5, 100) | 1 | 0,94 → 1 |
|  | 16 | C | `turret_muzzle_glow.png` | (498, 101) | 1 | — |
|  | 20 | B | `turret_energy_core.png` | (147,5, 96,5) | 1 | 0,9 → 1 |
|  | 20 | B | `turret_energy_core_rear.png` | (147,5, 196,5) | 11 | 0,9 → 1 |
| `railgun_tier3` | 5 | B | `turret_cannon.png` | (135, 120) | 1 | — |
|  | 10 | A | `turret_base.png` | (135, 120) | 1 | — |
|  | 15 | C | `turret_beam.png` | (347,5, 120) | 1 | 0,94 → 1 |
|  | 16 | C | `turret_muzzle_glow.png` | (489,5, 120) | 1 | — |
|  | 20 | B | `turret_energy_core.png` | (135, 120) | 1 | 0,9 → 1 |
|  | 20 | B | `turret_energy_core_front.png` | (218, 120) | 1 | 0,9 → 1 |
|  | 20 | B | `turret_energy_core_left.png` | (48, 120,5) | 19 | 0,9 → 1 |
| `scatter_tier1` | 0 | B | `turret_energy_core.png` | (150, 96,5) | 1 | 0,86 → 1 |
|  | 4 | B | `turret_cannon_barrel1.png` | (150, 63,5) | 1 | — |
|  | 5 | B | `turret_cannon_barrel2.png` | (150, 128) | 1 | — |
|  | 10 | A | `turret_base.png` | (150, 96,5) | 1 | — |
|  | 15 | C | `turret_muzzle_glow_barrel1.png` | (493, 63,5) | 1 | 0,92 → 1 |
|  | 15 | C | `turret_muzzle_glow_barrel2.png` | (493,5, 128) | 1 | 0,92 → 1 |
| `scatter_tier2` | 0 | B | `turret_energy_core.png` | (157, 92,5) | 1 | 0,86 → 1 |
|  | 4 | B | `turret_cannon_barrel1.png` | (157, 63,5) | 1 | — |
|  | 5 | B | `turret_cannon_barrel2.png` | (157, 93,5) | 11 | — |
|  | 6 | B | `turret_cannon_barrel3.png` | (157, 124) | 1 | — |
|  | 10 | A | `turret_base.png` | (157, 92,5) | 1 | — |
|  | 15 | C | `turret_vent_glow_barrel1.png` | (292,5, 63,5) | 1 | 0,92 → 1 |
|  | 15 | C | `turret_vent_glow_barrel2.png` | (290,5, 93,5) | 11 | 0,92 → 1 |
|  | 15 | C | `turret_vent_glow_barrel3.png` | (293, 124) | 1 | 0,92 → 1 |
| `scatter_tier3` | 0 | B | `turret_energy_core.png` | (162, 119,5) | 1 | 0,86 → 1 |
|  | 4 | B | `turret_cannon_barrel1.png` | (162, 82,5) | 1 | — |
|  | 5 | B | `turret_cannon_barrel2.png` | (162, 116,5) | 1 | — |
|  | 6 | B | `turret_cannon_barrel3.png` | (162, 151) | 1 | — |
|  | 7 | B | `turret_cannon_barrel4.png` | (162, 180,5) | 19 | — |
|  | 10 | A | `turret_base.png` | (162, 119,5) | 1 | — |
|  | 15 | C | `turret_muzzle_glow_barrel1.png` | (456,5, 82,5) | 1 | 0,92 → 1 |
|  | 15 | C | `turret_muzzle_glow_barrel2.png` | (457,5, 116,5) | 1 | 0,92 → 1 |
|  | 15 | C | `turret_muzzle_glow_barrel3.png` | (457,5, 151) | 1 | 0,92 → 1 |
|  | 15 | C | `turret_muzzle_glow_barrel4.png` | (457, 180,5) | 19 | 0,92 → 1 |
| `tesla_tier1` | 5 | B | `turret_cannon.png` | (127,5, 104,5) | 1 | — |
|  | 10 | A | `turret_base.png` | (127,5, 105,5) | 1 | — |
|  | 20 | B | `turret_energy_core.png` | (127,5, 105,5) | 1 | 0,9 → 1 |
|  | 30 | C | `turret_energy_orb.png` | (457,5, 104,5) | 1 | 0,82 → 1 |
|  | 40 | C | `turret_lightning.png` | (457,5, 104,5) | 1 | 0,88 → 1 |
| `tesla_tier2` | 5 | B | `turret_cannon.png` | (103, 117) | 1 | — |
|  | 10 | A | `turret_base.png` | (103, 108,5) | 1 | — |
|  | 20 | B | `turret_energy_core.png` | (103, 108,5) | 1 | 0,9 → 1 |
|  | 30 | C | `turret_energy_orb.png` | (426, 117) | 1 | 0,82 → 1 |
|  | 40 | C | `turret_lightning.png` | (426, 117) | 1 | 0,88 → 1 |
| `tesla_tier3` | 5 | B | `turret_cannon.png` | (114, 127,5) | 1 | — |
|  | 10 | A | `turret_base.png` | (114, 129,5) | 1 | — |
|  | 20 | B | `turret_energy_core.png` | (114, 129,5) | 1 | 0,9 → 1 |
|  | 30 | C | `turret_energy_orb.png` | (410,5, 127,5) | 1 | 0,82 → 1 |
|  | 40 | C | `turret_lightning.png` | (410,5, 127,5) | 1 | 0,88 → 1 |

Conventions de pivot : pivot du socle = centre du noyau principal (ou du foyer
pour Scatter, du noyau pour Tesla) ; pivot d'un canon = `(x du noyau, y de son
axe)` (un pivot par canon Scatter, `z` 4, 5, 6 puis 7) ; recul sur `-X` (les
canons coulissent sous le socle, `z` base 10 > `z` canon) ; pivot des noyaux =
leur centre ; pivot de la bouche ou des lueurs = centre de la zone ; pivot de
l'orbe et des éclairs = centre de l'orbe. Les colonnes « Dès niveau » et
« Croissance » reprennent `min_level` et `scale_from` du manifeste (— = pas de
croissance, échelle 1,0).

### Géométrie de jeu (identique à `HangarAssets._hd_turret_metrics`)

| Tourelle | Canevas | `scale` | `game_pivot_x` | `game_center_y` | `game_rear` | `game_visible_height` | Axe canon `y` | `ring_pivot` |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| `railgun_tier1` | 512×215 | 0.12024 | 121.43 | 107.5 | −14 | 25.13 | 102 | (111, 98.5) |
| `railgun_tier2` | 512×293 | 0.127932 | 147.43 | 108.5 | −14 | 26.99 | 100 | (147.5, 96.5) |
| `railgun_tier3` | 512×249 | 0.11976 | 121.9 | 124.5 | −14 | 29.1 | 120 | (135, 120) |
| `scatter_tier1` | 512×283 | 0.131579 | 157.4 | 92.5 | −14 | 23.55 | 95.75 | (150, 96.5) |
| `scatter_tier2` | 512×305 | 0.135135 | 166.6 | 97.5 | −14 | 25.54 | 93.67 | (157, 92.5) |
| `scatter_tier3` | 512×294 | 0.125786 | 141.3 | 126.5 | −14 | 31.07 | 132.62 | (162, 119.5) |
| `tesla_tier1` | 512×211 | 0.12 | 121.67 | 105.5 | −14 | 24.6 | 104.5 | (127.5, 105.5) |
| `tesla_tier2` | 512×232 | 0.12 | 121.67 | 116 | −14 | 27.12 | 117 | (103, 108.5) |
| `tesla_tier3` | 512×261 | 0.11976 | 121.9 | 130.5 | −14 | 30.54 | 127.5 | (114, 129.5) |

`scale = 60 / largeur_dense` : largeur visible 60 px, bouche à 46 px du pivot
(`game_muzzle = 46`, `game_rear = −14`), `game_pivot_x` et `game_center_y`
placent le pivot dans le repère du module. Points utiles dans le manifeste :
`muzzle_point` (bout du canon), `tip_point` (bout de la fourche Tesla),
`orb_point` (centre de l'orbe Tesla), `barrel_axis_y`.

## 3. Progression progressive (niveaux 1 à 20)

Trois mécanismes se cumulent pour que chaque niveau ne change que peu le
dessin ; le détail chiffré est dans `manifest.json > progression` :

1. **Paliers de coque** (inchangés) : niveaux 1-7 → tier 1, 8-14 → tier 2,
   15-20 → tier 3.
2. **Déblocages échelonnés (`min_level`)** : un calque n'est dessiné qu'à
   partir de son niveau ; les pièces masquées laissent voir le socle.
   - Railgun : tier 2, `energy_core_rear` à 11 ; tier 3, `energy_core_left`
     à 19 (l'optique avant `energy_core_front` arrive avec la coque du palier
     3 à 15) → 1 noyau (niv. 1-10), 2 noyaux (niv. 11-18, arrière puis
     optique avant), 3 noyaux seulement aux niveaux 19-20.
   - Scatter : tier 2, `cannon_barrel2` et `vent_glow_barrel2` à 11 ;
     tier 3, `cannon_barrel4` et `muzzle_glow_barrel4` à 19 → 2 canons
     (niv. 1-10), 3 canons (niv. 11-18), 4 canons seulement aux niveaux
     19-20.
   - Tesla : aucun déblocage, croissance seule.
3. **Croissance linéaire (`scale_from`)** : pour chaque calque énergétique,
   `k = scale_from + (1 − scale_from) × (niveau − 1) / 19`, appliqué autour du
   pivot du calque ; `k = 1` au niveau 20 (art source exact).
   - Railgun : noyaux 0,90, `beam` 0,94.
   - Scatter : feu du foyer 0,86, lueurs 0,92.
   - Tesla : noyau 0,90, orbe 0,82, éclairs 0,88.

Soit 6 calques déblocables et 30 calques à croissance dans le manifeste.

## 4. Effets visuels partagés

Détourés depuis dix rendus Gemini sur fond vert chroma archivés dans
`docs/art-sources/turrets-fx/` (détourage alpha, désaturation du vert,
recadrage serré, canevas 256×256 ou 320×160, marge 3 px, LANCZOS). Les prompts
sont archivés dans `tools/build_turret_kit.py` (dictionnaire `EFFECTS`). Les
PNG finaux sont dans
`assets/sprites/turrets/<famille>/effects/` et
`assets/sprites/turrets/effects/turret_explosion.png`.

| Clé | Fichier | Canevas | Ancre | `game_width` | `scale` | Pivot |
| --- | --- | --- | --- | ---: | ---: | --- |
| `rail_muzzle_flash` | `railgun/effects/turret_muzzle_flash.png` | 256×256 | bouche | 26 | 0.133333 | (128.5, 127.5) |
| `scatter_muzzle_flash` | `scatter/effects/turret_muzzle_flash.png` | 256×256 | bouche | 26 | 0.126829 | (127.5, 127) |
| `tesla_muzzle_flash` | `tesla/effects/turret_muzzle_flash.png` | 256×256 | bouche | 28 | 0.14433 | (128, 127.5) |
| `rail_projectile` | `railgun/effects/turret_projectile.png` | 320×160 | centre | 22 | 0.080586 | (163.5, 80) |
| `scatter_projectile` | `scatter/effects/turret_projectile.png` | 320×160 | centre | 16 | 0.065844 | (169.5, 80) |
| `tesla_projectile` | `tesla/effects/turret_projectile.png` | 320×160 | centre | 18 | 0.080717 | (170.5, 79.5) |
| `rail_charge` | `railgun/effects/turret_charge.png` | 256×256 | bouche | 26 | 0.116071 | (128, 128.5) |
| `scatter_charge` | `scatter/effects/turret_charge.png` | 256×256 | bouche | 26 | 0.115044 | (128, 127.5) |
| `tesla_charge` | `tesla/effects/turret_charge.png` | 256×256 | bouche | 26 | 0.116071 | (128, 127) |
| `explosion` | `effects/turret_explosion.png` | 256×256 | centre | 40 | 0.184332 | (127.5, 128) |

Les effets sont communs aux trois paliers d'une famille. `z` : au-dessus des
calques de la tourelle. Direction : canon vers la droite (comme les sources),
faire pivoter le projectile avec l'angle du tir.

**Utilisation en jeu (20 décembre 2026)** : les quatre types d'effets du kit
sont branchés dans les tirs des tourelles 60/61/62, avec les ancres et
largeurs du manifeste (`TURRET_KIT.effect_entry`, `effect_key`,
`effect_texture`, `effect_anchor`, `effect_pivot`, `effect_scale`,
`draw_effect`) :

- **Flash de bouche** (`*_muzzle_flash`, ancre `muzzle`) : créé par
  `WeaponSystem._emit_shot` (`GameEffect.create_shot_muzzle`) au moment du tir,
  dans le contrôleur — donc aussi en mode rendu, sans écran ni audio — posé sur
  `gun.muzzle_position()`, tourné de l'angle du tir, vie 0,16 s avec croissance
  16 % et fondu ; les autres armes gardent l'animation 87 `Bullet_shoot`,
  utilisée aussi en repli si le kit manque.
- **Projectile** (`*_projectile`, ancre `center`) : dans
  `GameView._draw_projectiles`, le Railgun (60) dessine `rail_projectile` à la
  place du rond de tête (traînée de lignes conservée), le Scatter (61) dessine
  `scatter_projectile` à la place de la texture 82 avec sa traînée orangée, le
  Tesla (62) fait avancer `tesla_projectile` de la bouche vers chaque cible le
  long de l'éclair pendant les 8 frames de l'arc (la queue suit le segment).
- **Chargement** (`*_charge`, ancre `muzzle`) : `GameView._draw_turret_charges`
  dessine l'anneau à la bouche quand la tourelle tient une cible et que le tir
  approche : fenêtre = moitié du cooldown, plafonnée à 16 frames et jamais
  moins de 4 ; échelle 0,68 → 1,0 et alpha croissant avec une pulsation
  déterministe, puis le flash prend le relais.
- **Explosion** (`explosion`, ancre `center`, commune aux trois familles) :
  `GameEffect.create_weapon_hit` remplace l'impact VFX par l'explosion du kit
  (vie 0,30 s, croissance 35 %) pour les impacts des tirs 60/61/62 : cible
  touchée par le Railgun (`GameProjectile._update_rail`), par les plombs du
  Scatter (`CollisionSystem.apply_projectile_damage`), par chaque chaîne Tesla
  (`ProjectileSystem.spawn_tesla_arc`) et sur les astéroïdes
  (`LevelEnvironment.resolve_projectile_hits`) ; les autres tirs gardent les
  impacts VFX.SmallHit / BigHit / Impact.

## 5. Assemblage dans le moteur

Le kit est branché dans le jeu par `scripts/game/turret_kit.gd` (sans
`class_name`, préchargé par `HangarAssets`, `GameView` et les tests) :

- **Hangar et atelier** : `HangarAssets._add_gun` ajoute les calques du kit
  pour le palier courant (filtrés par `min_level` et le niveau du module) ; le
  lab (`--verify-modules`) compte 1 298 couches pour 347 modules visibles.
- **Tri des calques** : `TURRET_KIT._visible_layers(entry, niveau)` filtre
  `min_level` et trie par `z` croissant (stable pour un même `z`), pour les
  écrans (`static_layers`) comme pour le jeu (`draw`) : le foyer Scatter
  (`z = 0`) est dessiné avant les canons et le socle (derrière la grille),
  l'orbe Tesla (`z = 30`) avant les éclairs (`z = 40`).
- **Jeu** : `GameView._draw_module` dessine la tourelle en un seul appel
  `TURRET_KIT.draw(canvas, module, at, angle, frames, tint)`, avec rotation de
  visée (`weapon_angle`) pour un module qui tire, sinon `art_rotation` ;
  `_draw_support_wings` applique la teinte alliée aux modules du joueur.
- **Ordre et offsets** : `offset = base_offset + (Q − center) × s × (1 − k)`
  où `Q` est le pivot du calque, `s = geometry.scale` et
  `k = level_scale(min_level, scale_from, niveau)` : les pièces secondaires et
  le socle restent fixes, les noyaux, lueurs, `beam`, `energy_orb` et
  `lightning` grandissent autour de leur pivot avec le niveau.
- **Recul** : `cannon*`, `beam`, `muzzle_glow*`, `vent_glow*`,
  `energy_orb` et `lightning` reculent sur `−X` ; le socle et les
  `energy_core*` ne bougent pas. En jeu, `kick = clamp(-gun.recoil / 7, 0, 1)`
  amplifie l'intensité des lueurs, du `beam`, de l'orbe et des éclairs.
- **Animation** : pulsation d'échelle et alpha déterministes depuis
  `time_frames` et `module.cell` ; aucun état aléatoire. Au niveau 20,
  `k = 1` et l'échelle vaut 1,0 : l'assemblage par `z` croissant reste l'art
  source exact.
- **Effets dessinés** : `TURRET_KIT.draw_effect(canvas, clé, at, rotation,
  scale_mul, alpha, tint)` applique la transformation `(at, rotation, échelle)`
  et dessine `Rect2(−pivot, taille du canevas)` : l'échelle vaut
  `game_width / dense_rect[2] × scale_mul`, donc la zone dense mesure
  exactement `game_width` pixels en jeu, et le pivot du manifeste tombe sur
  l'ancre (`muzzle` ou `center`). `GameEffect` porte `kit_effect` et
  `kit_grow` ; `GameView._draw_effects` applique le fondu et la croissance
  pendant la vie de l'effet, puis remet la transformation à zéro.
- **Repli** : si le manifeste ou une texture manque, `TURRET_KIT.usable` est
  faux, `static_layers()` renvoie `[]` et `HangarAssets._add_gun` garde
  l'ancien composite `railgun_tierN.png` / `scatter_tierN.png` /
  `tesla_tierN.png` ; pour les effets, `create_shot_muzzle` retombe sur
  l'animation 87 et `create_weapon_hit` sur l'impact VFX. `draw_effect` renvoie
  faux si la clé ou la texture manque, et les projectiles / anneaux de
  chargement gardent leur dessin d'origine.

Pivot : `layer.pivot` est exprimé dans le canevas du calque (origine en haut à
gauche, pivot module `origin = (game_pivot_x, game_center_y)`). Un point `P`
du canevas se dessine à `pos + (P − origin).rotated(angle) * scale`. Le feu du
foyer Scatter (`z = 0`) est dessiné **avant** le socle pour apparaître derrière
la grille ; l'orbe Tesla (`z = 30`) puis les éclairs (`z = 40`) se superposent
au-dessus de la fourche. Le manifeste est inclus dans les cinq presets
d'export (`export_presets.cfg`, `tools/check_export_hygiene.py`).

## 6. Reconstruire le kit

```bash
# Reconstruction complète (raws des effets lus par défaut dans
# docs/art-sources/turrets-fx/, planche contact mise à jour) :
python tools/build_turret_kit.py --sheet docs/renders/turrets/parts-sheet.png

# Contrôle complet dans un dossier temporaire :
python tools/build_turret_kit.py --out <temp>

# Variante avec un autre dossier de rendus bruts (fx_*.png, fond vert chroma) :
python tools/build_turret_kit.py --raw-effects <dossier_fx> --out assets/sprites/turrets
```

Par défaut, `--raw-effects` pointe sur `docs/art-sources/turrets-fx/` : les
dix effets sont donc retraités et le kit complet se reconstruit depuis un dépôt
propre (résultat identique octet pour octet au kit versionné). Si un rendu brut
manque dans le dossier fourni, l'effet déjà présent dans la sortie est relu ;
une sortie neuve incomplète est refusée par le préflight **avant** toute
écriture. Le script vérifie que l'assemblage des calques par `z` croissant est
**identique au pixel près** au PNG source et s'arrête en erreur sinon. Il écrit
`manifest.json` version 2 (catégories A/B/C, rôles, z, pivots, boîtes,
géométrie de jeu, `min_level`, `scale_from`, section `progression`, compteurs
`gated_layers` / `growing_layers`, prompts des effets), retire les anciens
composites `scatter/tier*/turret_cannon.png` remplacés par les canons séparés
et, avec `--sheet`, la planche contact
`docs/renders/turrets/parts-sheet.png` (tourelle assemblée puis calques séparés
par z croissant, pour les 9 tourelles).

## 7. Contrôles et limites

- **Assemblage exact** : les 9 tourelles passent l'assertion du script
  (différence 0 pixel avec `assets/sprites/<nom>.png`), sources inchangées.
- **Contrôles de jeu** : `--verify-game` (1 184 contrôles, dont
  `_test_turret_kit_progression` : 18 contrôles, déblocages aux bons niveaux,
  croissance linéaire, recul des canons et effets mobiles sur les trois
  familles (socle et noyaux fixes), ordre de dessin (foyer Scatter derrière
  la grille, orbe Tesla avant les éclairs), pulsation des noyaux inchangée
  par le recul, repli sur le composite PNG quand une texture ou le manifeste
  manque, puis les 4 contrôles des effets : 10 clés et ancres du manifeste,
  échelle `game_width / dense_rect[2]` et pivot dessiné sur l'ancre via
  `KitLayerRecorder`, flash de bouche du kit pour 60/61/62 au tir réel par
  `WeaponSystem` avec repli 87, explosion du kit sur les impacts réels Railgun,
  Scatter et Tesla), 
  `--verify-modules` (59 contrôles, 1 298 couches),
  `--verify-hangar-ui` (456) et les géométries du manifeste reprises de
  `HangarAssets._hd_turret_metrics` (largeur 60 px, bouche 46 px, hauteurs
  23,55 à 31,07 px) ; aucun PNG source modifié. Captures en jeu des effets
  relues (anneaux de chargement aux trois bouches, flashs et projectiles du
  Railgun, des 4 plombs Scatter et de l'orbe Tesla le long de l'éclair,
  explosions communes aux impacts dans les 60 frames suivant le tir) ;
  `--render-game` reste sous le seuil de référence.
- **Rendus bruts des effets** : les dix rendus Gemini (`fx_*.png`, 7,9 Mio)
  sont archivés dans `docs/art-sources/turrets-fx/` (dossier ignoré par Godot,
  hors `assets/`), avec les prompts et la chaîne de détourage dans
  `tools/build_turret_kit.py` ; les 10 PNG détourés sont versionnés et le kit
  se reconstruit entièrement depuis un dépôt propre.
- **Résidus de masque** : 6 pixels violets anti-aliasés restent dans
  `tesla/tier3/turret_cannon.png` (zone de l'orbe) et de fins liserés cyan
  sombres subsistent autour des logements de lentille dans
  `railgun/tier2/turret_base.png` et `railgun/tier3/turret_base.png` ; ils
  restent couverts en jeu par les calques supérieurs (voir §7).
- **Limites** : les zones cachées sous un calque supérieur sont reconstruites
  par la coque sombre ou le matériau voisin (ex. foyer Scatter éteint sous le
  feu, logements de lentilles des socles, fourche Tesla creuse). Le dos du
  canon (côté socle) est coupé net : il reste sous le socle tant que le recul
  ne découvre pas la culasse. Le kit est branché dans le hangar, l'atelier et
  le jeu, effets partagés compris (flash de bouche, projectile, chargement,
  explosion) avec repli sur les effets existants. La progression est contrôlée
  par le manifeste : ajouter un
  calque déblocable ou une croissance ne demande aucune modification de code.
