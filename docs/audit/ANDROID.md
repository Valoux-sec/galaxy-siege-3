# Rapport de tests Android

> **Droits :** les APK et AAB embarquent des ressources extraites de l'APK
> commercial Galaxy Siege 3 (MyPlayYard). Ils sont réservés à un usage privé.
> Ne pas les publier sur Google Play ou ailleurs sans autorisation écrite des
> ayants droit. Voir [`../../THIRD_PARTY_NOTICES.md`](../../THIRD_PARTY_NOTICES.md).

Version **0.10.0**, état au **21 décembre 2026** (mise à jour
documentaire du 23 décembre 2026). **Aucun test Android
sur appareil ou émulateur n'a pu être exécuté.** Ce rapport distingue les
contrôles statiques des artefacts présents localement des tests d'exécution,
qui sont absents.

> **Mise à jour du 23 décembre 2026 :** la vidéo commerciale
> `assets/video/loading.ogv` a été retirée des sources le 21 décembre 2026
> (comme `172_Days.ttf`) et le code du lecteur vidéo avec son fondu audio a été
> retiré le 23 décembre 2026. L'écran de chargement courant affiche le titre en
> fondu pendant 2 s puis ouvre le menu, avec saut facultatif. Les artefacts du
> 20 décembre (`GalaxySiege3.exe`) et du 21 décembre (AAB release Reborn 1009)
> l'embarquent encore : ils restent historiques et ne doivent pas être
> republiés. Les tests de pause audio couvrent désormais
> `NOTIFICATION_APPLICATION_PAUSED`/`RESUMED` en headless (`--verify-audio`
> 130), sans test sur appareil.

## 1. Artefacts présents localement

> Les chemins `build/android/` désignent des artefacts locaux ignorés par Git
> et absents d'un checkout propre. Les tailles et hashes documentent les
> fichiers réellement présents le 21 décembre 2026.

| Artefact | Date | Taille | SHA-256 |
| --- | --- | ---: | --- |
| `build/android/GalaxySiege3-0.10.0.apk` | 1er décembre 2026 | 161 775 388 o | `ad56fee1caf8a7eea4ef1780ac9b9ff16c550d9acabb6f72966c22b831e73b1e` |
| `build/android/GalaxySiege3-0.10.0.aab` | 1er décembre 2026 | 64 030 157 o | `faa42be14f5a3ed406e6de83eb95e485dfe034ff8c06617e02260d64aac9d86d` |
| `build/android/GalaxySiege3-0.10.0-release.aab` | 16 décembre 2026 | 204 013 934 o | `261156ccf31e94e77e11c44bec5479801de6072f01ed6b547d10942a9c252efd` |
| `build/android/GalaxySiege3-0.10.0-release.apk` | 16 décembre 2026 | 304 237 280 o | `8e35680ba5858e2dbbb7cd13dbd8ded4eb9401b19d364fc5360bac412789c166` |
| `build/android/GalaxySiegeReborn-0.10.0-release.aab` | 21 décembre 2026 | 159 132 753 o | `af0e167231b63bdb7b9b04fcb4306977b2b4058e45471b8b3de9f71c6999cdca` |
| `build/android/GalaxySiegeReborn-0.10.0-release.apk` | 18 décembre 2026 | 256 978 677 o | `d9f6803de466f218ef8a2b67d2aeb9d0832e32cffb84b04e7808d811e4bcc94f` |
| `build/android/GalaxySiegeReborn-0.10.1-release.aab` | 25 décembre 2026 | 151 243 202 o | `35d03f1e0e4a0cf4d9df890c9a10b013a9bd13bdfedf938f6ef5dbe28b2b2f1f` |
| `build/android/GalaxySiegeReborn-0.10.1-release.apk` | 25 décembre 2026 | 300 696 905 o | `9a4286d7072f7eefb3c6867c0d871f1c781eb17242417fc0471fd7f0b49ef780` |

L'AAB release Reborn `build/android/GalaxySiegeReborn-0.10.1-release.aab` (versionCode 1011, versionName 0.10.1, 151 243 202 o, SHA-256 `35d03f1e0e4a0cf4d9df890c9a10b013a9bd13bdfedf938f6ef5dbe28b2b2f1f`) est exporté le 25 décembre 2026 avec le preset `Android AAB Release` ; l'APK universel `build/android/GalaxySiegeReborn-0.10.1-release.apk` (300 696 905 o, SHA-256 `9a4286d7072f7eefb3c6867c0d871f1c781eb17242417fc0471fd7f0b49ef780`) en est dérivé par `tools/export_android_apk.sh` (package `galaxysiegereborn.apk`, apksigner OK).

