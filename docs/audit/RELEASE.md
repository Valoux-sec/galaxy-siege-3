# Versions finales compilées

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

> **Après ce build** : la coque alien 55 est remplacée dans les sources par
> `assets/sprites/basealien.png` (réduite à 159×159 avec mipmaps, dessinée à
> 53×53). Le binaire de cette section ne contient pas encore ce remplacement ;
> il faudra le réexporter quand l'arbre courant sera de nouveau compilable.
> Le binaire actuellement à la racine (126 784 632 o, SHA-256
> `93d9e371f70cb0f2af0f0bfef23ffb6b7250b956ddd0f466c32250a35328b131`) est un
> build plus récent mais cassé (`reward_recovery_tests.gd` ne se parse pas) :
> ne pas s'en servir comme référence.

Contrôles de ce binaire du 6 décembre (instantané, pas l'arbre courant) : `--verify-game` **528/528**, code 0, et
`--verify-hangar-ui` **274/274**, code 0, dans l'éditeur et sur le binaire
`GalaxySiege3.exe` de la racine. Le châssis niveau 10 est bien chargé
(`baseniveau10.png`, 970×970 réduit à 156×150 avec mipmaps) ; les neuf châssis 2 à 10 sont contrôlés à l'échelle 3× (conformité à leur source vérifiée dans l'éditeur), et le niveau 37 est ramené au châssis 10. Le contrôle des châssis a été renforcé après l'export (comparaison des neuf textures chargées à leur source réduite, module type 50 niveau 37 passé par `module_layers`) : il passe dans l'éditeur, 528/528, comme la variante précédente sur le binaire.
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
Photo historique du 5 décembre 2026 : **2 639 / 2 639** sur les 13 suites, **128/128 niveaux**
(1 408 contrôles), export
Windows code 0. Sur le binaire packagé : `--version` répond 4.7.2,
`--verify-data` charge 12 JSON (0 référence non résolue) et
`--verify-screens` passe **32/32**, code 0.
Les métadonnées locales sont dans `build/BUILD-INFO.txt` et
`build/SHA256SUMS.txt`. Le parcours visuel menu → hangar du binaire n'a pas
été rejoué dans cette passe ; il reste couvert par `--verify-screens` et les
captures antérieures.

Dans une passe Android distincte, l'APK release a également été régénéré le
5 décembre 2026, avec un APK debug et un AAB signé :

| Fichier | Taille | SHA-256 |
| --- | ---: | --- |
| `build/android/GalaxySiege3-0.10.0.apk` | 165 013 263 o | `842be5821458010fe5cb334151c8c382a423d472516bf42e2b55294aceef42cb` |
| `build/android/GalaxySiege3-0.10.0-debug.apk` | 178 207 956 o | `c2579693f0ac05952a96b76fab8f7dfe0e41c1c4a09bc1974131aeabdeaeda86` |
| `build/android/GalaxySiege3-0.10.0.aab` | 68 482 592 o | `49024630574f4dcb0011036afaf758726508cb064c3145ed5b0e61997b3992e4` |

Le tableau ci-dessous décrit le build historique du 1er décembre 2026.

## 1. Artefacts

Build historique : **0.10.0-step10** — compilé le 1er décembre 2026 avec
Godot 4.7.2.stable.official.ed1daf0bf.

| Plateforme | Fichier | Taille | SHA-256 |
| --- | --- | ---: | --- |
| Windows x86_64 (artefact historique, remplacé sur place) | `build/windows/GalaxySiege3.exe` | 120 953 976 o | `79b7905b517ba05848b88580f851d333ade426652337aa115e1c0e464c232964` |
| Android APK (remplacé le 5 décembre 2026) | `build/android/GalaxySiege3-0.10.0.apk` | 161 775 388 o | `ad56fee1caf8a7eea4ef1780ac9b9ff16c550d9acabb6f72966c22b831e73b1e` |
| Android AAB (absent du dossier) | `build/android/GalaxySiege3-0.10.0.aab` | 64 030 157 o | `faa42be14f5a3ed406e6de83eb95e485dfe034ff8c06617e02260d64aac9d86d` |

Les sources du 1er décembre 2026 correspondaient à ces artefacts. L'exe Windows
est autonome (PCK intégré). Les artefacts Windows et APK de cette ligne ont été
remplacés sur place le 5 décembre 2026 ; leurs hashes restent conservés comme
référence historique. L'AAB historique du 1er décembre n'est plus conservé,
tandis que l'AAB courant du 5 décembre a été produit localement dans
`build/android/` (non versionné). `build/` n'est pas versionné ; le build
courant et son hash sont dans le premier tableau de ce document.

