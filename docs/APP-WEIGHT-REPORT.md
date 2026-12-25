# Rapport de poids des ressources — Galaxy Siege: Reborn

Généré le 2026-12-25 par `python tools/asset_weight_report.py`. Empreinte des sources : `95b1111a3cd39e83`.
Mesures sur les fichiers du dépôt après optimisation PNG sans perte des assets (pixels identiques).

## 1. Synthèse des ressources intégrées (`assets/`)

- **1071 fichiers** pour **163.4 Mio** (171328595 octets), hors fichiers `.import`.
- Images PNG : **995** fichiers ; pixels totaux **402,549,921** ; décodage RGBA 32 bits indicatif **1.5 Gio** en mémoire si toutes les images étaient décodées simultanément (les textures sont chargées à la demande).

| Extension | Fichiers | Taille |
| --- | ---: | ---: |
| `.png` | 995 | 146.7 Mio |
| `.mp3` | 65 | 12.8 Mio |
| `.webp` | 2 | 3.5 Mio |
| `.json` | 5 | 181.3 Kio |
| `.ico` | 1 | 113.5 Kio |
| `.ttf` | 1 | 64.0 Kio |
| `.txt` | 1 | 4.4 Kio |
| `.md` | 1 | 1.3 Kio |

### 15 plus gros fichiers

| Taille | Fichier |
| ---: | --- |
| 6.4 Mio | `assets/sprites/Nebula Aqua-Pink.png` |
| 5.7 Mio | `assets/sprites/Nebula Blue.png` |
| 5.6 Mio | `assets/sprites/Nebula Red.png` |
| 2.5 Mio | `assets/audio/1135_Mus_title.mp3` |
| 2.0 Mio | `assets/audio/1120_Mus_boss.mp3` |
| 1.9 Mio | `assets/sprites/reborn_dock.png` |
| 1.9 Mio | `assets/sprites/reborn_orbit.png` |
| 1.8 Mio | `assets/sprites/fonddujeu.png` |
| 1.8 Mio | `assets/sprites/hd/fonddujeu_hd.webp` |
| 1.8 Mio | `assets/sprites/backgroundhangar.png` |
| 1.6 Mio | `assets/sprites/hd/backgroundhangar_hd.webp` |
| 1.5 Mio | `assets/sprites/protoshield10.png` |
| 1.5 Mio | `assets/sprites/protoshield6.png` |
| 1.5 Mio | `assets/sprites/protoshield9.png` |
| 1.5 Mio | `assets/sprites/protoshield7.png` |

## 2. Doublons exacts (SHA-256)

- **17 groupes** de fichiers identiques, **472.5 Kio** dupliqués au total.

| Taille unitaire | Copies | Gaspillage | Fichiers |
| ---: | ---: | ---: | --- |
| 59.2 Kio | 3 | 118.4 Kio | `assets/audio/1119_And_alert.mp3`<br>`assets/audio/1138_Snd_achive.mp3`<br>`assets/audio/1180_Snd_teleport.mp3` |
| 88.5 Kio | 2 | 88.5 Kio | `assets/audio/1154_Snd_jumpFly.mp3`<br>`assets/audio/1157_Snd_launch.mp3` |
| 8.0 Kio | 11 | 80.3 Kio | `assets/sprites/hd/DefineSprite_404_ModuleT_aliengun/1.png`<br>`assets/sprites/hd/DefineSprite_404_ModuleT_aliengun/10.png`<br>`assets/sprites/hd/DefineSprite_404_ModuleT_aliengun/11.png`<br>`assets/sprites/hd/DefineSprite_404_ModuleT_aliengun/2.png` |
| 39.4 Kio | 2 | 39.4 Kio | `assets/audio/1142_Snd_boss3.mp3`<br>`assets/audio/1179_Snd_slugExp_3.mp3` |
| 23.2 Kio | 2 | 23.2 Kio | `assets/sprites/hd/DefineSprite_985_Letter_A/1.png`<br>`assets/sprites/hd/DefineSprite_987_Letter_A2/1.png` |
| 19.8 Kio | 2 | 19.8 Kio | `assets/audio/1140_Snd_boss1.mp3`<br>`assets/audio/1177_Snd_slugExp_1.mp3` |
| 18.2 Kio | 2 | 18.2 Kio | `assets/audio/1143_Snd_bosskill.mp3`<br>`assets/audio/1170_Snd_rock_exp1.mp3` |
| 16.7 Kio | 2 | 16.7 Kio | `assets/audio/1141_Snd_boss2.mp3`<br>`assets/audio/1178_Snd_slugExp_2.mp3` |
| 7.4 Kio | 3 | 14.7 Kio | `assets/audio/1148_Snd_crystal.mp3`<br>`assets/audio/1153_Snd_heal.mp3`<br>`assets/audio/1173_Snd_shield1.mp3` |
| 2.9 Kio | 5 | 11.8 Kio | `assets/audio/1147_Snd_coins.mp3`<br>`assets/audio/1150_Snd_gun1.mp3`<br>`assets/audio/1155_Snd_laser.mp3`<br>`assets/audio/1164_Snd_modWrong.mp3` |
| 8.7 Kio | 2 | 8.7 Kio | `assets/audio/1139_Snd_bosDie.mp3`<br>`assets/audio/1161_Snd_modExp.mp3` |
| 3.8 Kio | 3 | 7.6 Kio | `assets/audio/1159_Snd_mele2.mp3`<br>`assets/audio/1163_Snd_modUp.mp3`<br>`assets/audio/1171_Snd_rock_l1.mp3` |
| 3.5 Kio | 3 | 6.9 Kio | `assets/audio/1158_Snd_mele1.mp3`<br>`assets/audio/1162_Snd_modPlace.mp3`<br>`assets/audio/1169_Snd_rock_2.mp3` |
| 3.4 Kio | 3 | 6.9 Kio | `assets/audio/1151_Snd_gun2.mp3`<br>`assets/audio/1156_Snd_laser1.mp3`<br>`assets/audio/1176_Snd_slug2.mp3` |
| 6.8 Kio | 2 | 6.8 Kio | `assets/audio/1167_Snd_pickup.mp3`<br>`assets/audio/1174_Snd_shield2.mp3` |

