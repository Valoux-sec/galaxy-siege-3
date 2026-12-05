# Versions finales compilées

## Build de maintenance du 5 décembre 2026

`main` a été republié après la fusion de la recharge des modules craftés et de
la tourelle LASER HD. L'exécutable Windows a été reconstruit avec Godot
4.7.2.stable.official.ed1daf0bf :

| Fichier | Taille | SHA-256 |
| --- | ---: | --- |
| `build/windows/GalaxySiege3.exe` | 124 268 632 o | `ab57ffe1ee5d33cecf5d329a67aa87ee77c27537a66a44e98047319d83808cc1` |

Contrôles de cette version : `--verify-game` **374 / 374**,
`--verify-hangar-ui` **120 / 120**, `--verify-modules` **43 / 43**,
`--verify-screens` **27 / 27**, `--verify-ship` **191 / 191** et
`--verify-progress` **287 / 287**. L'exécutable a été contrôlé en `--version`
et `--verify-data` (12 JSON, 0 référence non résolue). Les métadonnées locales
sont dans `build/BUILD-INFO.txt` et `build/SHA256SUMS.txt`. Ces compteurs
sont ceux de ce build de maintenance daté, pas ceux des suites courantes.

Dans une passe Android distincte, l'APK release a également été régénéré le
5 décembre 2026, avec un APK debug ; aucun AAB n'a été produit :

| Fichier | Taille | SHA-256 |
| --- | ---: | --- |
| `build/android/GalaxySiege3-0.10.0.apk` | 165 013 263 o | `842be5821458010fe5cb334151c8c382a423d472516bf42e2b55294aceef42cb` |
| `build/android/GalaxySiege3-0.10.0-debug.apk` | 178 207 956 o | `c2579693f0ac05952a96b76fab8f7dfe0e41c1c4a09bc1974131aeabdeaeda86` |

Le tableau ci-dessous décrit le build historique du 1er décembre 2026.

## 1. Artefacts

Build historique : **0.10.0-step10** — compilé le 1er décembre 2026 avec
Godot 4.7.2.stable.official.ed1daf0bf.

| Plateforme | Fichier | Taille | SHA-256 |
| --- | --- | ---: | --- |
| Windows x86_64 | `build/windows/GalaxySiege3.exe` (remplacé le 5 décembre 2026) | 120 953 976 o | `79b7905b517ba05848b88580f851d333ade426652337aa115e1c0e464c232964` |
| Android APK (remplacé le 5 décembre 2026) | `build/android/GalaxySiege3-0.10.0.apk` | 161 775 388 o | `ad56fee1caf8a7eea4ef1780ac9b9ff16c550d9acabb6f72966c22b831e73b1e` |
| Android AAB (absent du dossier) | `build/android/GalaxySiege3-0.10.0.aab` | 64 030 157 o | `faa42be14f5a3ed406e6de83eb95e485dfe034ff8c06617e02260d64aac9d86d` |

Les sources du 1er décembre 2026 correspondaient à ces artefacts. L'exe Windows
est autonome (PCK intégré). Les fichiers Windows et APK de cette ligne ont été
remplacés le 5 décembre 2026 ; l'AAB n'est plus présent dans `build/android/`.
`build/` n'est pas versionné ; les hashes ci-dessus sont ceux de la livraison
locale historique.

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
| Suites logiques courantes | **2 528 / 2 528, 0 échec** — passe complète du 5 décembre 2026, 13/13 suites (voir `TECHNICAL.md` §4) |
| Audit des 128 niveaux | **128/128, 1 408 contrôles, 0 échec** |
| Scènes statiques | **11/11** sous seuils — `docs/renders/compare/report.json` régénéré le 5 décembre 2026 ; mesure distincte des suites logiques |
| Windows | lancements code 0, menu/trophées/winroom, 3 résolutions |
| Sauvegarde Windows | JSON valide, profil neuf, corruption `.bak` récupérée |
| APK release/debug | contrôles statiques et signatures OK ; AAB historique absent |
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
