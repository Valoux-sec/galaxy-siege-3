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
sont dans `build/BUILD-INFO.txt` et `build/SHA256SUMS.txt`.

Les APK/AAB n'ont pas été régénérés pour ce build de maintenance ; le tableau
ci-dessous décrit le build historique du 1er décembre 2026.

## 1. Artefacts

Build historique : **0.10.0-step10** — compilé le 1er décembre 2026 avec
Godot 4.7.2.stable.official.ed1daf0bf.

| Plateforme | Fichier | Taille | SHA-256 |
| --- | --- | ---: | --- |
| Windows x86_64 | `build/windows/GalaxySiege3.exe` (remplacé le 5 décembre 2026) | 120 953 976 o | `79b7905b517ba05848b88580f851d333ade426652337aa115e1c0e464c232964` |
| Android APK | `build/android/GalaxySiege3-0.10.0.apk` | 161 775 388 o | `ad56fee1caf8a7eea4ef1780ac9b9ff16c550d9acabb6f72966c22b831e73b1e` |
| Android AAB | `build/android/GalaxySiege3-0.10.0.aab` | 64 030 157 o | `faa42be14f5a3ed406e6de83eb95e485dfe034ff8c06617e02260d64aac9d86d` |

Les sources du 1er décembre 2026 correspondaient à ces artefacts. L'exe Windows
est autonome (PCK intégré). Le fichier Windows de cette ligne a été remplacé le
5 décembre 2026 ; les APK/AAB ne sont plus présents dans `build/android/`.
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
- certificat : `CN=Galaxy Siege 3 Reconstruction, OU=Build, O=MyPlayYard, C=FR`
- empreinte SHA-256 du certificat :
  `dc8e639f25d4a91b1c48bd94be5a59339c57f8e4bf4d1036e4e84ad376a41b30`
- AAB : `bundletool validate` code 0, `jarsigner -verify` code 0

Le certificat Android est un **certificat de test**, pas une identité de
production Play Store. L'AAB n'a pas été soumis à Google Play.

## 3. Contenu et intégrité

- 804 fichiers `.ctex` dans l'APK ;
- `assets/Data/levels.json` identique à la source :
  `2f6faaaac12ac033c82a07a7c8201e97b83fbbcd47b2a8c71e8fe366c6bdec52` ;
- aucun `build/validation`, `docs/`, `apk-work/`, `android/`, `tools/`,
  keystore ou `signing.env` détecté dans l'APK ;
- captures Windows finales : `build/validation/*-010.png`,
  `build/validation/isolated-*.png` et `docs/renders/step10/` ;
- `build/BUILD-INFO.txt`, `build/SHA256SUMS.txt` et `build/README.txt` sont
  mis à jour pour cette version.

Les scripts de test sont préchargés par `main.gd` et restent compilés dans
l'exe et l'APK ; ils ne sont pas accessibles depuis l'interface. C'est une
dette technique documentée, pas la présence des dossiers de développement.

## 4. Validation associée

| Contrôle | Résultat |
| --- | --- |
| Suite logique | **972 vérifications, 0 échec** |
| Audit des 128 niveaux | **128/128, 1 408 contrôles, 0 échec** |
| Scènes statiques | **11/11** sous seuils |
| Windows | lancements code 0, menu/trophées/winroom, 3 résolutions |
| Sauvegarde Windows | JSON valide, profil neuf, corruption `.bak` récupérée |
| APK/AAB | contrôles statiques et signatures OK |
| Android réel | **non exécuté** : pas d'appareil/émulateur |

Les détails et limites sont dans [`WINDOWS.md`](WINDOWS.md),
[`ANDROID.md`](ANDROID.md), [`STEP10-REGRESSION.md`](STEP10-REGRESSION.md) et
[`LIMITATIONS.md`](LIMITATIONS.md).

## 5. Conservation et rollback

Les versions 0.9.0 restent disponibles pour revenir à l'état antérieur :

- `build/windows/GalaxySiege3-0.9.0.exe` ;
- `build/android/GalaxySiege3-0.9.0.apk` ;
- `build/android/GalaxySiege3-0.9.0.aab`.

Le profil utilisateur n'est pas inclus dans les artefacts. Une rétrogradation
de version peut rencontrer un schéma de sauvegarde plus récent ; conserver une
copie du profil avant tout retour en arrière.
