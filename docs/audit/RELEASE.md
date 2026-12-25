# Versions finales compilées

> **Droits :** ces builds embarquent des ressources extraites de l'APK
> commercial Galaxy Siege 3 (MyPlayYard), ainsi que les feuilles VFX CC0 et la
> police Days One (OFL). Ils sont réservés à un usage privé. Ne pas les publier
> sur Google Play ou ailleurs sans autorisation écrite des ayants droit. Voir
> [`../../THIRD_PARTY_NOTICES.md`](../../THIRD_PARTY_NOTICES.md). Les presets
> d'export incluent désormais les notices ; les binaires antérieurs au
> 16 décembre 2026 ne les embarquent pas encore.

> **Passe du 19 décembre 2026 (AAB Android réexporté, aucun nouvel exe Windows)** :
> l'AAB release Reborn `build/android/GalaxySiegeReborn-0.10.0-release.aab` a été
> réexporté le 19 décembre 2026 avec le rapport de combat détaillé, les objectifs
> secondaires et le bonus de performance, les records personnels et de carrière,
> l'écran records enrichi, la polyphonie audio 16 voix / 3 par identifiant,
> l'export/import de sauvegarde, les boutons Exporter/Importer des réglages
> (329 clés UI dans l'AAB du 19 décembre, depuis remplacé ; 386 dans les
> sources courantes et dans l'AAB réexporté le 21 décembre 2026), le cadrage 21:9 et les exclusions `apk2-work/*` et
> `space-arena-assets/*` ; les rôles d'ennemis renforcés et le boss à trois
> paliers (télégraphes, vulnérabilité, récompense adaptée) sont dans les
> sources courantes ; l'APK universel Reborn (code 1005) et les autres
> artefacts Android restent antérieurs ; l'exe Windows a été réexporté le
> 20 décembre 2026.
> L'historique économique (schéma v6, 386 clés UI), le supplément tardif et le
> rééquilibrage (paliers cosmétiques 3 800 cristaux, `roll_award` corrigé) sont
> dans les sources courantes après cet export ; ils sont embarqués dans l'AAB
> réexporté le 21 décembre 2026 (voir ci-dessous) et dans l'exe Windows du
> 20 décembre 2026.
> Total des suites : 15 suites, **5 039 contrôles**, 0 échec.

> **Passe du 23 décembre 2026 (correctifs sources, aucun nouvel exe ni AAB)** :
> écritures atomiques de l'état UX, de la langue et des réglages audio via
> `App.write_text_atomic` (`.tmp` puis `.bak`, remise en place en cas d'échec),
> pause de la musique et des effets sur `NOTIFICATION_APPLICATION_PAUSED` /
> `RESUMED`, tests associés (`--verify-screens` 683, `--verify-audio` 130),
> `README.md`, alignement documentaire et workflow GitHub Actions. La vidéo
> commerciale `assets/video/loading.ogv` a été retirée des sources le
> 21 décembre 2026 et le code du lecteur vidéo le 23 décembre 2026 : les
> sources courantes affichent le titre en fondu pendant 2 s puis ouvrent le
> menu ; l'exe du 20 décembre 2026 et l'AAB Reborn 1009 du
> 21 décembre 2026 l'embarquent encore et restent des artefacts historiques
> à ne pas republier. Les 15 suites passent avec **5 099 contrôles**, 0 échec.
> Aucun test Android réel n'a été exécuté.

> **Passe du 25 décembre 2026 (AAB et APK Android réexportés, code 1011)** : l'AAB release Reborn
> `build/android/GalaxySiegeReborn-0.10.1-release.aab` a été exporté le
> 25 décembre 2026 en versionCode 1011 (versionName 0.10.1, 151 243 202 o, SHA-256
> `35d03f1e0e4a0cf4d9df890c9a10b013a9bd13bdfedf938f6ef5dbe28b2b2f1f`) et l'APK
> universel `build/android/GalaxySiegeReborn-0.10.1-release.apk` (300 696 905 o,
> SHA-256 `9a4286d7072f7eefb3c6867c0d871f1c781eb17242417fc0471fd7f0b49ef780`) en
> est dérivé par `tools/export_android_apk.sh` (package `galaxysiegereborn.apk`,
> apksigner OK). Les 15 suites passent avec **5 099 contrôles**, 0 échec. Aucun
> test Android réel n'a été exécuté.

> **Passe du 21 décembre 2026 (AAB Android réexporté, code 1009)** : l'AAB release Reborn
> `build/android/GalaxySiegeReborn-0.10.0-release.aab` a été réexporté le
> 21 décembre 2026 en versionCode 1009 (159 132 753 o, SHA-256
> `af0e167231b63bdb7b9b04fcb4306977b2b4058e45471b8b3de9f71c6999cdca`), signé
> avec la clé de test locale, contrôles statiques OK ; il remplace l'export
> 1008 et ajoute le kit lance-roquettes complet (20 roquettes, 20 boîtiers,
> flamme plasma), la migration du dossier `user://` depuis « Galaxy Siege 3 »,
> le libellé « Galaxy Siege: Reborn » et les correctifs d'audit du 21 décembre
> (projectile CABIN_2, reprise de récompense, minuterie Faille, noms localisés,
> tutoriel hors arbre). L'exe Windows reste celui du 20 décembre 2026. Les
> 15 suites passent avec **5 054 contrôles**, 0 échec. Aucun test Android réel
> n'a été exécuté.

> **Passe du 20 décembre 2026 (exe Windows réexporté, sources courantes)** :
> correctifs ciblés P2/P3 (winroom et atelier 20:9, validation de sauvegarde
> renforcée, `RÉSIST.` limité à la coque, cible du tutoriel hangar étape 1 sur
> le stock, ordre de dessin des ennemis, cibles tactiles ≥32 px logiques,
> ducking modal, captures ennemies `spy`/`shield-rays`/`boss-destruction`,
> documentation et plafond `ENEMY_CAP = 130`), refonte complète de l'écran de
> fin de mission (statistiques réelles, récompenses animées, cartes complètes
> et confirmation unique, 386 clés UI), parité `docs/ship-parity.json` et
> simulation/overrides régénérés (60 overrides, plancher ×0,30, D max 35,21 →
> 5,33). Les 15 suites passent au 20 décembre 2026 avec **5 039 contrôles**,
> 0 échec. Le build Windows `GalaxySiege3.exe` a été réexporté le 20 décembre
> 2026 avec ces correctifs ; l'AAB release Reborn a été réexporté le
> 21 décembre 2026.

> Les chemins `build/...` désignent des productions locales non versionnées ;
> `build/` est ignoré par Git et peut être absent d'un checkout propre. Les
> tailles et hashes documentent les passes de build, pas le contenu du dépôt.

## Build courant du 20 décembre 2026 — release Windows propre

Réexporté depuis l'arbre courant le 20 décembre 2026 avec Godot
4.7.2.stable.official.ed1daf0bf, preset **`Windows Desktop Release`**
(`[preset.3]`, PCK embarqué, options Windows complètes, exclusions des tests
et outils de développement). Il embarque les correctifs du 16 au 20 décembre
2026 : latence, joystick tactile libre, menu de pause, rapport de combat,
records, écran de chargement vidéo, châssis régénérés, 386 clés UI et refonte
complète de l'écran de fin de mission :

| Fichier | Taille | SHA-256 |
| --- | ---: | --- |
| `GalaxySiege3.exe` (racine du projet) | 214 417 168 o | `91415dd37a9be330b0e987e4f741fae3a85f27cfa7756f8f73f2a58e5ba94ecc` |

- **PCK embarqué** : 105 176 324 o, 3 244 entrées ; contrôle de la table PCK :
  **0** script de test (`*_tests.gd`), **0** `level_audit`, renderer, scène de rendu/démo, batch ou banc de dev. Les tests restent disponibles uniquement via les presets de
  développement (`Windows Desktop` vers `build/windows/GalaxySiege3.exe`).
- **Signature** : `Get-AuthenticodeSignature` → `NotSigned` (aucun certificat de
  production fourni ; `codesign/enable=false`). `FileVersion` et
  `ProductVersion` : `0.10.0.0`. Le hash SHA-256 ci-dessus est vérifié par
  `tools/check_docs.py` quand le fichier est présent.
- **Contrôles après export, sur `GalaxySiege3.exe`** :
  - `--version` → `4.7.2.stable.official.ed1daf0bf`, code 0 ;
  - `--headless -- --verify-data` → code 0, `DATA_REPORT ok=true`, 12 JSON,
    0 référence non résolue ;
  - `--headless --quit-after 30` → code 0, données chargées, aucune erreur de
    script et aucune instance ObjectDB signalée sur ce lancement (les passes
    antérieures signalaient 2 instances ObjectDB et 1 ressource en fin de
    lancement normal, sans incidence sur les tests).
- **Contrôles en éditeur** : `tools/verify_all.sh` et toutes les suites
  rejouées le 20 décembre 2026 donnent **15 suites, 5 039 contrôles, 0 échec**
  (dont `--verify-enemies` à 903 et `--verify-game` à 1184 ; compteurs courants
  par suite dans [`TECHNICAL.md`](../TECHNICAL.md) §4) ; phase 3 comprise
  (rôles renforcés, 3 paliers du boss, télégraphes, vulnérabilité, récompense
  adaptée) ;
  `--audit-levels` **128/128** (2 048 contrôles) ; comparaison visuelle stricte
  **11/11** (`ok`/`rawOk`, 10 écarts connus bornés dont les coins vifs sur
  hangar, carte, trophées, atelier et menu principal, le panneau boutique rétréci, VENDRE
  décalé et le bouton restaurer masqué, le bouton langue FR encadré, les boutons inertes
  masqués et le retour encadré dans records, le HUD `level1`, et les planètes de fond
  `Space_p1/p2/p3` régénérées par IA le 20 décembre 2026 dans les décors de carte,
  trophées, boutique, réglages, atelier et jeu ; `winroom` reste sous les seuils,
  métriques recalculées par `tools/check_visual_guard.py`) ;
  `python tools/check_docs.py` et
  `python tools/check_counters.py` passent.
- **Écran de chargement** : la vidéo `assets/video/loading.ogv` a été retirée
  des sources le 21 décembre 2026 (asset commercial, comme `172_Days.ttf`).
  Le code du lecteur vidéo (lecteur, flux, fondu audio, signal `finished`) a
  été retiré le 23 décembre 2026. Les sources courantes affichent le titre en
  fondu pendant 2 s, puis ouvrent le menu automatiquement ; un clic, une
  touche ou Retour Android peut passer plus tôt après 0,35 s
  (`--verify-screens` à 683 contrôles). La vidéo reste
  embarquée dans le `GalaxySiege3.exe` réexporté le 20 décembre 2026 et dans
  l'AAB release Reborn réexporté le 21 décembre 2026 (versionCode 1009) : ces
  artefacts sont antérieurs au retrait et restent historiques. Un nouvel
  export ne contient plus la vidéo ; l'APK universel Reborn présent (code
  1005, 18 décembre 2026) la contenait déjà.
- **Châssis de modules régénérés** : les sources `base.png`, `baseniveau2.png`
  à `baseniveau10.png` et `basealien.png` sont régénérées le 18 décembre 2026
  par `tools/build_module_bases.py` (1040×1000 à coins vifs pour les châssis,
  1024×1024 pour la coque alien ; `base.png` est désormais réduit à 156×150
  avec mipmaps comme les niveaux 2 à 10). Elles sont dans les rendus, les
  captures du dépôt et l'AAB release Reborn réexporté le 21 décembre 2026
  (versionCode 1009) et dans `GalaxySiege3.exe` réexporté le 20 décembre 2026.
- **Atelier des modules aligné sur le niveau du vaisseau** : le châssis de
  chaque module suit désormais `ShipState.ship_level` (profil sauvegardé,
  niveau 1 sans profil et en rendu), comme le hangar et la partie ; le
  sous-titre nomme la case `GA_cell` et la fiche affiche « Châssis : niveau du
  vaisseau (NIV. N) ». `--verify-modules` passe à 51 contrôles ; rendus
  `docs/renders/modules` et `docs/renders/screens/modules.png` régénérés.
- **Vue complète de l'atelier des modules (20 décembre 2026)** : `ModuleLab`
  ajuste la grille à la fenêtre pour que les 20 niveaux et les 20 types
  tiennent ensemble à l'écran sans défilement ; le rendu 2000 × 1700 montre
  les 347 modules à l'échelle 1:1, colonnes N11 à N20 comprises.
  `--verify-modules` passe à 59 contrôles ; `docs/renders/modules`, les aperçus
  carburant et `docs/renders/screens/modules.png` sont régénérés. L'anomalie
  ANO-R41 est résolue.
- **Android** : l'APK et l'AAB historiques de `build/android/` datent du
  1er décembre 2026 et n'ont pas été modifiés ; un nouvel AAB release
  `build/android/GalaxySiege3-0.10.0-release.aab` (204 013 934 o, SHA-256
  `261156ccf31e94e77e11c44bec5479801de6072f01ed6b547d10942a9c252efd`, package `voidframe.apk`) a été
  exporté le 15 décembre 2026, puis réexporté le 16 décembre 2026 avec les
  correctifs courants (joystick tactile libre, latences, menu de pause, zones
  sûres du hangar et compteur de cristaux de la boutique) et le code de version
  1001 (`1000` était déjà utilisé sur Google Play), avec une nouvelle
  clé de test locale hors dépôt, contrôlé statiquement
  (`bundletool validate`, `jarsigner`, `apksigner` sur l'APK universel dérivé)
  et sans scripts de test. Un APK universel release
  `build/android/GalaxySiege3-0.10.0-release.apk` (304 237 280 o, SHA-256
  `8e35680ba5858e2dbbb7cd13dbd8ded4eb9401b19d364fc5360bac412789c166`, package `voidframe.apk`)
  est dérivé de cet AAB avec `bundletool build-apks --mode=universal` et signé
  avec la même clé de test locale, pour tester l'installation hors Play Console ;
  il est contrôlé statiquement (`aapt`, `apksigner`, `zipalign`) et n'a pas été
  installé sur appareil. Pour la nouvelle fiche Google Play, un AAB release
  distinct `build/android/GalaxySiegeReborn-0.10.0-release.aab` (159 132 753 o,
  SHA-256
  `af0e167231b63bdb7b9b04fcb4306977b2b4058e45471b8b3de9f71c6999cdca`, package
  `galaxysiegereborn.apk`, nom affiché `Galaxy Siege: Reborn`) est réexporté le
  21 décembre 2026 avec la même clé de test locale et le code de version 1009
  (`1000` et `1001` étaient déjà utilisés sur Google Play ; `1002` à `1008`
  ont servi aux exports précédents) ;
  il inclut le rapport de combat détaillé, les objectifs secondaires et le
  bonus de performance, les records personnels et de carrière persistants,
  les panneaux de fin victoire/défaite à 6 lignes, l'écran records enrichi,
  la polyphonie audio, l'export/import de sauvegarde, le cadrage 21:9, les
  correctifs des écrans mobiles du 18 décembre 2026 (Scores, Boutique,
  Trophées, Menu, Réglages, bandes latérales de zone sûre, inventaire de la
  boutique agrandi à 24 cases avec flèches et aide, grille boutique à
  6 colonnes en 20:9), l'écran de chargement vidéo avec son délai de secours
  (`loading.ogv`, splash Godot désactivé), les boîtiers de roquette 2 à 10
  simplifiés en pinces à liseré, le rendu du terrain, les châssis de modules
  régénérés, le tutoriel multilingue EN/FR/RU, les correctifs du parcours
  utilisateur, le retrait du bouton « Plus de jeux » et du code mort
  RetroUI/demo, les effets du kit de tourelles 60/61/62, la tuile HD `GA_cell`
  sans lettre H, l'atelier des modules à 20 niveaux visibles, le kit
  lance-roquettes complet (20 roquettes, 20 boîtiers, flamme plasma), la
  migration du dossier `user://` depuis « Galaxy Siege 3 » et les correctifs
  d'audit du 21 décembre ; il est contrôlé
  statiquement (`bundletool validate`, `jarsigner -verify`, manifeste), avec
  151 scripts `.gdc` et 28/29 fichiers `Data` identiques aux sources, sans
  scripts de test, sans `skills-lock.json` ni `Data/render_screens.json` ; le
  pack `VFX Free Pack/*` reste exclu du preset release et de l'AAB (son contenu
  source a été retiré du dépôt le 25 décembre 2026, seul le README reste) ; aucun APK
  debug n'est présent ; voir [`ANDROID.md`](ANDROID.md). L'APK universel
  `build/android/GalaxySiegeReborn-0.10.0-release.apk` (256 978 677 o, SHA-256
  `d9f6803de466f218ef8a2b67d2aeb9d0832e32cffb84b04e7808d811e4bcc94f`, package
  `galaxysiegereborn.apk`) reste celui dérivé de l'AAB précédent (code 1005) ;
  il n'a pas été régénéré pour le code 1009. Il est signé avec la même clé de
  test locale et contrôlé statiquement (`aapt`, `apksigner`, `zipalign`) ; il
  n'a pas été installé sur appareil. Aucun test Android réel n'a été exécuté.

---

## Historique des builds (archives)

Les sections ci-dessous documentent des passes antérieures ; elles ne
décrivent pas le binaire courant du 20 décembre 2026.

> Les chemins `build/...` désignent des productions locales non versionnées ;
> `build/` est ignoré par Git et peut être absent d'un checkout propre. Les
> tailles et hashes documentent les passes de build, pas le contenu du dépôt.

## Build du 6 décembre 2026 — châssis de module par niveau

Réexporté depuis l'arbre courant (HEAD `77ffe19c` + correctifs locaux non commités : `TerrainGenerator`, châssis de module par niveau) avec les modifications locales (fond d'accueil,
hangar, vaisseau, jeu, bouton AMÉLIORER, tourelles Riffle `riffle1.png` à
`riffle5.png` et châssis `baseniveau2.png` à `baseniveau10.png`), Godot 4.7.2.stable.official.ed1daf0bf, preset Windows Desktop :