Il n'y a **pas** d'APK debug, ni de `build/android/BUILD-INFO.txt` ou
`SHA256SUMS.txt` dans le dossier au 21 décembre 2026. L'AAB Reborn a été
réexporté le 21 décembre 2026 avec le code 1009 ; l'APK universel Reborn
présent reste celui dérivé de l'export précédent (code 1005). Le kit
graphique du lance-roquettes du 21 décembre 2026
(`docs/ROCKET-LAUNCHER-KIT.md` : 20 roquettes, 20 boîtiers, flamme plasma) est
embarqué dans l'AAB 1009, qui remplace les roquettes et boîtiers précédents.
L'APK et l'AAB du
1er décembre **ne contiennent pas** les correctifs de décembre (dont le
retrait des scripts de test des exports) et restent des artefacts historiques.
Le preset `Android AAB Release` (`[preset.4]` dans `export_presets.cfg`) exclut
désormais les tests et outils de développement, ainsi que `apk-work/*`,
`apk2-work/*`, `space-arena-assets/*`, `docs/*`, `build/*`, `android/*`,
`galaxy-siege-3.apk`, `GalaxySiege3.exe` et les fichiers web (même règle pour
les 5 presets, vérifiée par `tools/check_export_hygiene.py`), y compris
`scripts/menu/screen_layout_audit.gd`). Le keystore release d'origine
(`galaxy-siege-release.keystore`) et son mot de passe restent introuvables :
une nouvelle clé de test locale a été créée hors dépôt le 15 décembre 2026
dans `%LOCALAPPDATA%\Android\keystores`. Pour la nouvelle fiche Google Play,
l'AAB release `build/android/GalaxySiegeReborn-0.10.0-release.aab` (package
`galaxysiegereborn.apk`, nom affiché `Galaxy Siege: Reborn`) est réexporté le
21 décembre 2026 par `tools/export_android_aab.sh` avec cette clé, le code de
version 1009 (1000 et 1001 étaient déjà utilisés sur Google Play ; 1002 à 1008
ont servi aux exports précédents), le rapport de combat détaillé, les objectifs
secondaires et le bonus de performance, les records personnels et de carrière
persistants, les panneaux de fin victoire/défaite à 6 lignes, l'écran records
enrichi, la polyphonie audio (16 voix), l'export/import de sauvegarde, les tests
21:9, l'écran de chargement vidéo (`assets/video/loading.ogv`, splash Godot
désactivé ; encore embarqué dans cet AAB du 21 décembre, retiré des sources le
21 décembre 2026) avec son délai de secours, les boîtiers de roquette 2 à 10 simplifiés
en pinces à liseré, le tutoriel multilingue EN/FR/RU, les correctifs du parcours
utilisateur et des écrans mobiles du 18 décembre 2026 (Scores, Boutique,
Trophées, Menu, Réglages, fond plein stage des bandes latérales Android,
inventaire de la boutique agrandi à 24 cases avec flèches et aide, grille
boutique à 6 colonnes en 20:9 ; les contrôles tactiles 20:9 et 16:9 sont des
tests, exclus de l'AAB), le retrait du bouton « Plus de jeux » et du code mort
RetroUI/demo, les effets du kit de tourelles 60/61/62 (flash de bouche,
projectiles, chargement et explosions), la tuile HD `GA_cell` sans lettre H,
l'atelier des modules à 20 niveaux visibles, le manifeste des tourelles, le kit
lance-roquettes complet (20 roquettes, 20 boîtiers, flamme plasma), la migration
du dossier `user://` depuis « Galaxy Siege 3 », le libellé
« Galaxy Siege: Reborn » et les correctifs d'audit du 21 décembre (projectile CABIN_2, reprise
de récompense, minuterie Faille, noms localisés, tutoriel hors arbre). Le
preset release exclut aussi `skills-lock.json` et `Data/render_screens.json`. L'ancien
AAB release `build/android/GalaxySiege3-0.10.0-release.aab` et son APK
universel `build/android/GalaxySiege3-0.10.0-release.apk` (package
`voidframe.apk`) sont conservés comme artefacts de la passe précédente, avec
les correctifs courants ; l'APK universel a été produit avec `bundletool
build-apks --mode=universal` et signé avec la même clé de test locale. Le
script `tools/export_android_apk.sh` régénère désormais l'APK universel depuis
l'AAB de la nouvelle fiche avec cette clé.

## 2. Contrôles statiques de l'APK historique du 1er décembre (15 décembre 2026)

| Contrôle | Résultat sur l'APK présent |
| --- | --- |
| `aapt dump badging` | `com.myplayyard.gs3.reconstruction`, versionName 0.10.0, versionCode 1000, compileSdk 36 |
| SDK | minSdk 24, targetSdk 36 |
| Architectures (`native-code`) | `arm64-v8a`, `armeabi-v7a` |
| Features (`aapt dump badging`) | `android.hardware.faketouch` implicite (feature par défaut) ; le manifeste déclare seulement `uses-feature android:glEsVersion=0x30000` requis |
| Signature (`apksigner verify --verbose --print-certs`) | v2 valide, 1 signataire ; v1/v3/v4 absents |
| Certificat | `CN=Galaxy Siege 3 Reconstruction, OU=Build, O=MyPlayYard, L=Local, ST=Local, C=FR`, SHA-256 `dc8e639f25d4a91b1c48bd94be5a59339c57f8e4bf4d1036e4e84ad376a41b30` (clé de test RSA 4096) |

C'est une **clé de test Android**, pas une identité de production Google Play.
L'AAB présent du 1er décembre (artefact historique) n'a pas été revalidé dans
cette passe et reste conservé comme artefact historique ; il n'a pas été
réexporté. L'AAB release Reborn du 21 décembre 2026 a été réexporté avec le code 1009,
contrôlé et signé avec la même clé release.

### AAB release Galaxy Siege Reborn du 21 décembre 2026

La clé créée le 15 décembre 2026 est une **nouvelle clé de test locale**
(alias `galaxysiege`, RSA 4096, DN
`CN=Galaxy Siege 3 Reconstruction, OU=Build, O=MyPlayYard, L=Local, ST=Local, C=FR`,
empreinte SHA-256 `8a0ea4e914b215e7931da0d4c5bc0534bf934589b7d551f9382e8163b61aa64a`),
distincte de la clé perdue de l'APK du 1er décembre (`dc8e…1b30`). Elle ne
peut pas mettre à jour une installation signée avec l'ancienne clé et n'est
pas une clé de production Google Play.

`build/android/GalaxySiegeReborn-0.10.0-release.aab` est l'AAB signé destiné
à la nouvelle fiche Google Play `galaxysiegereborn.apk` (nom affiché
`Galaxy Siege: Reborn`). Il est réexporté le 21 décembre 2026 depuis l'arbre
courant avec `tools/export_android_aab.sh`, le preset `Android AAB Release`
(`[preset.4]`) et cette clé de test locale : 159 132 753 o, SHA-256
`af0e167231b63bdb7b9b04fcb4306977b2b4058e45471b8b3de9f71c6999cdca`. Il inclut
le rapport de combat détaillé, les objectifs secondaires et le bonus de
performance, les records personnels et de carrière persistants (sauvegarde v6
avec historique économique), les panneaux de fin victoire/défaite à 6 lignes,
l'écran records enrichi, la polyphonie audio (16 voix), l'export/import de
sauvegarde, le cadrage 21:9, les correctifs des écrans mobiles du 18 décembre
2026 (Scores, Boutique, Trophées, Menu, Réglages), le fond plein stage des
bandes latérales Android, la grille boutique à 6 colonnes en 20:9, l'écran de
chargement vidéo (encore embarqué dans cet AAB du 21 décembre ; retiré des
sources le 21 décembre 2026), les boîtiers de roquette simplifiés, le tutoriel multilingue
EN/FR/RU, le retrait du bouton « Plus de jeux » et du code mort RetroUI/demo
(les contrôles tactiles 20:9 et 16:9 sont des tests, exclus de l'AAB), les
effets du kit de tourelles 60/61/62, la tuile HD `GA_cell` sans lettre H,
l'atelier des modules à 20 niveaux visibles, le manifeste des tourelles, le kit
lance-roquettes complet (20 roquettes, 20 boîtiers, flamme plasma), la migration
du dossier `user://` depuis « Galaxy Siege 3 », le libellé
« Galaxy Siege: Reborn » et les correctifs d'audit du 21 décembre (projectile CABIN_2, reprise
de récompense, minuterie Faille, noms localisés, tutoriel hors arbre). Le
code de version 1009 remplace le code 1008 de l'export précédent (1000 et 1001
étaient déjà utilisés sur Google Play ; 1002 à 1008 ont servi aux exports
antérieurs).