## 2. Métadonnées

### Windows

- `FileVersion` : `0.10.0.0`
- `ProductVersion` : `0.10.0.0`
- Société : `MyPlayYard`
- Produit : `Galaxy Siege 3`
- Architecture : x86_64
- Signature de code : **aucune**

### Android

- package : `com.myplayyard.gs3.reconstruction`
- `versionCode` : `1000`
- `versionName` : `0.10.0`
- minSdk 24, targetSdk 36, compileSdk 36
- architectures : `arm64-v8a`, `armeabi-v7a`
- orientation : paysage utilisateur (`0xb`)
- `allowBackup=false`
- signature : APK Signature Scheme v2, 1 signataire
- certificat APK release courant : `CN=Galaxy Siege 3 Reconstruction, O=MyPlayYard, C=FR`
- empreinte SHA-256 du certificat courant :
  `777cb3ce08e6590b95586f08c04b99b960be58ab8e0c1d6f93410f2971554eb1`
- certificat historique du 1er décembre :
  `dc8e639f25d4a91b1c48bd94be5a59339c57f8e4bf4d1036e4e84ad376a41b30`
- AAB courant : JAR signé (`jarsigner -verify` code 0), `bundletool validate`
  code 0, même certificat de test ; non soumis à Google Play
- AAB historique : `bundletool validate` code 0, `jarsigner -verify` code 0 ;
  fichier actuellement absent

Le certificat Android est un **certificat de test**, pas une identité de
production Play Store. L'AAB historique n'a pas été soumis à Google Play.

## 3. Contenu et intégrité

- 808 fichiers `.ctex` dans l'APK courant ;
- `assets/Data/levels.json` identique à la source :
  `94307eb1c5295f55bd0113be1d79b248f9caeb3a24f96a278eb21bc38cb63470` ;
- aucun `build/validation`, `docs/`, `apk-work/`, `android/`, `tools/`,
  keystore ou `signing.env` détecté dans l'APK ;
- captures Windows versionnées : `docs/audit/captures/step10/` (12 PNG) et
  copies de référence `docs/renders/step10/` (3 captures finales + 2 sources) ;
- `build/BUILD-INFO.txt`, `build/SHA256SUMS.txt` et `build/README.txt` sont
  mis à jour pour cette version.

Les scripts de test sont préchargés par `main.gd` et restent compilés dans
l'exe et l'APK ; ils ne sont pas accessibles depuis l'interface. C'est une
dette technique documentée, pas la présence des dossiers de développement.

## 4. Validation associée

| Contrôle | Résultat |
| --- | --- |
| Suites logiques du binaire du 6 décembre | **2 948 contrôles, 0 échec** — total des 12 suites exécutées le 7 décembre 2026 sur ce binaire : ship 194, hangar-ui 297, game 572, enemies 894, audio 105, generators 72, progress 298, screens 62, modules 43, map-nav 98, crystal-return 258, reward-recovery 55 ; `--verify-data` charge 12 JSON, 0 référence non résolue |
| Audit des 128 niveaux | **128/128, 1 408 contrôles, 0 échec** |
| Scènes statiques | **11/11** sous seuils — 11 rendus régénérés puis comparés le 5 décembre 2026 ; 4 zones portrait exclues des seuils, métriques brutes dans `raw` ; mesure distincte des suites logiques |
| Windows | binaire du 6 décembre : `--verify-game` 572/572, `--verify-hangar-ui` 297/297, `--verify-modules` 43/43 et `--verify-ship` 194/194, code 0 ; `--verify-data` 12 JSON, 0 référence non résolue ; `--verify-screens` 62/62 ; capture réelle du menu vérifiée en 1280 × 720, 1920 × 1080, 1536 × 960 et 1920 × 1111 |
| Sauvegarde Windows | JSON valide, profil neuf, corruption `.bak` récupérée |
| Arbre courant (8 décembre 2026) | **3 517 contrôles, 0 échec** (14 suites + audit 128 niveaux), dont `--verify-game` 604/604, `--verify-farm` 81/81 et `--verify-reward-recovery` 60/60 — voir `TECHNICAL.md` ; les lignes « binaire du 6 décembre » ci-dessus décrivent l'ancien exécutable |
| APK release/debug + AAB | contrôles statiques et signatures OK ; AAB courant validé par `jarsigner` et `bundletool` |
| Android réel | **non exécuté** : pas d'appareil/émulateur |

La ligne « Suites logiques courantes » décrit l'état courant du dépôt, pas
les six suites du binaire de maintenance listées plus haut ; ces six compteurs
restent une photo datée de ce build.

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
