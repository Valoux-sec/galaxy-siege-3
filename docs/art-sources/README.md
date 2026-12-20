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

## Reconstruire

```bash
python tools/build_ai_assets.py
python tools/build_background_planets.py
python tools/build_export_icons.py
python tools/build_turret_kit.py
```

Puis réimporter dans Godot (`--headless --import`) avant de régénérer les
rendus.
