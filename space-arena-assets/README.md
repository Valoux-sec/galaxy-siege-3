# Space Arena 3.35.0 — extracted graphic assets

Source APK: `Space_Arena-3.35.0.apk` (package `com.herocraft.game.free.spaceshipbattles`).

Extracted from the Unity Addressables bundles (`assets/aa/Android/*.bundle`),
the serialized runtime files (`assets/bin/Data/*`) and the Android resources
(`res/*`). Everything is deduplicated by SHA-256, so identical images share one
file even when several game objects reference them.

## Totals

| Type | Manifest entries | Unique files |
|---|---:|---:|
| Sprites (cropped) | 2243 | 2143 |
| Texture2D (atlases / full textures) | 916 | 895 |
| Android resources (icons, drawables) | 331 | 315 |
| Meshes (OBJ) | 36 | 33 |
| Fonts (TTF/OTF) | 7 | 7 |

- **3533** indexed objects
- **3334** unique files
- Every PNG was verified with Pillow (3292 files, 0 errors)

## Groups

| Folder | Entries | Unique files |
|---|---:|---:|
| `9f39d1ec60c623cc8433f1e32cd16215` | 12 | 12 |
| `apk-res` | 331 | 315 |
| `avatars` | 8 | 8 |
| `builtin` | 50 | 50 |
| `data` | 238 | 225 |
| `duplicateassetisolation` | 30 | 29 |
| `fonts` | 8 | 8 |
| `main` | 1803 | 1749 |
| `offers` | 3 | 3 |
| `pilots` | 66 | 66 |
| `scenes` | 165 | 157 |
| `ships` | 819 | 819 |

`main` contains the bulk of the UI, icons, backgrounds, effects and shared
textures. `ships` contains the ship skins (one sprite + one texture per skin),
`pilots` the pilot portraits, `scenes` the loading/splash screens, `builtin`
Unity default resources, `apk-res` the Android launcher icons and third-party
drawables, and `data` the assets found in serialized `.assets`/level files.

## Preview

Open `gallery.html` in a browser for a searchable, filterable thumbnail gallery.
It has no server dependency and works straight from the filesystem.

## Ship skins found

