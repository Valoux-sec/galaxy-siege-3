# Sources d'art régénérées par IA (19 et 20 décembre 2026)

Dossier ignoré par Godot (`.gdignore`) et hors de `assets/` : ces fichiers ne
sont ni embarqués dans les builds ni comptés dans le rapport de poids. Ils
servent de sources reproductibles aux générateurs.

| Fichier | Rôle | Sortie |
| --- | --- | --- |
| `p1.jpg` … `p7.jpg` | 7 planètes originales de carte (1024 × 1024, sphère sur fond noir) | `assets/sprites/hd/DefineSprite_568_Pic_mapStar/1.png` … `7.png` par `tools/build_ai_assets.py` |
| `space_p1.jpg` | Planète de fond à anneau (1248 × 832, fond noir) | `assets/sprites/hd/DefineSprite_630_Space_p1/1.png` par `tools/build_background_planets.py` |
| `space_p2.jpg` | Géante de fond ambre cuivré (1024 × 1024, fond noir) | `assets/sprites/hd/DefineSprite_632_Space_p2/1.png` par `tools/build_background_planets.py` |
| `space_p3.jpg` | Géante de fond violette et rosée (1024 × 1024, fond noir) | `assets/sprites/hd/DefineSprite_634_Space_p3/1.png` par `tools/build_background_planets.py` |
| `icon_reborn_1024.png` | Icône « Galaxy Siege Reborn » originale (1024 × 1024) | `assets/icons/icon_200.png`, `icon_192.png`, `icon.ico`, `icon_adaptive_*.png` par `tools/build_export_icons.py` |
| `turrets-fx/fx_*.png` | 10 rendus bruts des effets des tourelles 60/61/62 (flash de tir, projectile, chargement par famille, explosion ; 1024 × 1024 ou 1392 × 752, fond vert chroma) | `assets/sprites/turrets/**/effects/*.png` par `tools/build_turret_kit.py` (détourage alpha, normalisation 256 × 256 ou 320 × 160) |

## Provenance

- **Outil** : génération d'images Freebuff (Codebuff), 19 décembre 2026 pour
  `p1.jpg` à `p7.jpg` et `icon_reborn_1024.png`, 20 décembre 2026 pour
  `space_p1.jpg` à `space_p3.jpg`.
- **Prompts** : `docs/ART-INSPIRATION-APK.md` §4.2 (planètes de carte et
  icône) et §4.4 (planètes de fond).
- **Inspiration** : planètes et icône de Space Arena (`space-arena-assets/`),
  uniquement pour la lumière, la matière et la lisibilité ; l'icône reprend
  aussi la palette de `fonddujeu.png`. Aucun pixel des APK n'est repris.
- **Droits** : images originales générées pour ce projet ; aucune licence
  tierce ne s'applique dessus, contrairement aux assets extraits des APK.

## Générateur procédural (sans IA, 22 décembre 2026)

`tools/build_original_sprites.py` calcule des sprites originaux sans image
source : champs de bruit périodiques (nébuleuses sans raccord), formes
polaires (ennemis) et dessin vectoriel supersample (tourelles). Les graines
sont fixes ; le résultat est reproductible à l'identique.

| Sortie | Fichiers |
| --- | --- |
| Ennemis | `assets/sprites/enemy_s.png`, `enemy_m.png`, `enemy_b.png` |
| Nébuleuses 512 | `assets/sprites/nebula2.png`, `nebula3.png` |
| Nébuleuses 1024 | `assets/sprites/nebula5.png` à `nebula9.png` |
| Nébuleuses 4096 | `assets/sprites/Nebula Blue.png`, `Nebula Red.png`, `Nebula Aqua-Pink.png` |
| Tourelles | `riffle1..5.png`, `newmodelelaserniveau1hd.png`, `laserniveau2..5.png`, `laser6..10.png`, `aliengun1..5.png` |

Les 20 tourelles gardent le gabarit des fichiers remplacés (largeur visible
60 px, bouche ≈ 46 px, arrière ≈ -14 px, pivot centré), décrit par la table
`TURRETS` du générateur et contrôlé par `--verify-game` (1 189 contrôles,
0 échec). Les 3 sprites IA du
21 décembre 2026 (`base.png`, `backgroundhangar.png`, `fonddujeu.png`) sont
des sorties directes de l'outil de génération d'images ; leurs prompts sont
dans l'historique de la session. Les deux nébuleuses IA d'origine
(`nebula2.png`, `nebula3.png`) ont été refaites par le générateur procédural le
22 décembre 2026 : leur damier de transparence incrusté et leur motif non
sans raccord se voyaient en jeu.

## Atlas de police bitmap (Days One, 22 décembre 2026)

`tools/build_original_font_atlas.py` remplace l'ancien atlas `Font_clip_title`
extrait de Galaxy Siege 3 (texture 16) par une planche de 153 glyphes Days One
(OFL 1.1), 1025 × 456, générée avec Pillow. `Data/fonts.json` pointe désormais
vers `DaysOne-Regular.ttf` (« Days One ») et `Data/manifest.json` porte
l'empreinte du nouveau fichier. Aucun pixel de la police Walibi d'origine ne
subsiste dans `assets/`.

## Art fourni au projet (2-8 décembre 2026)

Lot réputé propriété du projet, ajouté par les commits de développement (pas
issu de l'extraction APK) ; aucune source externe ni licence tierce n'est
enregistrée à ce jour. Preuves (commande, auteur, cession) à archiver si ces
fichiers viennent d'un tiers :

- coque alien `basealien.png`, module détruit `dead.png` (6 décembre 2026) ;
- cabine `cockpit.png` (2 décembre 2026) ;
- châssis `baseniveau2.png` à `baseniveau10.png` (`tools/build_module_bases.py`,
  18 décembre 2026) ;
- boucliers `shield1..10.png` et protoboucliers `protoshield1..10.png` ;
- réservoirs `fuellevel1..10.png` et cadre `fuelreserve.png` (retiré le
  22 décembre 2026 car non référencé) ;
- pince, fil, drones et flamme `grabber*`, `filgrabber.png` ;
- aimants `magnet4.png` à `magnet10.png`.

## Reconstruire

```bash
python tools/build_original_sprites.py
python tools/build_original_font_atlas.py
python tools/build_ai_assets.py
python tools/build_background_planets.py
python tools/build_export_icons.py
python tools/build_turret_kit.py
```

Puis réimporter dans Godot (`--headless --import`) avant de régénérer les
rendus.
