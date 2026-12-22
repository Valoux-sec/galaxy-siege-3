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
| Tuiles de terrain | `assets/sprites/hd/DefineSprite_655_Tiles_s1/1.png`, `_684_Tiles_s2`, `_706_Tiles_s3`, `_724_Tiles_s4` et leurs replis `decompiled/` |
| Décors d'étoiles | `assets/sprites/hd/DefineSprite_626_Space_StarB_pic/1.png`, `DefineSprite_628_Space_StarF_pic/1.png` et leurs replis `decompiled/` |

Le générateur `tools/build_original_world_art.py` remplace ensuite les quatre
atlas de terrain (masques d'autotile analytiques, motifs périodiques circuit,
plaques, nervures et alvéoles) et les deux décors d'étoiles (champ blanc sur
fond bleu pur (0, 0, 255) sans couture, frondaisons bleues périodiques avec
bordure exacte). Graines fixes, aucune image source, dimensions et rognages
d'origine conservés ; `--verify-game` et `--verify-screens` contrôlent les
masques, les lobes, l'alignement et les raccords. Les replis 1x des planètes
`Space_p1..p3` dans `decompiled/` sont des réductions Lanczos de leurs images
HD IA, écrites par `tools/build_background_planets.py`. Captures avant/après :
`docs/renders/replacement/`.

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

## Audio CC0 — mapping des 65 MP3 (22 décembre 2026)

Vérification du 22 décembre 2026 : les 65 fichiers de `assets/audio/` sont des
transcodages MP3 (ffmpeg/LAME, `Lavf61.7.100`/`LAME3.100`) de sources **CC0
1.0**. Chaque fichier a été comparé à la source téléchargée (décodage ffmpeg
mono, corrélation croisée normalisée) ; toutes les correspondances retenues
sont à corrélation ≥ 0,9965. Seuls 7 fichiers musique portent des tags ID3
(titre, artiste, date, BPM : MintoDog) ; les autres sources sont identifiées
par le signal audio. Les paquets sources ne sont pas versionnés dans le
dépôt ; les URL, fichiers et empreintes SHA-256 ci-dessous permettent de les
retrouver. Toutes les sources sont sous **CC0 1.0** (aucune attribution
obligatoire).

### Musiques (18 fichiers)