| Contrôle | Résultat sur `GalaxySiegeReborn-0.10.0-release.aab` |
| --- | --- |
| `bundletool validate` (1.18.3) | OK, code 0 |
| `jarsigner -verify` | signature JAR valide, 1 signataire, certificat de test auto-signé, SHA256withRSA 4096 |
| `bundletool dump manifest` | `package="galaxysiegereborn.apk"`, `versionCode=1009`, `versionName=0.10.0`, `screenOrientation="11"` (paysage utilisateur/capteur), `resizeableActivity="true"`, `configChanges=0x3ff4`, minSdk 24, targetSdk 36, `allowBackup=false` |
| Contenu embarqué (`assetPackInstallTime/assets`) | 151 scripts `.gdc`, 28/29 fichiers `Data` identiques aux sources (`Data/render_screens.json` exclu car réservé aux renderers de dev), dont `Data/ui_texts.json` (386 clés par langue EN/FR/RU), `Data/ui/recordsRoom.json` (retour 72 × 52 et croix `CLOSE_RECT`) et `Data/ux_texts.json` (101 clés par langue) ; `scripts/game/battle_report.gdc`, `scripts/menu/records_skin.gdc`, `scripts/menu/records_geometry.gdc`, `scripts/game/turret_kit.gdc` et `scripts/autoload/app.gdc` présents ; `assets/sprites/turrets/manifest.json` identique à la source et 67 textures de tourelles importées (67 `.ctex`, 68 entrées sous `assets/sprites/turrets/`) ; 41 PNG du kit lance-roquettes (20 roquettes, 20 boîtiers, flamme plasma) importés (41 `.ctex`, 82 entrées `roquette_*`) ; texture importée de `GA_cell` (`1.png-1d6ffb1c004ed573ef4c8bf38db7dfda.ctex`) identique à la source ; `skills-lock.json` absent ; aucun script de test, renderer ni `screen_layout_audit` ; bibliothèques `arm64-v8a` et `armeabi-v7a` ; libellé embarqué `Galaxy Siege: Reborn` (`string/godot_project_name_string`) ; grille boutique à 6 colonnes en 20:9 dans les sources ; les contrôles tactiles restent hors AAB |
| Écran de chargement | `assets/video/loading.ogv` (1 691 976 o), `scripts/menu/loading_screen.gdc` (avec délai de secours) et `scenes/loading.tscn.remap` (vers `loading.scn`) embarqués dans cet AAB du 21 décembre 2026 ; splash Godot désactivé dans le preset. La vidéo a été retirée des sources le 21 décembre 2026 : un nouvel export n'affichera que le titre en fondu pendant 2 s, puis ouvrira le menu |
| Installation sur appareil | non exécutée : aucun appareil ou émulateur connecté |