| Fichier | Taille | SHA-256 |
| --- | ---: | --- |
| `GalaxySiege3.exe` (racine du projet) | 132 867 072 o | `d365a9339288da911e664e6dce24f8aa69d4d74ef8924ac300737f6e158bbfdb` |

Build réexporté après l'intégration des châssis par niveau : le niveau 1 conserve `base.png`, les châssis 44 des modules de niveau 2 à 10 utilisent `baseniveauN.png` (les cabines 0–3, la coque alien 55 et les modules à bouton 55–57 gardent leur art), réduits à 156×150 (3× l'empreinte 52×50) au chargement avec mipmaps ; le hangar les ramène à 52×50 et l'atelier des modules les affiche à 3×. Les modules fabriqués (type 50), qui montent au niveau 37, gardent le châssis du niveau 10. Le build précédent 132 858 688 o / `8f970db…` est remplacé.

> **Après ce build (historique)** : la coque alien 55 a été remplacée dans les
> sources par `assets/sprites/basealien.png` (réduite à 159×159 avec mipmaps,
> dessinée à 53×53). Le binaire cassé de 126 784 632 o (hash
> `93d9e371f70cb0f2af0f0bfef23ffb6b7250b956ddd0f466c32250a35328b131`,
> `reward_recovery_tests.gd` non compilable) a été remplacé à la racine par le
> build courant du 20 décembre 2026 décrit ci-dessus.

