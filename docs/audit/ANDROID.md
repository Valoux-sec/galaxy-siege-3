# Rapport de tests Android

Version **0.10.0-step10**, état au **15 décembre 2026**. **Aucun test Android
sur appareil ou émulateur n'a pu être exécuté.** Ce rapport distingue les
contrôles statiques des artefacts présents localement des tests d'exécution,
qui sont absents.

## 1. Artefacts présents localement

> Les chemins `build/android/` désignent des artefacts locaux ignorés par Git
> et absents d'un checkout propre. Les tailles et hashes documentent les
> fichiers réellement présents le 15 décembre 2026.

| Artefact | Date | Taille | SHA-256 |
| --- | --- | ---: | --- |
| `build/android/GalaxySiege3-0.10.0.apk` | 1er décembre 2026 | 161 775 388 o | `ad56fee1caf8a7eea4ef1780ac9b9ff16c550d9acabb6f72966c22b831e73b1e` |
| `build/android/GalaxySiege3-0.10.0.aab` | 1er décembre 2026 | 64 030 157 o | `faa42be14f5a3ed406e6de83eb95e485dfe034ff8c06617e02260d64aac9d86d` |
| `build/android/GalaxySiege3-0.10.0-release.aab` | 15 décembre 2026 | 203 985 050 o | `fa761d26fd89c9c19a88c4fdaeaf0d267a990ab1fde8bee8adf03a8c0bfaf39d` |
| `build/android/GalaxySiege3-0.10.0-release.apk` | 15 décembre 2026 | 304 204 136 o | `24a800b746974457df3ae89fa8d6e131cd383e4c5e5d94c192df3dcd5890b992` |

Il n'y a **pas** d'APK debug, ni de `build/android/BUILD-INFO.txt` ou
`SHA256SUMS.txt` dans le dossier au 15 décembre 2026. L'APK et l'AAB du
1er décembre **ne contiennent pas** les correctifs de décembre (dont le
retrait des scripts de test des exports) et restent des artefacts historiques.
Le preset `Android AAB Release` (`[preset.4]` dans `export_presets.cfg`) exclut
désormais les tests et outils de développement (y compris
`scripts/menu/screen_layout_audit.gd`). Le keystore release d'origine
(`galaxy-siege-release.keystore`) et son mot de passe restent introuvables :
une nouvelle clé de test locale a été créée hors dépôt le 15 décembre 2026
dans `%LOCALAPPDATA%\Android\keystores` et a servi à exporter
`build/android/GalaxySiege3-0.10.0-release.aab` avec
`tools/export_android_aab.sh`. Le package de cet AAB est `voidframe.apk`.
Un APK universel `build/android/GalaxySiege3-0.10.0-release.apk` est dérivé de
cet AAB le 15 décembre 2026 avec `bundletool build-apks --mode=universal`,
signé avec la même clé de test locale, pour tester l'installation hors Play
Console ; son package est aussi `voidframe.apk`. Le script
`tools/export_android_apk.sh` régénère cet APK depuis l'AAB avec la même clé.

## 2. Contrôles statiques effectués le 15 décembre 2026

| Contrôle | Résultat sur l'APK présent |
| --- | --- |
| `aapt dump badging` | `com.myplayyard.gs3.reconstruction`, versionName 0.10.0, versionCode 1000, compileSdk 36 |
| SDK | minSdk 24, targetSdk 36 |
| Architectures (`native-code`) | `arm64-v8a`, `armeabi-v7a` |
| Features (`aapt dump badging`) | `android.hardware.faketouch` implicite (feature par défaut) ; le manifeste déclare seulement `uses-feature android:glEsVersion=0x30000` requis |
| Signature (`apksigner verify --verbose --print-certs`) | v2 valide, 1 signataire ; v1/v3/v4 absents |
| Certificat | `CN=Galaxy Siege 3 Reconstruction, OU=Build, O=MyPlayYard, L=Local, ST=Local, C=FR`, SHA-256 `dc8e639f25d4a91b1c48bd94be5a59339c57f8e4bf4d1036e4e84ad376a41b30` (clé de test RSA 4096) |

C'est une **clé de test Android**, pas une identité de production Google Play.
L'AAB présent n'a pas été revalidé dans cette passe et reste conservé comme
artefact historique du 1er décembre ; il n'a pas été réexporté.

### Nouvel AAB release du 15 décembre 2026

La clé créée le 15 décembre 2026 est une **nouvelle clé de test locale**
(alias `galaxysiege`, RSA 4096, DN
`CN=Galaxy Siege 3 Reconstruction, OU=Build, O=MyPlayYard, L=Local, ST=Local, C=FR`,
empreinte SHA-256 `8a0ea4e914b215e7931da0d4c5bc0534bf934589b7d551f9382e8163b61aa64a`),
distincte de la clé perdue de l'APK du 1er décembre (`dc8e…1b30`). Elle ne
peut pas mettre à jour une installation signée avec l'ancienne clé et n'est
pas une clé de production Google Play.