L'APK universel présent `build/android/GalaxySiegeReborn-0.10.0-release.apk`
reste celui dérivé de l'AAB précédent (code 1005) ; il n'a pas été régénéré
pour le code 1009. Ses contrôles statiques (`aapt`, `apksigner`, `zipalign`)
portent donc sur le code 1005, pas sur l'AAB 1009.

### AAB release précédent (package `voidframe.apk`) du 16 décembre 2026

| Contrôle | Résultat sur `GalaxySiege3-0.10.0-release.aab` |
| --- | --- |
| `bundletool validate` (1.18.3) | OK, code 0 |
| `jarsigner -verify` | « jar verified », 1 signataire, certificat de test auto-signé, SHA256withRSA 4096 |
| `bundletool dump manifest` | `package="voidframe.apk"`, `versionCode=1001`, `versionName=0.10.0`, `screenOrientation="11"` (paysage utilisateur/capteur), `resizeableActivity="true"`, `configChanges=0x3ff4`, minSdk 24, targetSdk 36, `allowBackup=false` |
| APK universel dérivé (`bundletool build-apks --mode=universal`) | `apksigner verify` : schémas v2 et v3 valides, 1 signataire ; `aapt` : `voidframe.apk`, versionCode 1001, versionName 0.10.0, `arm64-v8a` + `armeabi-v7a` |
| Contenu embarqué (`assetPackInstallTime/assets`) | 133 scripts `.gdc`, 28/28 fichiers `Data` identiques aux sources ; aucun script de test, renderer ni `screen_layout_audit` |
| Cadrage paysage (hors appareil) | Géométrie des zones cliquables (`--verify-ui-geometry`) : 69 contrôles, 0 échec ; cadrage mobile 20:9 (`--verify-screens`) : 398 contrôles, 0 échec |