Contrôles de cette passe : `--verify-game` **528/528**, code 0, et
`--verify-hangar-ui` **274/274**, code 0, dans l'éditeur et sur le binaire
`GalaxySiege3.exe` de la racine. Le châssis niveau 10 est bien chargé
(`baseniveau10.png`, 970×970 réduit à 156×150 avec mipmaps ; taille des sources de l'époque, régénérées à 1040×1000 le 18 décembre 2026) ; les neuf châssis 2 à 10 sont contrôlés à l'échelle 3× (conformité à leur source vérifiée dans l'éditeur), et le niveau 37 est ramené au châssis 10. Le contrôle des châssis a été renforcé après l'export (comparaison des neuf textures chargées à leur source réduite, module type 50 niveau 37 passé par `module_layers`) : il passe dans l'éditeur, 528/528, comme la variante précédente sur le binaire.
Les logs sont dans `build/logs/export-windows-base10-cache-20261206-203035.log`,
`build/logs/hangar-exe-base10-cache-20261206-203126.log`,
`build/logs/game-exe-base10-cache-20261206-203126.log` et
`build/logs/modules-exe-base10-cache-20261206-203126.log`. Le rendu de contrôle
niveau 10 est dans `build/renders/base10-fuel/` (non versionné).

## Build précédent du 6 décembre 2026 — fond d'accueil (remplacé)

Ce build a été remplacé sur place par celui ci-dessus.
Reconstruit depuis `3aa6f704` avec les modifications locales (fond d'accueil
`assets/sprites/fonddujeu.png` obligatoire, repli vers `BG_mainMenu` retiré) et
les modifications préexistantes de l'arbre (vaisseau, hangar, jeu), incluses
dans le binaire,
Godot 4.7.2.stable.official.ed1daf0bf, preset Windows Desktop :

| Fichier | Taille | SHA-256 |
| --- | ---: | --- |
| `build/windows/GalaxySiege3.exe` | 126 123 328 o | `129c19b33d02265d8a340b73023b5b25a271e9425caa727f221f1687c31601af` |

Contrôles de cette passe : `--verify-screens` **42/42**, code 0, dans l'éditeur
et dans le binaire exporté, sans instance ObjectDB à la sortie. La capture
`--main-menu` du binaire montre le fond fourni en couverture plein écran
derrière le logo et les boutons en 1280 × 720, 1920 × 1080, 1536 × 960 et 1920 × 1111. Les autres suites n'ont pas été rejouées ; le menu n'y participe pas.

## Build de maintenance du 5 décembre 2026

Le build de maintenance a été reconstruit après la fusion de la recharge des
modules craftés et de la tourelle LASER HD, depuis la branche
`freebuff/obtenir-un-ex-cutable-pour-jouer-sur-pc` avec les corrections de
grappins du commit `39a55d3e`. L'exécutable Windows a été reconstruit avec Godot
4.7.2.stable.official.ed1daf0bf :

| Fichier | Taille | SHA-256 |
| --- | ---: | --- |
| `build/windows/GalaxySiege3.exe` | 125 478 616 o | `310684e92fcc20da1b065c7b129f7cffbd7b4c542391895c5d707e697e72674a` |

Ce build inclut les corrections de grappins et le checkup du commit
`39a55d3e`, sur `origin/main` `6c414323`. Contrôles de la passe du
5 décembre 2026 : **2 639 / 2 639** sur les 13 suites, **128/128 niveaux**
(1 408 contrôles), export
Windows code 0. Sur le binaire packagé : `--version` répond 4.7.2,
`--verify-data` charge 12 JSON (0 référence non résolue) et
`--verify-screens` passe **32/32**, code 0.
Les métadonnées locales sont dans `build/BUILD-INFO.txt` et
`build/SHA256SUMS.txt`. Le parcours visuel menu → hangar du binaire n'a pas
été rejoué dans cette passe ; il reste couvert par `--verify-screens` et les
captures antérieures.

Dans une passe Android distincte du 5 décembre 2026 (archive ; ces trois
fichiers ne sont plus présents dans `build/android/` au 16 décembre 2026), un
APK release, un APK debug et un AAB signé avaient été produits :

| Fichier | Taille | SHA-256 |
| --- | ---: | --- |
| `build/android/GalaxySiege3-0.10.0.apk` | 165 013 263 o | `842be5821458010fe5cb334151c8c382a423d472516bf42e2b55294aceef42cb` |
| `build/android/GalaxySiege3-0.10.0-debug.apk` | 178 207 956 o | `c2579693f0ac05952a96b76fab8f7dfe0e41c1c4a09bc1974131aeabdeaeda86` |
| `build/android/GalaxySiege3-0.10.0.aab` | 68 482 592 o | `49024630774f4dcb0011036afaf758726508cb064c3145ed5b0e61997b3992e4` |

Le tableau ci-dessous décrit le build historique du 1er décembre 2026.

## 1. Artefacts

Build historique : **0.10.0-step10** — compilé le 1er décembre 2026 avec
Godot 4.7.2.stable.official.ed1daf0bf.

| Plateforme | Fichier | Taille | SHA-256 |
| --- | --- | ---: | --- |
| Windows x86_64 (artefact historique, remplacé sur place) | `build/windows/GalaxySiege3.exe` | 120 953 976 o | `79b7905b517ba05848b88580f851d333ade426652337aa115e1c0e464c232964` |
| Android APK (présent localement, daté du 1er décembre 2026) | `build/android/GalaxySiege3-0.10.0.apk` | 161 775 388 o | `ad56fee1caf8a7eea4ef1780ac9b9ff16c550d9acabb6f72966c22b831e73b1e` |
| Android AAB (présent localement, daté du 1er décembre 2026) | `build/android/GalaxySiege3-0.10.0.aab` | 64 030 157 o | `faa42be14f5a3ed406e6de83eb95e485dfe034ff8c06617e02260d64aac9d86d` |

Les sources du 1er décembre 2026 correspondaient aux artefacts historiques listés ci-dessus. L'exe Windows
a été remplacé depuis par le build courant du 20 décembre 2026 décrit au début
de ce document. Dans `build/android/`, les fichiers présents au 21 décembre
2026 sont l'APK et l'AAB du 1er décembre listés ci-dessus, l'AAB release et
l'APK universel release du 16 décembre 2026 (package `voidframe.apk`), ainsi
que l'AAB release `GalaxySiegeReborn-0.10.0-release.aab` du 21 décembre 2026
(package `galaxysiegereborn.apk`, nouvelle fiche Google Play), avec les
correctifs courants (rapport de combat, records, joystick tactile libre,
latences, menu de pause, zones sûres du hangar, compteur de cristaux de la
boutique, rendu du terrain, tutoriel multilingue EN/FR/RU, correctifs du
parcours utilisateur, effets du kit de tourelles 60/61/62, tuile HD `GA_cell`
sans lettre H et atelier des modules à 20 niveaux visibles) ; les
fichiers Android de la passe du 5 décembre (APK 165 013 263 o, APK debug
178 207 956 o, AAB 68 482 592 o) ne sont plus conservés. `build/` n'est pas
versionné ; le build courant et son hash sont dans le premier tableau de ce
document, et l'état Android présent est détaillé dans [`ANDROID.md`](ANDROID.md).

## 2. Métadonnées

### Windows

- `FileVersion` : `0.10.0.0`
- `ProductVersion` : `0.10.0.0`
- Société : `MyPlayYard`
- Produit : `Galaxy Siege 3`
- Architecture : x86_64
- Signature de code : **aucune**

### Android

- package : `galaxysiegereborn.apk` (AAB release Reborn du 21 décembre 2026, nom
  affiché `Galaxy Siege: Reborn`, nouvelle fiche Google Play ; ancien AAB et APK
  universel release du 16 décembre 2026 : `voidframe.apk` ; APK historique du
  1er décembre : `com.myplayyard.gs3.reconstruction`)
- `versionCode` : `1009` (`1000` et `1001` étaient déjà utilisés sur Google Play ; `1002` à `1008` ont servi aux exports précédents)
- `versionName` : `0.10.0`
- minSdk 24, targetSdk 36, compileSdk 36
- architectures : `arm64-v8a`, `armeabi-v7a`
- orientation : paysage utilisateur (`0xb`)
- `allowBackup=false`
- APK présent (1er décembre 2026) : signature APK Signature Scheme v2 valide,
  1 signataire (vérifié par `apksigner` le 15 décembre 2026) ; pas d'APK debug
- certificat de l'APK présent (clé de test) :
  `CN=Galaxy Siege 3 Reconstruction, OU=Build, O=MyPlayYard, L=Local, ST=Local, C=FR`,
  empreinte SHA-256
  `dc8e639f25d4a91b1c48bd94be5a59339c57f8e4bf4d1036e4e84ad376a41b30`
- AAB release Galaxy Siege Reborn présent (21 décembre 2026) :
  `build/android/GalaxySiegeReborn-0.10.0-release.aab` (159 132 753 o, SHA-256
  `af0e167231b63bdb7b9b04fcb4306977b2b4058e45471b8b3de9f71c6999cdca`, package
  `galaxysiegereborn.apk`, nom affiché `Galaxy Siege: Reborn`), réexporté pour la
  nouvelle fiche Google Play avec le code de version 1009 (`1000` et `1001`
  étaient déjà utilisés sur Google Play ; `1002` à `1008` ont servi aux exports
  précédents), signé avec la clé de test locale hors dépôt, contrôles statiques
  de l'AAB (`bundletool validate`, `jarsigner -verify`, manifeste) OK ;
  rapport de combat détaillé, objectifs secondaires et bonus de performance,
  records personnels et de carrière (sauvegarde v6), panneaux de fin à 6 lignes,
  écran records enrichi, polyphonie audio, export/import de sauvegarde, cadrage
  21:9, écran de chargement vidéo avec délai de secours, boîtiers de roquette
  2 à 10 simplifiés, correctif de rendu du terrain, châssis de modules
  régénérés, tutoriel multilingue EN/FR/RU, correctifs du parcours utilisateur
  et des écrans mobiles du 18 décembre 2026 (Scores, Boutique, Trophées, Menu,
  Réglages, bandes latérales de zone sûre, inventaire de la boutique agrandi à
  24 cases avec flèches et aide, grille boutique à 6 colonnes en 20:9), retrait
  du bouton « Plus de jeux » et du code mort RetroUI/demo, effets du kit de
  tourelles 60/61/62, tuile HD `GA_cell` sans lettre H, atelier des modules à
  20 niveaux visibles, manifeste des tourelles, kit lance-roquettes complet (20
  roquettes, 20 boîtiers, flamme plasma), migration du dossier `user://` depuis
  « Galaxy Siege 3 » et correctifs d'audit du 21 décembre ; l'APK universel
  présent (code 1005) a été contrôlé séparément (`aapt`, `apksigner`,
  `zipalign`) ; 151 scripts `.gdc`, 28/29 fichiers `Data` identiques aux
  sources, sans scripts de test, sans `skills-lock.json` ni
  `Data/render_screens.json` ; non exécuté sur appareil
- AAB release précédent présent (16 décembre 2026) :
  `build/android/GalaxySiege3-0.10.0-release.aab` (204 013 934 o, SHA-256
  `261156ccf31e94e77e11c44bec5479801de6072f01ed6b547d10942a9c252efd`, package
  `voidframe.apk`), réexporté avec les correctifs courants (joystick tactile
  libre, latences, menu de pause, zones sûres du hangar et compteur de
  cristaux de la boutique) et le code de version 1001 (`1000` était déjà
  utilisé sur Google Play), signé avec la clé de test locale hors dépôt,
  contrôles statiques (`bundletool validate`, `jarsigner`, `apksigner` sur
  l'APK universel dérivé) OK, sans scripts de test ; non exécuté sur appareil
- APK release universel présent (16 décembre 2026) :
  `build/android/GalaxySiege3-0.10.0-release.apk` (304 237 280 o, SHA-256
  `8e35680ba5858e2dbbb7cd13dbd8ded4eb9401b19d364fc5360bac412789c166`, package `voidframe.apk`), dérivé de l'AAB release, signature v2 + v3 valide,
  1 signataire ; certificat SHA-256
  `8a0ea4e914b215e7931da0d4c5bc0534bf934589b7d551f9382e8163b61aa64a`, identique
  à la clé de test de l'AAB release
- AAB présent (1er décembre 2026) : non revalidé le 15 décembre 2026
  (`jarsigner` et `bundletool` sont absents de l'environnement), non réexporté,
  non soumis à Google Play
- passe Android du 5 décembre 2026 (archive, fichiers absents du dossier) :
  certificat `777cb3ce08e6590b95586f08c04b99b960be58ab8e0c1d6f93410f2971554eb1`,
  AAB de 68 482 592 o validé à cette date ; ces valeurs ne décrivent pas les
  fichiers présents

Le certificat Android est un **certificat de test**, pas une identité de
production Play Store. L'AAB présent n'a pas été soumis à Google Play.

## 3. Contenu et intégrité

- 804 fichiers `.ctex` dans l'APK présent du 1er décembre 2026 ;
- `assets/Data/levels.json` embarqué dans l'APK présent (3813 o) :
  `2f6faaaac12ac033c82a07a7c8201e97b83fbbcd47b2a8c71e8fe366c6bdec52` ;
  il diffère de la source courante `Data/levels.json` (13 160 o,
  `8515f5b2ec70dcc21fe6feb2a1e7f66652cc304e401c70e7e3775644be0f82f8`) :
  l'APK du 1er décembre n'intègre pas les données ultérieures ;
- aucun `build/validation`, `docs/`, `apk-work/`, `android/`, `tools/`,
  keystore ou `signing.env` détecté dans l'APK ;
- captures Windows versionnées : `docs/audit/captures/step10/` (12 PNG) et
  copies de référence `docs/renders/step10/` (3 captures finales + 2 sources) ;
- les fichiers `build/BUILD-INFO.txt`, `build/SHA256SUMS.txt` et
  `build/README.txt` présents localement décrivent la passe du 21 décembre 2026
  (AAB release Reborn 1009 et artefacts présents) et l'exe Windows réexporté
  le 20 décembre 2026.

> **Archive du 5 décembre 2026.** À cette date, les scripts de test étaient
> préchargés par `main.gd` et restaient compilés dans l'exe et l'APK. Depuis,
> `main.gd` charge les suites à la demande et les presets release Windows/AAB
> les excluent ; le build courant du 20 décembre 2026 n'en contient plus
> (voir section 1 ci-dessus).

## 4. Validation associée

**Archive de la passe du 5 décembre 2026.** Le tableau ci-dessous conserve les
résultats datés de cette passe ; il ne décrit pas l'état courant.

| Contrôle (au 5 décembre 2026) | Résultat |
| --- | --- |
| Suites logiques | **2 860 contrôles, 5 échecs** — total exécuté des suites listées dans `COMPARAISON` §13 à cette date (screens 40 ; 42 nominal) ; les 5 échecs étaient dans menu/trophées, hors châssis, chantier utilisateur en cours ; `--verify-game` 528/528, `--verify-hangar-ui` 274/274, `--verify-modules` 43/43 et `--verify-ship` 194/194 rejoués sur le binaire ; les autres compteurs provenaient des passes antérieures documentées (photo du 5 décembre : 2 639) |
| Audit des 128 niveaux | **128/128, 1 408 contrôles, 0 échec** |
| Scènes statiques | **11/11** sous seuils — 11 rendus régénérés puis comparés le 5 décembre 2026 ; 4 zones portrait exclues des seuils, métriques brutes dans `raw` ; mesure distincte des suites logiques |
| Windows | binaire de la passe : `--verify-game` 528/528, `--verify-hangar-ui` 274/274, `--verify-modules` 43/43 et `--verify-ship` 194/194, code 0 ; `--verify-data` 12 JSON, 0 référence non résolue ; `--verify-screens` rejoué sur ce binaire : 40 contrôles, 5 échecs menu/trophées hors châssis (chantier utilisateur en cours, à qualifier) ; capture réelle du menu vérifiée en 1280 × 720, 1920 × 1080, 1536 × 960 et 1920 × 1111 |
| Sauvegarde Windows | JSON valide, profil neuf, corruption `.bak` récupérée |
| APK, APK debug et AAB (passe du 5 décembre, fichiers absents aujourd'hui) | contrôles statiques et signatures OK à cette date ; AAB de la passe validé par `jarsigner` et `bundletool` |
| Android réel | **non exécuté** : pas d'appareil/émulateur |

**État courant au 23 décembre 2026** : 15 suites, 5 099 contrôles (dont 1 189 pour `--verify-game` après le durcissement Reborn, 694 écrans, 130 audio), 0 échec
(voir [`TECHNICAL.md`](../TECHNICAL.md) §4) ; audit 128/128 ; comparaison
visuelle stricte 11/11 (`ok`/`rawOk`, 10 écarts connus bornés dont les coins vifs
sur hangar, carte, trophées, atelier et menu principal, le panneau boutique rétréci, VENDRE
décalé et le bouton restaurer masqué, le bouton langue FR encadré, les boutons inertes
masqués et le retour encadré dans records, le HUD `level1`, et les planètes de fond
`Space_p1/p2/p3` régénérées par IA le 20 décembre 2026 dans les décors de carte,
trophées, boutique, réglages, atelier et jeu ; `winroom` reste sous les seuils) sans
zone ignorée ; AAB release Reborn du 21 décembre
2026 (versionCode 1009), AAB et APK release du 16 décembre 2026 (package
`voidframe.apk`) et APK/AAB historiques du 1er décembre 2026 présents, aucun
APK debug ; Android réel non exécuté (voir
[`ANDROID.md`](ANDROID.md)).

Les détails et limites sont dans [`WINDOWS.md`](WINDOWS.md),
[`ANDROID.md`](ANDROID.md), [`STEP10-REGRESSION.md`](STEP10-REGRESSION.md) et
[`LIMITATIONS.md`](LIMITATIONS.md).

## 5. Conservation et rollback

Les artefacts 0.9.0 ne sont plus présents dans ce dossier. Pour revenir à
l'état antérieur, il faut reconstruire les binaires depuis les sources
historiques correspondantes ; aucun fichier 0.9.0 n'est conservé dans
`build/`.

Le profil utilisateur n'est pas inclus dans les artefacts. Une rétrogradation
de version peut rencontrer un schéma de sauvegarde plus récent ; conserver une
copie du profil avant tout retour en arrière.