| Fichiers dans `assets/audio/` | Source (`fichier` dans le pack) | Page source (auteur, date, licence) | Découpe | Corrélation |
| --- | --- | --- | --- | --- |
| `1135_Mus_title.mp3` (complet, 130,29 s), `1136_Mus_title_i.mp3` (0–15 s), `1129_Mus_fn3_i2.mp3` (30–60 s) | `space_adventure_bpm140.mp3` | MintoDog, *Space Adventure*, 8 janvier 2025, CC0 — <https://opengameart.org/content/space-adventure> ; fichier <https://opengameart.org/sites/default/files/space_adventure_bpm140.mp3> | complet / 0–15 s / 30–60 s | 0,9996–0,9997 |
| `1120_Mus_boss.mp3` (complet, 104,23 s), `1121_Mus_boss1_i.mp3` (0–15 s), `1122_Mus_boss2_i.mp3` (15–30 s), `1123_Mus_boss3_i.mp3` (30–45 s) | `space_boss_battle_bpm175.mp3` | MintoDog, *Space Boss Battle*, 27 février 2025, CC0 — <https://opengameart.org/content/space-boss-battle> ; fichier <https://opengameart.org/sites/default/files/space_boss_battle_bpm175.mp3> | complet / 0–15 s / 15–30 s / 30–45 s | 0,9993–0,9995 |
| `1124_Mus_f3.mp3` (complet, 37,54 s), `1126_Mus_f3_i.mp3` (0–10 s), `1125_Mus_f3_2_i.mp3` (5–15 s) | `spaceship.wav` | mrpoly, *Space Music*, 13 décembre 2010, CC0 — <https://opengameart.org/content/space-music> ; fichier <https://opengameart.org/sites/default/files/spaceship.wav> | complet / 0–10 s / 5–15 s | 0,9999 |
| `1127_Mus_fn3.mp3` (complet, 61,71 s), `1128_Mus_fn3_i.mp3` (0–15 s), `1137_Mus_win.mp3` (0–10 s) | `main.ogg` (dans `space_ships_2.zip`) | setaiso, *Space ships - sounds and background music*, 10 juin 2024, CC0 — <https://opengameart.org/content/space-ships-sounds-and-background-music> ; fichier <https://opengameart.org/sites/default/files/space_ships_2.zip> | complet / 0–15 s / 0–10 s | 0,9994 |
| `1130_Mus_hangar.mp3` (0–30 s sur 173,14 s) | `GalacticTemple.ogg` (dans `GalacticTemple.zip`) | yd, *Galactic Temple*, 8 août 2013, CC0 — <https://opengameart.org/content/galactic-temple> ; fichier <https://opengameart.org/sites/default/files/GalacticTemple.zip> | 0–30 s | 0,9999 |
| `1131_Mus_map.mp3` (complet, 38,48 s) | `space_echo.ogg` | Centurion_of_war, *Space Echo*, 11 novembre 2023, CC0 — <https://opengameart.org/content/space-echo> ; fichier <https://opengameart.org/sites/default/files/space_echo.ogg> | complet | 0,9998 |
| `1134_Mus_shop.mp3` (42,74 s) ← `sfx_19a.ogg` ; `1133_Mus_settings.mp3` (42,80 s) ← `sfx_19b.ogg` ; `1132_Mus_preview.mp3` (41,87 s) ← `sfx_19c.ogg` | `sfx_19a.ogg`, `sfx_19b.ogg`, `sfx_19c.ogg` (dans `60-sci-fi-sfx_0.zip`) | rubberduck, *60 CC0 Sci-Fi SFX*, 11 juin 2019, CC0 — <https://opengameart.org/content/60-cc0-sci-fi-sfx> ; fichier <https://opengameart.org/sites/default/files/60-sci-fi-sfx_0.zip> | chacun entier | 0,9993–0,9996 |

### Effets sonores (47 fichiers)

Les 47 effets sont des transcodages entiers (offset 0) de 25 fichiers OGG du
pack **Kenney *Sci-Fi Sounds*** (CC0 1.0, 70 OGG dans le pack) :
<https://kenney.nl/assets/sci-fi-sounds>. Fichiers sources dans `Audio/` du
pack ci-dessous ; corrélation minimale mesurée : 0,9965.