| Contrôle | Résultat sur `GalaxySiege3-0.10.0-release.aab` |
| --- | --- |
| `bundletool validate` (1.18.3) | OK, code 0 |
| `jarsigner -verify` | « jar verified », 1 signataire, certificat de test auto-signé, SHA256withRSA 4096 |
| `bundletool dump manifest` | `package="voidframe.apk"`, `versionCode=1000`, `versionName=0.10.0`, `screenOrientation="11"` (paysage utilisateur/capteur), `resizeableActivity="true"`, `configChanges=0x3ff4`, minSdk 24, targetSdk 36, `allowBackup=false` |
| APK universel dérivé (`bundletool build-apks --mode=universal`) | `apksigner verify` : schémas v2 et v3 valides, 1 signataire ; `aapt` : `voidframe.apk`, versionCode 1000, versionName 0.10.0, `arm64-v8a` + `armeabi-v7a` |
| Contenu embarqué (`assetPackInstallTime/assets`) | 131 scripts `.gdc`, 17/17 fichiers `Data` identiques aux sources ; aucun script de test, renderer ni `screen_layout_audit` |
| Cadrage paysage (hors appareil) | `StageLayout` et 12 écrans vérifiés en headless à 2400x1080, 2340x1080, 1280x720 et 1024x600, rotation portrait puis retour paysage : 69 contrôles, 0 échec |

### APK release universel du 15 décembre 2026

`build/android/GalaxySiege3-0.10.0-release.apk` est l'APK universel dérivé de
l'AAB release avec `bundletool build-apks --mode=universal` et signé avec la
même clé de test locale (alias `galaxysiege`). Il sert à tester l'installation
hors Play Console. Pour le régénérer : `bash tools/export_android_apk.sh`
(le script contrôle le package `voidframe.apk` et la signature avec `apksigner`
avant d'écrire le fichier).

| Contrôle | Résultat sur `GalaxySiege3-0.10.0-release.apk` |
| --- | --- |
| `aapt dump badging` | `package: name='voidframe.apk'`, `versionCode='1000'`, `versionName='0.10.0'`, minSdk 24, targetSdk 36, `native-code: 'arm64-v8a' 'armeabi-v7a'` |
| `apksigner verify --verbose --print-certs` | schémas v2 et v3 valides, 1 signataire ; certificat SHA-256 `8a0ea4e914b215e7931da0d4c5bc0534bf934589b7d551f9382e8163b61aa64a`, identique à la clé de l'AAB release ; v1, v3.1 et v4 absents |
| `zipalign -c 4` | alignement OK |
| Contenu embarqué | 131 scripts `.gdc`, 17/17 fichiers `Data` identiques aux sources, aucun script de test, renderer ni `screen_layout_audit` |
| Installation sur appareil | non exécutée : aucun appareil ou émulateur connecté |

Les anciens rapports `ANDROID.md` citaient un APK release de 165 013 263 o, un
APK debug de 178 207 956 o et un AAB de 68 482 592 o : ces fichiers ne sont
pas présents dans `build/android/` au 15 décembre 2026 et ces chiffres ne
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

`adb devices` (platform-tools) répond « List of devices attached » sans aucune
ligne le 15 décembre 2026. Le SDK contient `adb` et build-tools 36.1.0, mais
l'hyperviseur Windows est désactivé et aucun contournement d'émulation n'a été
tenté.

## 4. Ce que les tests statiques ne prouvent pas

- le rendu OpenGL ES réel sur un GPU mobile ;
- la mise à l'échelle et la lisibilité sur un écran de téléphone ;
- les événements tactiles réels et le multitouch ;
- le bouton Retour Android ;
- les notifications de pause/reprise ;
- la mort du processus en arrière-plan et la restauration exacte du profil ;
- les performances, la mémoire, la chauffe et la batterie ;
- le comportement de l'installation de l'APK de test sur Android 15/16.

La logique de sauvegarde Android est testée sous Windows via Godot, mais son
exécution dans le wrapper Android n'est pas prouvée. L'APK et l'AAB du
1er décembre contiennent encore les scripts de test ; le nouvel AAB
`GalaxySiege3-0.10.0-release.aab` et l'APK universel
`GalaxySiege3-0.10.0-release.apk` n'en contiennent plus, mais n'ont pas été
installés sur un appareil.

## 5. Conclusion Android

**Version Android : non vérifiée en exécution.** L'APK et l'AAB du
1er décembre 2026 sont signés avec une clé de test et cohérents statiquement.
Le nouvel AAB `GalaxySiege3-0.10.0-release.aab` et l'APK universel
`GalaxySiege3-0.10.0-release.apk` du 15 décembre 2026 (package `voidframe.apk`)
sont signés avec une nouvelle clé de test locale, sans scripts de test ni
outils de dev, et contrôlés statiquement ; aucun appareil n'a permis de tester
l'installation, le tactile, l'orientation, la pause, la reprise, la mémoire, la
chauffe ou la stabilité.

Pour poursuivre, il faut connecter un appareil Android réel et, pour une vraie
release Google Play, fournir le keystore de production (la clé de test actuelle
ne remplace pas l'ancienne clé perdue), puis exécuter : installation propre,
lancement, paysage, tactile, pause/reprise, fermeture forcée, corruption `.bak`,
rotations et mesure mémoire/performances.
