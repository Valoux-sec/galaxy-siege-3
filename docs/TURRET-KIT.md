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

## 1. Classement des composants

| Catégorie | Définition | Calques (tourelles) | Effets partagés |
| --- | --- | ---: | ---: |
| **A. Statique** | ne bouge jamais : socle, blindage, plaques, supports, grille fixe du foyer | 9 (`turret_base.png`) | — |
| **B. Animable** | tourne, recule ou pulse : canon, noyaux énergétiques | 21 | — |
| **C. Effets visuels** | apparaît, disparaît, scintille : canal d'énergie, lueurs, orbe, éclairs | 21 | 10 |

Total : 51 calques de tourelle (9 A, 21 B, 21 C) et 10 effets partagés (C),
soit 61 PNG + `manifest.json`.

- **Railgun** : `turret_base` (A) ; `turret_cannon` (B, orientation + recul) ;
  `turret_energy_core*` (B, 1 à 3 noyaux cyan selon le palier) ;
  `turret_beam` (C, canal d'énergie entre les rails) ; `turret_muzzle_glow`
  (C, lueur des pointes et de la bouche).
- **Scatter Cannon** : `turret_base` (A, grille fixe du foyer comprise, foyer
  éteint et creux) ; `turret_energy_core` (B, feu du foyer **derrière** la
  grille, `z = 0`, il se voit à travers les barreaux) ; `turret_cannon` (B) ;
  `turret_muzzle_glow_barrelN` ou `turret_vent_glow_barrelN` (C, une lueur par
  canon : 2, 3 puis 4).
- **Tesla Coil** : `turret_base` (A, logement du noyau et support de bobine) ;
  `turret_cannon` (B, bobines de cuivre et fourche) ; `turret_energy_core`
  (B, noyau violet du socle) ; `turret_energy_orb` (C, boule d'énergie entre
  les branches) ; `turret_lightning` (C, arcs et halo cyan-blanc autour de
  l'orbe, la fourche reste creuse sans l'orbe).

Le détail par tourelle (calques, catégories, rôles, z, pivots, boîtes, nombre
de pixels opaques) est dans `assets/sprites/turrets/manifest.json`.

## 2. Calques par tourelle

Ordre d'assemblage : `z` croissant. Pivots en pixels du canevas `512 × H`.

| Tourelle | z | Cat. | Calque (`<famille>/tier<N>/`) | Pivot |
| --- | ---: | :---: | --- | --- |
| `railgun_tier1` | 5 | B | `turret_cannon.png` | (111, 102) |
| | 10 | A | `turret_base.png` | (111, 98.5) |
| | 15 | C | `turret_beam.png` | (336.5, 102) |
| | 16 | C | `turret_muzzle_glow.png` | (487.5, 106.5) |
| | 20 | B | `turret_energy_core.png` | (111, 98.5) |
| `railgun_tier2` | 5 | B | `turret_cannon.png` | (147.5, 100) |
| | 10 | A | `turret_base.png` | (147.5, 96.5) |
| | 15 | C | `turret_beam.png` | (339.5, 100) |
| | 16 | C | `turret_muzzle_glow.png` | (498, 101) |
| | 20 | B | `turret_energy_core.png` | (147.5, 96.5) |
| | 20 | B | `turret_energy_core_rear.png` | (147.5, 196.5) |
| `railgun_tier3` | 5 | B | `turret_cannon.png` | (135, 120) |
| | 10 | A | `turret_base.png` | (135, 120) |
| | 15 | C | `turret_beam.png` | (347.5, 120) |
| | 16 | C | `turret_muzzle_glow.png` | (489.5, 120) |
| | 20 | B | `turret_energy_core.png` | (135, 120) |
| | 20 | B | `turret_energy_core_front.png` | (218, 120) |
| | 20 | B | `turret_energy_core_left.png` | (48, 120.5) |
| `scatter_tier1` | 0 | B | `turret_energy_core.png` | (150, 96.5) |
| | 5 | B | `turret_cannon.png` | (150, 95.75) |
| | 10 | A | `turret_base.png` | (150, 96.5) |
| | 15 | C | `turret_muzzle_glow_barrel1.png` | (493, 63.5) |
| | 15 | C | `turret_muzzle_glow_barrel2.png` | (493.5, 128) |
| `scatter_tier2` | 0 | B | `turret_energy_core.png` | (157, 92.5) |
| | 5 | B | `turret_cannon.png` | (157, 93.67) |
| | 10 | A | `turret_base.png` | (157, 92.5) |
| | 15 | C | `turret_vent_glow_barrel1.png` | (292.5, 63.5) |
| | 15 | C | `turret_vent_glow_barrel2.png` | (290.5, 93.5) |
| | 15 | C | `turret_vent_glow_barrel3.png` | (293, 124) |
| `scatter_tier3` | 0 | B | `turret_energy_core.png` | (162, 119.5) |
| | 5 | B | `turret_cannon.png` | (162, 132.62) |
| | 10 | A | `turret_base.png` | (162, 119.5) |
| | 15 | C | `turret_muzzle_glow_barrel1.png` | (456.5, 82.5) |
| | 15 | C | `turret_muzzle_glow_barrel2.png` | (457.5, 116.5) |
| | 15 | C | `turret_muzzle_glow_barrel3.png` | (457.5, 151) |
| | 15 | C | `turret_muzzle_glow_barrel4.png` | (457, 180.5) |
| `tesla_tier1` | 5 | B | `turret_cannon.png` | (127.5, 104.5) |
| | 10 | A | `turret_base.png` | (127.5, 105.5) |
| | 20 | B | `turret_energy_core.png` | (127.5, 105.5) |
| | 30 | C | `turret_energy_orb.png` | (457.5, 104.5) |
| | 40 | C | `turret_lightning.png` | (457.5, 104.5) |
| `tesla_tier2` | 5 | B | `turret_cannon.png` | (103, 117) |
| | 10 | A | `turret_base.png` | (103, 108.5) |
| | 20 | B | `turret_energy_core.png` | (103, 108.5) |
| | 30 | C | `turret_energy_orb.png` | (426, 117) |
| | 40 | C | `turret_lightning.png` | (426, 117) |
| `tesla_tier3` | 5 | B | `turret_cannon.png` | (114, 127.5) |
| | 10 | A | `turret_base.png` | (114, 129.5) |
| | 20 | B | `turret_energy_core.png` | (114, 129.5) |
| | 30 | C | `turret_energy_orb.png` | (410.5, 127.5) |
| | 40 | C | `turret_lightning.png` | (410.5, 127.5) |

Conventions de pivot : pivot du socle = centre du noyau principal (ou du foyer
pour Scatter, du noyau pour Tesla) ; pivot du canon = `(x du noyau, y de l'axe
du canon)` ; recul sur `-X` (le canon coulisse sous le socle, `z` base 10 >
`z` canon 5) ; pivot des noyaux = leur centre ; pivot de la bouche ou des
lueurs = centre de la zone ; pivot de l'orbe et des éclairs = centre de l'orbe.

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

## 3. Effets visuels partagés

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

## 4. Assemblage dans le moteur

Chaque calque garde le canevas 512 × H de sa tourelle. Pour dessiner une
tourelle à l'écran (référence Godot 4, `Node2D`) :

```gdscript
# manifest = JSON parsé de assets/sprites/turrets/manifest.json
# pos = position du module ; angle = rotation du module (radians) ;
# recoil = recul en pixels de jeu (>= 0), appliqué au canon seul.
func draw_turret(manifest: Dictionary, name: String, pos: Vector2, angle: float,
		recoil: float = 0.0) -> void:
	var t: Dictionary = manifest["turrets"][name]
	var g: Dictionary = t["geometry"]
	var s: float = g["scale"]
	var origin := Vector2(g["game_pivot_x"], g["game_center_y"])   # pivot module dans le canevas
	draw_set_transform(pos, angle, Vector2(s, s))                   # origine locale = pivot module
	for layer in t["layers"]:                                       # déjà trié par z
		# Mettre les textures en cache (load() est rappelé ici pour rester court).
		var tex: Texture2D = load("res://assets/sprites/turrets/" + layer["file"])
		var offset := Vector2.ZERO
		if layer["role"] == "cannon":
			offset.x = -recoil / s                                  # pixels de jeu -> unités canevas
		draw_texture(tex, -origin + offset)                         # coin haut-gauche du calque
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Effet ancré sur la bouche (muzzle_flash, charge) : amener son pivot (effet.pivot)
	# sur pos + Vector2.from_angle(angle) * 46 ; projectile/explosion : sur le centre.
```
- **Pivot** : `layer.pivot` est exprimé dans le canevas du calque (origine en
  haut à gauche, pivot module `origin = (game_pivot_x, game_center_y)`). Un
  point `P` du canevas se dessine à `pos + (P − origin).rotated(angle) * scale`.
  Pour faire tourner un calque autour de son propre pivot `Q = layer.pivot`
  (noyau, orbe, lueur), placer le nœud à `pos + (Q − origin).rotated(angle) * scale`,
  l'orienter de `angle + rotation_locale` et dessiner la texture à `−Q` (le
  calque tourne sur place sans déplacer les autres).