| Fichier source Kenney | Fichiers dans `assets/audio/` | Corrélation |
| --- | --- | --- |
| `computerNoise_000.ogg` | `1119_And_alert.mp3`, `1138_Snd_achive.mp3`, `1180_Snd_teleport.mp3` | 0,99995 |
| `computerNoise_001.ogg` | `1145_Snd_click.mp3` | 0,99994 |
| `computerNoise_002.ogg` | `1166_Snd_over.mp3` | 0,99984 |
| `computerNoise_003.ogg` | `1146_Snd_clickNO.mp3` | 0,99984 |
| `explosionCrunch_000.ogg` | `1139_Snd_bosDie.mp3`, `1161_Snd_modExp.mp3` | ≥ 0,9990 |
| `explosionCrunch_001.ogg` | `1143_Snd_bosskill.mp3`, `1170_Snd_rock_exp1.mp3` | ≥ 0,9990 |
| `explosionCrunch_002.ogg` | `1140_Snd_boss1.mp3`, `1177_Snd_slugExp_1.mp3` | 0,9983 |
| `explosionCrunch_003.ogg` | `1141_Snd_boss2.mp3`, `1178_Snd_slugExp_2.mp3` | 0,9992 |
| `explosionCrunch_004.ogg` | `1142_Snd_boss3.mp3`, `1179_Snd_slugExp_3.mp3` | 0,9999 |
| `forceField_000.ogg` | `1148_Snd_crystal.mp3`, `1153_Snd_heal.mp3`, `1173_Snd_shield1.mp3` | 0,9999 |
| `forceField_001.ogg` | `1167_Snd_pickup.mp3`, `1174_Snd_shield2.mp3` | 0,9999 |
| `impactMetal_000.ogg` | `1158_Snd_mele1.mp3`, `1162_Snd_modPlace.mp3`, `1169_Snd_rock_2.mp3` | 1,0000 |
| `impactMetal_001.ogg` | `1159_Snd_mele2.mp3`, `1163_Snd_modUp.mp3`, `1171_Snd_rock_l1.mp3` | 1,0000 |
| `impactMetal_002.ogg` | `1160_Snd_mele3.mp3`, `1172_Snd_rock_l2.mp3` | 1,0000 |
| `laserLarge_000.ogg` | `1168_Snd_ray.mp3` | 0,9987 |
| `laserRetro_000.ogg` | `1183_Snd_tesla.mp3` | 0,9989 |
| `laserSmall_000.ogg` | `1147_Snd_coins.mp3`, `1150_Snd_gun1.mp3`, `1155_Snd_laser.mp3`, `1164_Snd_modWrong.mp3`, `1175_Snd_slug1.mp3` | 0,9998 |
| `laserSmall_001.ogg` | `1151_Snd_gun2.mp3`, `1156_Snd_laser1.mp3`, `1176_Snd_slug2.mp3` | 0,9965 |
| `laserSmall_002.ogg` | `1152_Snd_gun3.mp3` | 0,9987 |
| `laserSmall_003.ogg` | `1181_Snd_railgun.mp3` | 0,9996 |
| `laserSmall_004.ogg` | `1182_Snd_scatter.mp3` | 1,0000 |
| `lowFrequency_explosion_000.ogg` | `1165_Snd_nuke.mp3` | 1,0000 |
| `spaceEngineLarge_000.ogg` | `1149_Snd_flyto.mp3` | 0,9994 |
| `thrusterFire_000.ogg` | `1154_Snd_jumpFly.mp3`, `1157_Snd_launch.mp3` | 0,9997 |
| `thrusterFire_001.ogg` | `1144_Snd_call.mp3` | 0,9997 |

### Empreintes SHA-256 des sources

Les fichiers officiels téléchargés le 22 décembre 2026 ont les empreintes
suivantes (octets identiques aux URL ci-dessus ; archives OGA vérifiées) :

- Kenney *Sci-Fi Sounds* (archive `kenney_sci-fi-sounds.zip`, `License.txt`
  « Sci-Fi Sounds (1.0) », 11-10-2020, CC0) :
  `119340f351a5098ad814f78719438c0da355a9ce8a4c8a3af6a8d48aa3d49e04` ;
- MintoDog *Space Boss Battle* `space_boss_battle_bpm175.mp3` :
  `7e9e1a819fe1b4d640a8168bd4b8d5d9ebdc968965a1469c9676276e2742e903` ;
- MintoDog *Space Adventure* `space_adventure_bpm140.mp3` :
  `d778093ed7e826b8ad604f489cda3675b2d8203576d906a0d2553cfe20f0a93f` ;
- mrpoly `spaceship.wav` :
  `dd0cf3d6510177cb30acb86f50719b26a2ebcec0b63d8b2c1bba298e3e287545` ;
- setaiso `space_ships_2.zip` :
  `5bba8abb46dbfeea92d1809eb4a9f5c0b4566eecd804e5dfe164b2d828633db6`
  (`main.ogg` : `944803712f880df3d9bd7a51061913ddd1fbc6de2c28f83fe8f3aa2bb3fca698`) ;
- yd `GalacticTemple.zip` :
  `4713ef3fb215e51fb2bdc2a6ca8e1f399461108fc2efad63874c4df4dba91c8d`
  (`GalacticTemple.ogg` : `0bc6439621a1ff871f39cb3a670df4f483e4d23427b09bd024571f53ff1c38cb`) ;
- Centurion_of_war `space_echo.ogg` :
  `331fa9ceb811a33a31819652c9c22296879c199e1ebe407822ee7b1399b959be` ;