### APK release universel précédent (package `voidframe.apk`) du 16 décembre 2026

`build/android/GalaxySiege3-0.10.0-release.apk` est l'APK universel dérivé de
l'ancien AAB release avec `bundletool build-apks --mode=universal` et signé
avec la même clé de test locale (alias `galaxysiege`). Il sert à tester
l'installation hors Play Console pour l'ancien package. Le script
`tools/export_android_apk.sh` cible désormais l'AAB Reborn : il vérifie
`galaxysiegereborn.apk` et la signature avec `apksigner` avant d'écrire
`build/android/GalaxySiegeReborn-0.10.0-release.apk` depuis
`build/android/GalaxySiegeReborn-0.10.0-release.aab`. L'APK universel Reborn
(`build/android/GalaxySiegeReborn-0.10.0-release.apk`, 256 978 677 o, SHA-256
`d9f6803de466f218ef8a2b67d2aeb9d0832e32cffb84b04e7808d811e4bcc94f`) a été
dérivé le 18 décembre 2026 et contrôlé (`aapt`, `apksigner`, `zipalign`).

| Contrôle | Résultat sur `GalaxySiege3-0.10.0-release.apk` |
| --- | --- |
| `aapt dump badging` | `package: name='voidframe.apk'`, `versionCode='1001'`, `versionName='0.10.0'`, minSdk 24, targetSdk 36, `native-code: 'arm64-v8a' 'armeabi-v7a'` |
| `apksigner verify --verbose --print-certs` | schémas v2 et v3 valides, 1 signataire ; certificat SHA-256 `8a0ea4e914b215e7931da0d4c5bc0534bf934589b7d551f9382e8163b61aa64a`, identique à la clé de l'AAB release ; v1, v3.1 et v4 absents |
| `zipalign -c 4` | alignement OK |
| Contenu embarqué | 133 scripts `.gdc`, 28/28 fichiers `Data` identiques aux sources, aucun script de test, renderer ni `screen_layout_audit` |
| Installation sur appareil | non exécutée : aucun appareil ou émulateur connecté |

Les anciens rapports `ANDROID.md` citaient un APK release de 165 013 263 o, un
APK debug de 178 207 956 o et un AAB de 68 482 592 o : ces fichiers ne sont
pas présents dans `build/android/` au 18 décembre 2026 et ces chiffres ne
doivent pas servir de référence.

## 3. Tests d'exécution : absents

| Test demandé | État | Preuve du blocage |
| --- | --- | --- |
| Installation de l'APK | **non exécuté** | `adb devices` : liste vide |
| Appareil physique | **non exécuté** | aucun téléphone connecté |
| Émulateur | **non exécuté** | aucun émulateur installé/utilisable |
| Virtualisation | **indisponible** | `Win32_ComputerSystem.HypervisorPresent = False` |
| Plusieurs tailles d'écran | **non exécuté** | aucun appareil |
| Commandes tactiles | **non exécuté** | aucun appareil |
| Format paysage réel | **non exécuté** | orientation seulement dans le manifeste |
| Interruptions / arrière-plan | **non exécuté** | aucun appareil |
| Reprise après kill | **non exécuté** | aucun appareil |
| Pause / reprise | **non exécuté** | aucun appareil |
| Mémoire, chauffe, performances | **non exécuté** | aucun appareil, aucun profiler |
| Zones sûres du hangar (encoche, coins arrondis) | **non exécuté** | aucun appareil ; 11 contrôles simulés dans `--verify-hangar-ui` |

### Pleine largeur sur mobile