## 3. Références dynamiques et ressources candidates non référencées

- **161 fichiers** (72.9 Mio) sont référencés par un format dynamique (`fuellevel%d.png`, `shield%d.png`, `protoshield%d.png`, `roquette_niveau%d.png`, etc.) : ils sont comptés comme utilisés et exclus des candidats.
- **80 candidats** pour **8.3 Mio** : aucune occurrence directe ni aucun format dynamique connu n'a été trouvé dans `scripts/`, `scenes/`, `Data/`, `project.godot` et `export_presets.cfg`.
- Cette détection reste indicative : un chemin assemblé par concaténation ou passé par une table de données non lue par l'outil peut échapper à la recherche. Aucun fichier n'est supprimé sans vérification manuelle et test de rendu.

| Taille | Candidat |
| ---: | --- |
| 672.1 Kio | `assets/sprites/equipment/unit_50.png` |
| 525.5 Kio | `assets/sprites/equipment/unit_62.png` |
| 448.4 Kio | `assets/sprites/equipment/unit_36.png` |
| 440.4 Kio | `assets/sprites/equipment/unit_40.png` |
| 437.2 Kio | `assets/sprites/equipment/unit_35.png` |
| 414.2 Kio | `assets/sprites/equipment/unit_61.png` |
| 411.2 Kio | `assets/sprites/equipment/unit_20.png` |
| 397.1 Kio | `assets/sprites/equipment/unit_15.png` |
| 391.9 Kio | `assets/sprites/equipment/unit_30.png` |
| 347.2 Kio | `assets/sprites/equipment/unit_03.png` |
| 342.2 Kio | `assets/sprites/equipment/unit_01.png` |
| 340.9 Kio | `assets/sprites/equipment/unit_02.png` |
| 335.7 Kio | `assets/sprites/equipment/unit_00.png` |
| 321.1 Kio | `assets/sprites/equipment/unit_25.png` |
| 319.0 Kio | `assets/sprites/equipment/unit_60.png` |
| 300.1 Kio | `assets/sprites/equipment/unit_10.png` |
| 299.4 Kio | `assets/sprites/equipment/unit_05.png` |
| 85.7 Kio | `assets/sprites/turrets/tesla/tier3/turret_base.png` |
| 83.7 Kio | `assets/sprites/turrets/railgun/tier3/turret_base.png` |
| 83.3 Kio | `assets/sprites/turrets/scatter/tier3/turret_base.png` |
| 80.5 Kio | `assets/sprites/turrets/tesla/effects/turret_charge.png` |
| 79.4 Kio | `assets/sprites/turrets/scatter/effects/turret_charge.png` |
| 73.7 Kio | `assets/sprites/turrets/railgun/effects/turret_charge.png` |
| 66.3 Kio | `assets/sprites/turrets/tesla/tier2/turret_base.png` |
| 66.2 Kio | `assets/sprites/turrets/railgun/tier2/turret_base.png` |