- rubberduck `60-sci-fi-sfx_0.zip` :
  `11ebf7d8c4ece445128eeb95c969e0ed36ff34fc2c8ef0e04a154d62e2f938f8`
  (`sfx_19a.ogg` : `0818bcb625b6a261a43181454cbd992c5a2889b69a92aaf061ec5582e2edb914` ;
  `sfx_19b.ogg` : `db32ab2a1f7f4c1c1986c394a776eebdef1aa1698a2fa3e2728bae977f56ab9c` ;
  `sfx_19c.ogg` : `815a3bff06ec50f9bb4be6d42a8919b95dc26618fd9edf4ec576c83bb639d55f`).

Limites audio : ces preuves reposent sur les URL, empreintes et corrélations
reproductibles ; les packs sources ne sont pas archivés dans le dépôt. Les
tags ID3 des MP3 produits ne mentionnent la source que pour les 7 fichiers
MintoDog ; les découpes (offsets et durées ci-dessus) viennent de la
comparaison avec les sources et du script de remplacement de la session
précédente.

## Art fourni au projet (2-9 décembre 2026)

Lot réputé propriété du projet. Les preuves disponibles dans le dépôt sont
l'historique Git (tous les commits ci-dessous sont de `Valoux
<valoux.sec@gmail.com>`), les messages de commit, les commentaires du code et
les documents du projet. Le dépôt ne contient ni bon de commande, ni contrat
de cession, ni fichier source antérieur distinct, ni licence tierce pour ce
lot : si ces fichiers viennent d'un tiers, ces pièces restent à obtenir. Les
versions actuelles sont celles ajoutées ou modifiées par les commits
ci-dessous ; les versions antérieures de `dead.png` et `shield2.png` (import
initial `dcc20cef`) ont été remplacées.

| Fichiers actuels | Ajout / version actuelle | Preuves textuelles | État actuel |
| --- | --- | --- | --- |
| `basealien.png` | Ajouté `9725c073` (6 déc. 21:19) ; version actuelle redessinée par `f171b522` (18 déc. 21:17, `tools/build_module_bases.py`) | `067ea2b8` « Integrate HD alien chassis » (6 déc.) ; `docs/ASSET-INVENTORY.md` dans `067ea2b8` « coque alien fournie » ; `scripts/hangar/hangar_assets.gd` « Coque alien fournie » ; `scripts/game/game_tests.gd` « coque ALIENGUN 55 fournie par basealien.png » | 1024×1024 ; sortie du générateur, pas le PNG fourni d'origine. |
| `dead.png` | Version actuelle `5d535ed3` (3 déc. 09:16) ; remplace `c76c07b0` (2 déc. 23:31), lui-même après la version APK `dcc20cef` (1er déc.) | `scripts/hangar/hangar_assets.gd` « L'art fourni est la première image de la séquence » ; `docs/ASSET_REPLACEMENT_PLAN.md` §1 | 1164×1130 ; le message de `5d535ed3` dit seulement « Update the dead sprite ». |
| `cockpit.png` | Ajouté `c76c07b0` (2 déc. 23:31) | `docs/ASSET_REPLACEMENT_PLAN.md` §1 et `docs/COMMERCIAL_READINESS.md` §3.5 le classent art fourni ; `scripts/hangar/hangar_assets.gd` « Cabine personnalisée » ; aucun message de commit ne dit « fourni/supplied » | 1243×1265 ; inchangé. |
| `baseniveau2.png` à `baseniveau9.png` ; `baseniveau10.png` | Ajoutés `5dbd4e8b` (6 déc. 09:09) pour 2–9 et `77ffe19c` (6 déc. 20:27) pour 10 ; tous remplacés par `f171b522` (18 déc. 21:17, `tools/build_module_bases.py`) | `docs/STEP10.md` §2.16 : générateur reproductible ; aucun message d'ajout ne dit « fourni/supplied » ; classés art fourni par `docs/ASSET_REPLACEMENT_PLAN.md` §1 | 1040×1000 ; sortie du générateur. |
| `shield1.png` à `shield10.png` | Ajoutés/remplacés par `567c1ed4` (8 déc. 17:40) ; `shield2.png` remplace la version `dcc20cef` | `50d73238` « Add supplied shield art... » (8 déc. 21:51) ; `docs/MODULE-TABLE.md` « art fourni » ; `scripts/game/game_renderer.gd` « SHIELD ... art fourni » | 1024×1024 ; inchangés. |
| `protoshield1.png` à `protoshield5.png` ; `protoshield6.png` à `protoshield10.png` | 1–5 ajoutés `567c1ed4` (8 déc.) ; 6–10 ajoutés `d4c8fde2` (9 déc. 15:51) | `26a79dcc` « extend the supplied art to levels 6 to 10 » ; `d4c8fde2` « protoshields 6 à 10 fournis » ; `docs/MODULE-TABLE.md` « propre art fourni aux niveaux 1 à 10 » ; `scripts/game/game_tests.gd` « protoshields HD fournis » | 1024×1024 ; inchangés. |
| `fuellevel1.png` à `fuellevel10.png` ; `fuelreserve.png` (retiré) | 1–10 ajoutés `00f26df9` (8 déc. 12:45) ; `fuelreserve.png` ajouté `567c1ed4` (8 déc.) puis retiré `e466b6f0` (22 déc., non référencé) | `00f26df9` « Integrate the supplied hangar, fuel-tank, and rocket sprites » ; `42c58d19` (10 déc.) « The supplied fuel tanks (fuellevel1..10.png) » ; `scripts/hangar/hangar_assets.gd` « Le réservoir fourni... » | fuellevel 1024×1024 inchangés ; `fuelreserve.png` absent. |
| `grabberferme.png`, `grabberouvert.png`, `filgrabber.png` | Ajoutés `567c1ed4` (8 déc. 17:40) | `1ee8e18f` « pince HD fournie » (9 déc.) ; `12b5d7a7` « only level 1 is the supplied claw » ; `5f687983` « The claw art supplied ... (grabberferme/grabberouvert) » (10 déc.) ; `scripts/hangar/hangar_assets.gd` « Le joueur n'a fourni que la pince DU NIVEAU 1 ... » ; `scripts/game/game_tests.gd` « grappins fournis : pince HD, fil et rotation » | 886×1152 (pince), 1152×864 (fil) ; inchangés. |
| `magnet4.png` à `magnet10.png` | `magnet1.png` ajouté `567c1ed4` (8 déc.) ; renommé `magnet4.png` et `magnet5..10.png` ajoutés `f3ee248f` (9 déc. 13:20) | `scripts/hangar/hangar_assets.gd` « aimant fourni (magnet4.png à magnet10.png...) » ; `docs/MODULE-TABLE.md` « aimant fourni » | 1024×1024 ; inchangés. |

Hors de ce lot fourni : `grabber2.png`, `grabber3.png` et `grabber_flamme.png`
ont été ajoutés par `7a4be3af` (20 décembre 2026, 17:07). Le commentaire de
`scripts/hangar/hangar_assets.gd` (dans `_add_grabber`) précise que « le joueur
n'a fourni que la pince DU NIVEAU 1 » ; les documents les appellent « drones
HD » sans preuve de fourniture. Leur origine n'est pas établie par le dépôt et
ils ne sont pas comptés dans le lot « art fourni ».

Limites : ces preuves établissent l'ajout et la qualification « art fourni »
dans le projet, pas l'auteur matériel ni une cession de droits. Aucun auteur
tiers, fichier source séparé, bon de commande ou licence n'est présent dans le
dépôt pour ce lot ; aucune licence tierce n'est déclarée.

## Reconstruire

```bash
python tools/build_original_sprites.py
python tools/build_original_world_art.py
python tools/build_original_font_atlas.py
python tools/build_ai_assets.py
python tools/build_background_planets.py
python tools/build_export_icons.py
python tools/build_turret_kit.py
```

Puis réimporter dans Godot (`--headless --import`) avant de régénérer les
rendus.