Achilles, Achilles_skin1, Achilles_skin2, Achilles_skin3, Achilles_skin4, Achilles_skin5, Acolyte, Acolyte_skin1, Acolyte_skin2, Arbiter, Arbiter_skin1, Arbiter_skin2, Arbiter_skin3, Arrow, Arrow_skin1, Arrow_skin2, Arrow_skin3, Arrow_skin4, Arrow_skin5, Aximus, Aximus_skin1, Aximus_skin3, Aximus_skin4, Baron, Baron_skin1, Baron_skin2, Baron_skin3, Broadsword, Broadsword_skin1, Broadsword_skin2, Broadsword_skin3, Broadsword_skin4, Broadsword_skin5, Broadsword_skin6, Captain, Captain_skin1, Captain_skin2, Captain_skin3, Centurion, Centurion_peace, Centurion_skin1, Centurion_skin2, Centurion_skin5, Centurion_skin6, Centurion_skin7, Centurion_skin8, Cerberos, Cerberos_skin1, Cerberos_skin10, Cerberos_skin11, Cerberos_skin2, Cerberos_skin3, Cerberos_skin4, Cerberos_skin5, Cerberos_skin6, Cerberos_skin7, Cerberos_skin8, Cerberos_skin9, Charger, Charger_skin1, Charger_skin2, Charger_skin3, Corvette, Corvette+1, Corvette+2, Corvette_atlas, Corvette_atlas_em, Corvette_atlas_n, Corvette_skin1, Corvette_skin2, Corvette_skin3, Corvette_skin4, Corvette_skin5, Corvette_skin6, Crusader, Crusader_peace, Crusader_skin1, Crusader_skin3, Crusader_skin4, Crusader_skin5, Crusader_skin6, Crusader_skin7, Crusader_skin8, Crusader_skin9, Dart, Dart+1, Dart+2_left, Dart+2_right, Dart+3_left, Dart+3_right, Dart_atlas, Dart_atlas_em, Dart_atlas_n, Dart_skin1, Dart_skin2, Dart_skin3, DeathStar, Drone, Drone_atlas, Drone_atlas_n, Duke, Duke_skin1, Duke_skin2, Duke_skin3, EggMain, EggSupp, Eidolon, Eidolon_skin1, Eidolon_skin2, Eidolon_skin3, Elk, Elk_skin1, Elk_skin2, Elk_skin3, Falcon, Falcon_skin1, Falcon_skin2, Falcon_skin3, Falcon_skin4, Hammerhead, Hammerhead+1_left, Hammerhead+1_right, Hammerhead+2_left, Hammerhead+2_right, Hammerhead+3, HammerheadMk2, Hammerhead_atlas, Hammerhead_atlas_em, Hammerhead_atlas_n, Hammerhead_skin2, Hammerhead_skin3, Hammerhead_skin4, Hammerhead_skin5, Hammerhead_skin6, Hammerhead_skin7, Hawk, Hawk_skin1, Hawk_skin2, Hawk_skin3, Heavy_Fighter, Heavy_Fighter_atlas, Heavy_Fighter_atlas_em, Heavy_Fighter_atlas_n, Heavy_Fighter_skin1, Heavy_Fighter_skin10, Heavy_Fighter_skin11, Heavy_Fighter_skin12, Heavy_Fighter_skin13, Heavy_Fighter_skin2, Heavy_Fighter_skin3, Heavy_Fighter_skin4, Heavy_Fighter_skin5, Heavy_Fighter_skin6, Heavy_Fighter_skin7, Heavy_Fighter_skin8, Heavy_Fighter_skin9, Ironwing, Ironwing+1, Ironwing+2_left, Ironwing+2_right, Ironwing+3, Ironwing_atlas, Ironwing_atlas_em, Ironwing_atlas_n, Ironwing_skin1, Ironwing_skin2, Ironwing_skin3, Ironwing_skin4, Ironwing_skin5, Ironwing_skin6, Javelin, Javelin_skin1, Javelin_skin2, Javelin_skin3, Javelin_skin4, Javelin_skin5, Javelin_skin6, Kabuto, Kabuto_skin1, Kabuto_skin2, Kabuto_skin3, Kahje, Kahje_skin1, Kahje_skin2, Kahje_skin3, Kahje_skin4, Kahje_skin5, Kahje_skin6, Khonarl, Khonarl_skin1, Khonarl_skin2, Khonarl_skin3, Khonarl_skin4, Khonarl_skin5, Khonarl_skin6, Krigerskold, Krigerskold_skin1, Krigerskold_skin2, Krigerskold_skin3, Kronos, Kronos_skin1, Kronos_skin2, Kronos_skin3, Kronos_skin4, Kronos_skin5, Kronos_skin6, Kronos_skin7, Lightning, Lightning+1, Lightning+2, Lightning_atlas, Lightning_atlas_em, Lightning_atlas_n, Lightning_skin1, Lightning_skin2, Lightning_skin3, Lightning_skin4, Lightning_skin5, Lightning_skin6, Lightning_skin7, Lightning_skin8, Lightning_skin9, Miran, Miran_skin1, Miran_skin2, Miran_skin3, Miran_skin4, Mjollnir, MjollnirMk2, Mjollnir_skin1, Mjollnir_skin2, Mjollnir_skin3, Morningstar, Morningstar_skin1, Morningstar_skin2, Morningstar_skin3, Morningstar_skin4, Morningstar_skin5, Morningstar_skin6, Myrmidon, Myrmidon_skin1, Myrmidon_skin2, Myrmidon_skin3, Myrmidon_skin4, Myrmidon_skin5, Myrmidon_skin6, Myrmidon_skin7, Myrmidon_skin8, Oblivionark, Oblivionark_peace, Oblivionark_skin3, Oblivionark_skin4, Oblivionark_skin5, Oblivionark_skin6, Oblivionark_skin7, Orkaan, Orkaan_skin1, Orkaan_skin2, Orkaan_skin3, Orkaan_skin4, Orkaan_skin5, Overlord, Overlord_skin1, Overlord_skin2, Paris, Paris_skin1, Paris_skin2, Paris_skin3, Phantom, Phantom_skin1, Phantom_skin2, Phantom_skin3, Phantom_skin4, Prophet, Prophet_peace, Prophet_skin1, Prophet_skin4, Prophet_skin5, Prophet_skin6, Prophet_skin7, RadiantX, RadiantX_skin1, RadiantX_skin2, RadiantX_skin3, Rapier, Rapier+1, Rapier+2_left, Rapier+2_right, Rapier+3, Rapier_atlas, Rapier_atlas_em, Rapier_atlas_n, Rapier_skin1, Rapier_skin2, Rapier_skin3, Raven, Raven+1, Raven+2_left, Raven+2_right, Raven+3_left, Raven+3_right, Raven_atlas, Raven_atlas_em, Raven_atlas_n, Raven_skin1, Raven_skin2, Raven_skin3, Revenant, Revenant_skin1, Revenant_skin2, Revenant_skin3, Ritari, RitariMk2, Ritari_skin1, Ritari_skin2, Ritari_skin3, Scythe, Scythe+1_left, Scythe+1_right, Scythe+2_left, Scythe+2_right, Scythe+3_left, Scythe+3_right, Scythe_atlas, Scythe_atlas_em, Scythe_atlas_n, Scythe_skin1, Scythe_skin2, Scythe_skin3, Scythe_skin4, Scythe_skin5, Scythe_skin6, Sleipnir, Sleipnir_skin1, Sleipnir_skin2, Sleipnir_skin3, Small_Fighter, Small_Fighter_atlas, Small_Fighter_atlas_em, Small_Fighter_atlas_n, Small_Fighter_skin1, Small_Fighter_skin10, Small_Fighter_skin11, Small_Fighter_skin12, Small_Fighter_skin13, Small_Fighter_skin2, Small_Fighter_skin3, Small_Fighter_skin4, Small_Fighter_skin5, Small_Fighter_skin6, Small_Fighter_skin7, Small_Fighter_skin8, Small_Fighter_skin9, Sparrow, Sparrow_skin1, Sparrow_skin2, Sparrow_skin3, Sparrow_skin4, StarDestroyer, StarDestroyerSigma, StarDestroyerSigma_skin1, StarDestroyer_skin1, StarDestroyer_skin10, StarDestroyer_skin11, StarDestroyer_skin12, StarDestroyer_skin2, StarDestroyer_skin3, StarDestroyer_skin8, StarDestroyer_skin9, StarKiller, Starbridge, Starbridge_peace, Starbridge_skin1, Starbridge_skin10, Starbridge_skin2, Starbridge_skin4, Starbridge_skin5, Starbridge_skin6, Starbridge_skin7, Starbridge_skin8, Starbridge_skin9, Stormoon, Supreme, Supreme_skin1, Supreme_skin2, Supreme_skin3, Supreme_skin4, Supreme_skin5, Supreme_skin6, Supreme_skin7, Supreme_skin8, TIE_Fighter, TIE_Fighter_skin1, TIE_Fighter_skin2, TIE_Fighter_skin3, TIE_Fighter_skin4, Thane, Thane_skin1, Thane_skin2, Thane_skin3, Therion, Therion2, TherionMk3, Therion_skin2, Therion_skin3, Therion_skin4, Therion_skin5, Therion_skin6, Therion_skin7, Valkyrie, Valkyrie+1, Valkyrie+2_left, Valkyrie+2_right, Valkyrie+3, Valkyrie_atlas, Valkyrie_atlas_em, Valkyrie_atlas_n, Valkyrie_skin1, Valkyrie_skin2, Valkyrie_skin3, Valkyrie_skin4, Valkyrie_skin5, Valkyrie_skin6, Vanguard, Vanguard_skin1, Vexar, Vexar_skin1, Vindicator, Vindicator_skin1, Vindicator_skin2, Vindicator_skin3, Viper, Viper+1, Viper+2_left, Viper+2_right, Viper_atlas, Viper_atlas_em, Viper_atlas_n, Viper_skin1, Viper_skin2, Viper_skin3, Viper_skin4, Viper_skin5, Viper_skin6, Vulcan, Vulcan_skin1, Vulcan_skin2, Vulcan_skin3, Vulture, Vulture_skin1, Vulture_skin2, Vulture_skin3, Vulture_skin4, Vulture_skin5, Vulture_skin6, Wanderer, Wanderer_skin1, Wanderer_skin2, Wanderer_skin3, Warrior, Warrior_peace, Warrior_skin10, Warrior_skin11, Warrior_skin12, Warrior_skin2, Warrior_skin3, Warrior_skin4, Warrior_skin5, Warrior_skin6, Warrior_skin7, Warrior_skin8, Warrior_skin9, Wing, Wing_skin1, Wing_skin2, Wing_skin3, Wraith, Wraith_skin1, Wraith_skin2, Wraith_skin3