## 4. Dossiers présents dans le dépôt mais exclus de l'export

Filtres d'exclusion des presets : `docs/*,apk-work/*,apk2-work/*,space-arena-assets/*,android/*,build/*,tools/*,galaxy-siege-3.apk,GalaxySiege3.exe,game.js,index.html,styles.css`; `docs/*,apk-work/*,apk2-work/*,space-arena-assets/*,android/*,build/*,tools/*,galaxy-siege-3.apk,GalaxySiege3.exe,game.js,index.html,styles.css,scripts/audio/audio_tests.gd,scripts/farm/farm_tests.gd,scripts/game/crystal_return_tests.gd,scripts/game/enemy_tests.gd,scripts/game/game_tests.gd,scripts/game/reward_recovery_tests.gd,scripts/hangar/hangar_interaction_tests.gd,scripts/menu/menu_tests.gd,scripts/progression/map_navigation_tests.gd,scripts/progression/progress_tests.gd,scripts/progression/user_path_tests.gd,scripts/ship/ship_tests.gd,scripts/ui/ui_geometry_tests.gd,scripts/viewer/module_lab_tests.gd,scripts/audit/*,scripts/game/enemy_renderer.gd,scripts/game/game_render_golden.gd,scripts/game/game_renderer.gd,scripts/generators/generator_batch.gd,scripts/hangar/hangar_renderer.gd,scripts/menu/screens_renderer.gd,scripts/progression/progress_renderer.gd,scripts/viewer/module_lab_renderer.gd,scripts/render/*,scripts/farm/farm_bench.gd,scripts/menu/screen_layout_audit.gd,scenes/render.tscn,skills-lock.json,Data/render_screens.json,VFX Free Pack/*,scripts/viewer/module_lab.gd,scripts/viewer/module_lab_data.gd,scripts/viewer/fuel_preview_capture.gd,scripts/viewer/generator_lab.gd,scripts/game/perf_monitor.gd,scenes/module_lab.tscn,scenes/fuel_preview_capture.tscn,scenes/generator_lab.tscn,scripts/game/enemy_core_tests.gd,scripts/game/game_combat_tests.gd,scripts/game/game_core_tests.gd,scripts/game/game_weapon_tests.gd,scripts/game/game_world_tests.gd,scripts/hangar/hangar_core_tests.gd,scripts/hangar/hangar_flow_tests.gd,scripts/menu/menu_core_tests.gd,scripts/menu/menu_layout_tests.gd,scripts/menu/menu_localization_tests.gd,scripts/progression/progress_core_tests.gd,scripts/game/game_asset_hud_tests.gd,scripts/game/game_asset_rocket_tests.gd,scripts/game/game_world_env_tests.gd,scripts/menu/menu_draw_helpers_tests.gd,scripts/menu/menu_localization_helpers_tests.gd,scripts/menu/menu_localization_audit_tests.gd,scripts/menu/menu_localization_endgame_tests.gd,scripts/menu/menu_records_tests.gd`; `docs/*,apk-work/*,apk2-work/*,space-arena-assets/*,android/*,build/*,tools/*,galaxy-siege-3.apk,GalaxySiege3.exe,game.js,index.html,styles.css,scripts/audio/audio_tests.gd,scripts/farm/farm_tests.gd,scripts/game/crystal_return_tests.gd,scripts/game/enemy_tests.gd,scripts/game/game_tests.gd,scripts/game/reward_recovery_tests.gd,scripts/hangar/hangar_interaction_tests.gd,scripts/menu/menu_tests.gd,scripts/progression/map_navigation_tests.gd,scripts/progression/progress_tests.gd,scripts/progression/user_path_tests.gd,scripts/ship/ship_tests.gd,scripts/ui/ui_geometry_tests.gd,scripts/viewer/module_lab_tests.gd,scripts/audit/*,scripts/game/enemy_renderer.gd,scripts/game/game_render_golden.gd,scripts/game/game_renderer.gd,scripts/generators/generator_batch.gd,scripts/hangar/hangar_renderer.gd,scripts/menu/screens_renderer.gd,scripts/progression/progress_renderer.gd,scripts/viewer/module_lab_renderer.gd,scripts/render/*,scripts/farm/farm_bench.gd,scripts/menu/screen_layout_audit.gd,scenes/render.tscn,skills-lock.json,Data/render_screens.json,VFX Free Pack/*,scripts/viewer/module_lab.gd,scripts/viewer/module_lab_data.gd,scripts/viewer/fuel_preview_capture.gd,scripts/viewer/generator_lab.gd,scripts/game/perf_monitor.gd,scenes/module_lab.tscn,scenes/fuel_preview_capture.tscn,scenes/generator_lab.tscn,assets/sprites/fonddujeu.png,assets/sprites/backgroundhangar.png,assets/sprites/hd/backgroundhangar_hd.webp,assets/sprites/hd/fonddujeu_hd.webp,assets/sprites/fuellevel*.png,assets/sprites/aliengun*.png,assets/sprites/magnet*.png,assets/sprites/plasma*.png,assets/sprites/protoshield*.png,assets/sprites/shield*.png,assets/sprites/laser*.png,assets/sprites/newmodelelaserniveau1hd.png,assets/sprites/riffle*.png,assets/sprites/roquette_base*.png,assets/sprites/roquette_niveau*.png,assets/sprites/baseniveau*.png,scripts/game/enemy_core_tests.gd,scripts/game/game_combat_tests.gd,scripts/game/game_core_tests.gd,scripts/game/game_weapon_tests.gd,scripts/game/game_world_tests.gd,scripts/hangar/hangar_core_tests.gd,scripts/hangar/hangar_flow_tests.gd,scripts/menu/menu_core_tests.gd,scripts/menu/menu_layout_tests.gd,scripts/menu/menu_localization_tests.gd,scripts/progression/progress_core_tests.gd,scripts/game/game_asset_hud_tests.gd,scripts/game/game_asset_rocket_tests.gd,scripts/game/game_world_env_tests.gd,scripts/menu/menu_draw_helpers_tests.gd,scripts/menu/menu_localization_helpers_tests.gd,scripts/menu/menu_localization_audit_tests.gd,scripts/menu/menu_localization_endgame_tests.gd,scripts/menu/menu_records_tests.gd`.