`StageLayout.apply()` lit `OS.has_feature("mobile")` : sur Android et iOS,
l'étirement horizontal est autorisé jusqu'à 60 % pour remplir toute la largeur
des écrans 20:9 et 21:9 pour les écrans qui gardent ce cadrage. Le hangar,
l'écran de jeu (campagne et Faille) et le portail Faille passent par
`StageLayout.fit_extended()` : sur 20:9, l'échelle reste uniforme et la
largeur logique s'étend (1067 × 480) au lieu d'étirer l'image de 30 % ; le
cadre de jeu 820 × 480 reste centré, le décor déborde dans les marges et le
HUD s'ancre aux bords réels du stage. Sur bureau, la limite reste 8 % et
l'ultra-large étend aussi la largeur logique sans étirement. Le cadrage
mobile est contrôlé en headless par `--verify-screens` (683 contrôles, dont
« mobile 20:9 remplit toute la largeur » et « mobile 20:9 étend la largeur
logique sans étirer »), `--verify-game` (1189) et `--verify-farm` (192) ;
aucun appareil n'a permis de le voir en conditions réelles.

### Zones sûres Android du hangar

En paysage, `HangarScreen` lit `DisplayServer.get_display_safe_area()` pour
replier l'overlay (HUD, grille, vaisseau) dans la zone non masquée par
l'encoche et les découpes ; le fond et le décor restent plein écran. Godot 4.7
ne rapporte pas les coins arrondis : une garde latérale de 6 % du petit côté
les protège quand le stage occupe toute la hauteur. Bureau, headless et
tablette 4:3 (stage en bandes) gardent leur cadrage. La géométrie avec
encoches et garde simulées est contrôlée en headless, dont 11 contrôles dans
`--verify-hangar-ui` (456 contrôles) ; aucun appareil n'a permis de vérifier le
placement réel.

### Zones sûres Android des autres écrans

`SafeAreaScreen` replie l'overlay interactif dans la zone sûre et recopie la
transformation sur la vue de base ; quand l'overlay est replié, une copie
`SceneView` en mode `background_only` remplit les bandes latérales avec la
couleur de fond et les calques plein stage de la scène. Les tests 20:9, 21:9 et
zone sûre simulée couvrent tous les écrans routés (`--verify-screens`, 683
contrôles), dont un glissement tactile d'un module de l'inventaire cadré vers
VENDRE avec encoche en 20:9 (HUD large) et en 16:9 (HUD compact, overlay
réduit et centré) ; aucun appareil n'a permis de vérifier le placement réel.
Depuis le 19 décembre 2026, les tests couvrent aussi le format 21:9
(2520 × 1080, largeur logique 1120, échelle 2,25) sur les écrans hors partie,
la zone sûre simulée avec encoche, la partie, le portail Faille et le hangar
(`--verify-screens` 683, `--verify-game` 1189, `--verify-farm` 192,
`--verify-hangar-ui` 456).

`adb devices` (platform-tools) répond « List of devices attached » sans aucune
ligne le 15 décembre 2026. Le SDK contient `adb` et build-tools 36.1.0, mais
l'hyperviseur Windows est désactivé et aucun contournement d'émulation n'a été
tenté.

### Droits et dépôt public (21 décembre 2026)

Le dépôt distant est public et les ressources héritées restent exposées :
`assets/` contient encore 822 fichiers hérités de Galaxy Siege 3 (463 PNG
décompilés, 359 PNG HD ; 1 193 fichiers au total, 185,4 Mio) embarqués dans
chaque APK/AAB (les 53 PNG de boutons HD et leur manifeste sont des créations
originales depuis le 23 décembre 2026 ; 15 PNG de tuiles/décors et 3 planètes HD
reclassées depuis le 22 décembre 2026), les 13 JSON `Data/` ont été
reformulés dans le schéma projet (0 dérivé listé), et
l'historique Git conserve aussi les copies locales d'étude `apk-work/`,
`apk2-work/` et `space-arena-assets/` (non suivies depuis le 22 décembre 2026).
Les exclusions des presets empêchent ces trois dossiers d'étude d'entrer dans
un nouvel export, mais **aucun build actuel n'est distribuable** sans
autorisation écrite ou remplacement complet des assets restants et
réécriture de l'historique (voir `docs/COMMERCIAL_READINESS.md`). L'AAB release Reborn a été réexporté le 21 décembre 2026
en code 1009 avec le kit lance-roquettes complet, la migration du dossier
`user://`, le libellé « Galaxy Siege: Reborn » et les correctifs d'audit du 21 décembre ; `GalaxySiege3.exe`, l'APK
universel Reborn (code 1005), l'ancien AAB `voidframe` et les APK/AAB du
1er décembre restent antérieurs : ne pas les republier et les réexporter
localement pour un test privé.