## Pilots found

avatar_pilot_01, avatar_pilot_02, avatar_pilot_03, avatar_pilot_04, avatar_pilot_05, avatar_pilot_06, avatar_pilot_07, avatar_pilot_08, avatar_pilot_09, avatar_pilot_10, avatar_pilot_11, avatar_pilot_12, avatar_pilot_13, avatar_pilot_14, avatar_pilot_15, avatar_pilot_16, avatar_pilot_17, avatar_pilot_18, avatar_pilot_19, avatar_pilot_20, avatar_pilot_21, avatar_pilot_22, avatar_pilot_23, avatar_pilot_24, avatar_pilot_25, avatar_pilot_26, avatar_pilot_27, avatar_pilot_28, avatar_pilot_29, avatar_pilot_30, avatar_pilot_31, avatar_pilot_32, avatar_pilot_33

## Folder layout

```
space-arena-assets/
  <group>/sprites/     cropped Sprite PNGs (transparency preserved)
  <group>/textures/    full Texture2D PNGs, including 4096x4096 UI atlases
  <group>/meshes/      Wavefront OBJ meshes
  <group>/fonts/       embedded TTF/OTF font files
  apk-res/             Android res/ images, preserving res/ subfolders
  manifest.json        full index (name, type, source, dimensions, hash…)
  manifest.csv         same data in CSV
  gallery.html         searchable local gallery
```

## Re-extract

```powershell
py -3 -m pip install UnityPy
py -3 tools/extract_unity_assets.py
py -3 tools/validate_extract.py
py -3 tools/make_report.py
```

## Note

The assets remain the property of their respective rights holders
(HeroCraft / Space Arena). Keep this extraction for personal study,
preservation or interoperability work only.