| Dossier | Taille sur disque |
| --- | ---: |
| `build/` | 1.6 Gio |
| `tools/` | 173.8 Mio |
| `docs/` | 134.9 Mio |
| `android/` | 13 o |
| `apk-work/` | 0 o |
| `apk2-work/` | 0 o |

## 5. Paquets Android et exécutables présents

| Paquet | Taille |
| --- | ---: |
| `build/android/GalaxySiege3-0.10.0-release.apk` | 290.1 Mio (304237280 o) |
| `build/android/GalaxySiegeReborn-0.10.1-release.apk` | 286.8 Mio (300696905 o) |
| `build/android/GalaxySiegeReborn-0.10.0-release.apk` | 245.1 Mio (256978677 o) |
| `build/android/GalaxySiege3-0.10.0-release.aab` | 194.6 Mio (204013934 o) |
| `build/android/GalaxySiege3-0.10.0.apk` | 154.3 Mio (161775388 o) |
| `build/android/GalaxySiegeReborn-0.10.0-release.aab` | 153.3 Mio (160714551 o) |
| `build/android/GalaxySiegeReborn-0.10.1-release.aab` | 144.2 Mio (151243202 o) |
| `build/windows/GalaxySiege3.exe` | 117.8 Mio (123493184 o) |
| `build/android/GalaxySiege3-0.10.0.aab` | 61.1 Mio (64030157 o) |

### Répartition des archives Android (octets compressés dans le ZIP)

#### `build/android/GalaxySiege3-0.10.0-release.aab` — 194.6 Mio
- Par architecture : `arm64-v8a` 23.3 Mio, `armeabi-v7a` 24.7 Mio
- Par groupe : `assets` 141.7 Mio, `dex` 1.7 Mio, `media` 385.3 Kio, `native` 48.1 Mio, `other` 809.3 Kio
- Téléchargement par architecture : les AAB utilisent les modules dynamiques Play ; le poids réel téléchargé dépend de l'architecture et de la densité de l'appareil et doit être mesuré avec `bundletool get-size total` ou sur Google Play.

#### `build/android/GalaxySiege3-0.10.0-release.apk` — 290.1 Mio
- Par architecture : `arm64-v8a` 69.1 Mio, `armeabi-v7a` 72.4 Mio
- Par groupe : `assets` 144.8 Mio, `dex` 1.7 Mio, `media` 386.2 Kio, `native` 141.5 Mio, `other` 59.7 Kio
- Téléchargement par architecture : les AAB utilisent les modules dynamiques Play ; le poids réel téléchargé dépend de l'architecture et de la densité de l'appareil et doit être mesuré avec `bundletool get-size total` ou sur Google Play.