## 4. Ce que les tests statiques ne prouvent pas

- le rendu OpenGL ES réel sur un GPU mobile ;
- la mise à l'échelle et la lisibilité sur un écran de téléphone ;
- les événements tactiles réels et le multitouch ;
- le bouton Retour Android ;
- les notifications de pause/reprise ;
- la mort du processus en arrière-plan et la restauration exacte du profil ;
- les performances, la mémoire, la chauffe et la batterie ;
- le comportement de l'installation de l'APK de test sur Android 15/16 ;
- le placement réel du HUD autour de l'encoche et des coins arrondis ;
- l'exécution réelle de l'écran de chargement vidéo (Theora) et du splash Godot
  désactivé, embarqués dans l'AAB release Reborn du 21 décembre 2026
  (versionCode 1009 ; la vidéo n'est plus dans les sources depuis le
  21 décembre 2026), n'a pas été vérifiée sur appareil.

La logique de sauvegarde Android est testée sous Windows via Godot, mais son
exécution dans le wrapper Android n'est pas prouvée. L'APK et l'AAB du
1er décembre contiennent encore les scripts de test ; l'AAB release
`GalaxySiegeReborn-0.10.0-release.aab` (nouvelle fiche, package
`galaxysiegereborn.apk`), l'ancien AAB release `GalaxySiege3-0.10.0-release.aab`
et l'APK universel `GalaxySiege3-0.10.0-release.apk` n'en contiennent plus,
mais n'ont pas été installés sur un appareil.

## 5. Conclusion Android

**Version Android : non vérifiée en exécution.** L'APK et l'AAB du
1er décembre 2026 sont signés avec une clé de test et cohérents statiquement.
L'AAB release `GalaxySiegeReborn-0.10.0-release.aab` du 21 décembre 2026
(package `galaxysiegereborn.apk`, nom affiché `Galaxy Siege: Reborn`,
versionCode 1009, 159 132 753 o, SHA-256
`af0e167231b63bdb7b9b04fcb4306977b2b4058e45471b8b3de9f71c6999cdca`), destiné
à la nouvelle fiche Google Play, est signé avec la
clé de test locale, sans scripts de test, sans `skills-lock.json` ni
`Data/render_screens.json`, et contrôlé
statiquement ; il inclut le rapport de combat détaillé, les objectifs
secondaires et le bonus de performance, les records personnels et de carrière,
les panneaux de fin à 6 lignes, l'écran records enrichi, la polyphonie audio,
l'export/import de sauvegarde, le cadrage 21:9, l'écran de chargement (titre en
fondu ; la vidéo `loading.ogv` était encore embarquée dans cet AAB du
21 décembre, retirée des sources le 21 décembre 2026), les boîtiers de roquette 2 à 10 simplifiés en pinces à
liseré, le tutoriel multilingue EN/FR/RU, les correctifs du parcours utilisateur,
le retrait du bouton « Plus de jeux » et du code mort RetroUI/demo, les effets
du kit de tourelles 60/61/62, la tuile HD `GA_cell` sans lettre H, l'atelier
des modules à 20 niveaux visibles, le kit lance-roquettes complet, la migration
du dossier `user://` et les correctifs d'audit du 21 décembre ; l'ancien AAB
release
`GalaxySiege3-0.10.0-release.aab` et l'APK universel
`GalaxySiege3-0.10.0-release.apk` (package `voidframe.apk`) restent présents
comme artefacts de la passe précédente. Aucun appareil n'a permis de tester
l'installation, le tactile, l'orientation, la pause, la reprise, la mémoire, la
chauffe ou la stabilité.

Pour poursuivre, il faut connecter un appareil Android réel et, pour une vraie
release Google Play, fournir le keystore de production (la clé de test actuelle
ne remplace pas l'ancienne clé perdue), puis exécuter : installation propre,
lancement, paysage, tactile, pause/reprise, fermeture forcée, corruption `.bak`,
rotations et mesure mémoire/performances.
