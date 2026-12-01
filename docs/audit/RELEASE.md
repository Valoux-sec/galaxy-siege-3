# Versions finales compilées

Version de livraison : **0.9.0-step9** — compilée le 1er décembre 2026 avec
Godot 4.7.2.stable.official.ed1daf0bf.

## 1. Artefacts

| Plateforme | Fichier | Taille | SHA-256 |
| --- | --- | ---: | --- |
| Windows x86_64 | `build/windows/GalaxySiege3.exe` | 120 915 632 o | `0143633424471f0c97f674ebf18ceb02bc4effbe57b29f2b42069c279f780048` |
| Android APK | `build/android/GalaxySiege3-0.9.0.apk` | 161 733 441 o | `6dd0baa09d1fc3d496af2d928762e2b452293669cf43d9aa5db7e85575a7cffa` |
| Android AAB | `build/android/GalaxySiege3-0.9.0.aab` | 63 988 594 o | `4a929650f3490e988362be4f5f430f57866006e6fb0a0d8977aef6fe450da475` |

Le build final correspond aux sources de ce dépôt. L'exe Windows est
autonome (PCK intégré). Les fichiers `build/` ne sont pas versionnés ; les
hashes ci-dessus sont ceux de la livraison locale.

## 2. Métadonnées

### Windows

- `FileVersion` : `0.9.0.0`
- `ProductVersion` : `0.9.0.0`
- Société : `MyPlayYard`
- Produit : `Galaxy Siege 3`
- Architecture : x86_64
- Signature de code : **aucune**

### Android

- package : `com.myplayyard.gs3.reconstruction`
- `versionCode` : `900`
- `versionName` : `0.9.0`
- minSdk 24, targetSdk 36, compileSdk 36
- architectures : `arm64-v8a`, `armeabi-v7a`
- orientation : paysage utilisateur (`0xb`)
- `allowBackup=false`
- signature : APK Signature Scheme v2, 1 signataire
- certificat : `CN=Android Debug`
- empreinte SHA-256 du certificat : `322aea36373655d1ccca54d30ee165574328e664b1a0066d0de7a6e7dd6b7705`
- AAB : `bundletool validate` code 0, `jarsigner -verify` code 0

Le certificat Android est un **certificat de test**, pas une identité de
production Play Store. Le paquet AAB final n'a pas été soumis à Google Play.

## 3. Contenu et intégrité

- 804 fichiers `.ctex` dans l'APK ;
- `assets/Data/levels.json` identique à la source :
  `2f6faaaac12ac033c82a07a7c8201e97b83fbbcd47b2a8c71e8fe366c6bdec52` ;
- aucun `build/validation`, `docs/`, `apk-work/`, keystore ou `signing.env`
  détecté dans l'APK ;
- captures Windows finales : [`captures/`](captures/) et `build/validation/*-090.png` ;
- `build/BUILD-INFO.txt`, `build/SHA256SUMS.txt` et `build/README.txt` ont été
  mis à jour pour cette version.

## 4. Validation associée

| Contrôle | Résultat |
| --- | --- |
| Suite logique | 939 vérifications, 0 échec |
| Audit des 128 niveaux | 128/128, 1 408 contrôles, 0 échec |
| Scènes statiques | 11/11 sous seuils |
| Windows | 10 lancements de validation, code 0, captures non vides |
| APK/AAB | contrôles statiques et signatures OK |
| Android réel | **non exécuté** : pas d'appareil/émulateur |

Les détails et limites sont dans [`WINDOWS.md`](WINDOWS.md),
[`ANDROID.md`](ANDROID.md) et [`LIMITATIONS.md`](LIMITATIONS.md).