#### `build/android/GalaxySiege3-0.10.0.aab` — 61.1 Mio
- Par architecture : `arm64-v8a` 23.3 Mio, `armeabi-v7a` 24.7 Mio
- Par groupe : `assets` 10.2 Mio, `dex` 1.7 Mio, `media` 385.3 Kio, `native` 48.1 Mio, `other` 255.7 Kio
- Téléchargement par architecture : les AAB utilisent les modules dynamiques Play ; le poids réel téléchargé dépend de l'architecture et de la densité de l'appareil et doit être mesuré avec `bundletool get-size total` ou sur Google Play.

#### `build/android/GalaxySiege3-0.10.0.apk` — 154.3 Mio
- Par architecture : `arm64-v8a` 69.1 Mio, `armeabi-v7a` 72.4 Mio
- Par groupe : `assets` 10.2 Mio, `dex` 1.7 Mio, `media` 386.2 Kio, `native` 141.5 Mio, `other` 56.5 Kio
- Téléchargement par architecture : les AAB utilisent les modules dynamiques Play ; le poids réel téléchargé dépend de l'architecture et de la densité de l'appareil et doit être mesuré avec `bundletool get-size total` ou sur Google Play.

#### `build/android/GalaxySiegeReborn-0.10.0-release.aab` — 153.3 Mio
- Par architecture : `arm64-v8a` 23.3 Mio, `armeabi-v7a` 24.7 Mio
- Par groupe : `assets` 101.8 Mio, `dex` 1.7 Mio, `media` 707.7 Kio, `native` 48.1 Mio, `other` 345.0 Kio
- Téléchargement par architecture : les AAB utilisent les modules dynamiques Play ; le poids réel téléchargé dépend de l'architecture et de la densité de l'appareil et doit être mesuré avec `bundletool get-size total` ou sur Google Play.

#### `build/android/GalaxySiegeReborn-0.10.0-release.apk` — 245.1 Mio
- Par architecture : `arm64-v8a` 69.1 Mio, `armeabi-v7a` 72.4 Mio
- Par groupe : `assets` 100.8 Mio, `dex` 1.7 Mio, `media` 386.2 Kio, `native` 141.5 Mio, `other` 59.7 Kio
- Téléchargement par architecture : les AAB utilisent les modules dynamiques Play ; le poids réel téléchargé dépend de l'architecture et de la densité de l'appareil et doit être mesuré avec `bundletool get-size total` ou sur Google Play.

#### `build/android/GalaxySiegeReborn-0.10.1-release.aab` — 144.2 Mio
- Par architecture : `arm64-v8a` 23.3 Mio, `armeabi-v7a` 24.7 Mio, `x86_64` 24.6 Mio
- Par groupe : `assets` 68.1 Mio, `dex` 1.7 Mio, `media` 707.7 Kio, `native` 72.7 Mio, `other` 347.8 Kio
- Téléchargement par architecture : les AAB utilisent les modules dynamiques Play ; le poids réel téléchargé dépend de l'architecture et de la densité de l'appareil et doit être mesuré avec `bundletool get-size total` ou sur Google Play.

#### `build/android/GalaxySiegeReborn-0.10.1-release.apk` — 286.8 Mio
- Par architecture : `arm64-v8a` 69.1 Mio, `armeabi-v7a` 72.4 Mio, `x86_64` 71.9 Mio
- Par groupe : `assets` 70.3 Mio, `dex` 1.7 Mio, `media` 714.1 Kio, `native` 213.4 Mio, `other` 59.7 Kio
- Téléchargement par architecture : les AAB utilisent les modules dynamiques Play ; le poids réel téléchargé dépend de l'architecture et de la densité de l'appareil et doit être mesuré avec `bundletool get-size total` ou sur Google Play.

## 6. Pistes d'optimisation priorisées

1. Après vérification manuelle des références et un test de rendu, traiter les doublons exacts et les gros médias réellement inutilisés : gain sans perte de qualité visible.
2. Pour les textures HD, conserver le PNG pour les interfaces nettes et évaluer WebP/ETC2/ASTC pour les planches d'ennemis sur Android ; valider chaque conversion par comparaison visuelle et sur appareil.
3. Les vidéos et musiques sont déjà en formats compressés (OGV/MP3) : ne pas les réencoder sans mesure d'audience ni test de qualité.
4. `docs/`, `tools/`, `build/`, `android/` et les dossiers de travail APK sont exclus des presets : ils ne pèsent pas dans l'APK/AAB mais occupent le dépôt et le disque de développement.
5. Aucun gain mémoire ou de téléchargement n'est déclaré sans mesure sur un appareil Android réel.