- **Recul** : déplacer uniquement `turret_cannon.png` sur `-X` (le socle reste
  fixe, `z` base > `z` canon masque la culasse).
- **Noyaux** : pulsation par échelle/intensité autour de leur `pivot` ; le feu
  du foyer Scatter (`z = 0`) se dessine **avant** le socle pour apparaître
  derrière la grille.
- **Orbe et éclairs Tesla** : `turret_energy_orb.png` (z 30) puis
  `turret_lightning.png` (z 40) se superposent au-dessus de la fourche ; sans
  eux la fourche reste creuse. Résidus de masque bornés (voir §6) : 6 pixels
  violets dans le canon Tesla tier 3, liserés cyan sombres dans les logements
  de lentille des socles Railgun tiers 2 et 3.
- **Couleur** : alpha droit, aucun fond, aucune ombre au sol, aucun vert chroma.

## 5. Reconstruire le kit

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
`manifest.json` (catégories A/B/C, rôles, z, pivots, boîtes, géométrie de jeu,
prompts des effets) et, avec `--sheet`, la planche contact
`docs/renders/turrets/parts-sheet.png` (tourelle assemblée puis calques séparés
par z croissant, pour les 9 tourelles).

## 6. Contrôles et limites

- **Assemblage exact** : les 9 tourelles passent l'assertion du script
  (différence 0 pixel avec `assets/sprites/<nom>.png`), sources inchangées.
- **Contrôles de jeu** : aucune modification de `scripts/`, `Data/` ni des
  PNG sources ; les géométries du manifeste reprennent celles de
  `HangarAssets._hd_turret_metrics` (largeur 60 px, bouche 46 px, hauteurs
  23,55 à 31,07 px).
- **Rendus bruts des effets** : les dix rendus Gemini (`fx_*.png`, 7,9 Mio)
  sont archivés dans `docs/art-sources/turrets-fx/` (dossier ignoré par Godot,
  hors `assets/`), avec les prompts et la chaîne de détourage dans
  `tools/build_turret_kit.py` ; les 10 PNG détourés sont versionnés et le kit
  se reconstruit entièrement depuis un dépôt propre.
- **Résidus de masque** : 6 pixels violets anti-aliasés restent dans
  `tesla/tier3/turret_cannon.png` (zone de l'orbe) et de fins liserés cyan
  sombres subsistent autour des logements de lentille dans
  `railgun/tier2/turret_base.png` et `railgun/tier3/turret_base.png` ; ils
  restent couverts en jeu par les calques supérieurs.
- **Limites** : les zones cachées sous un calque supérieur sont reconstruites
  par la coque sombre ou le matériau voisin (ex. foyer Scatter éteint sous le
  feu, logements de lentilles des socles, fourche Tesla creuse). Le dos du
  canon (côté socle) est coupé net : il reste sous le socle tant que le recul
  ne découvre pas la culasse. Kit non encore branché dans le jeu (aucun écran
  ne charge `assets/sprites/turrets/`).
