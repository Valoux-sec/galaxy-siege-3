# Rapport de tests Android

Version **0.10.0-step10**. **Aucun test Android sur appareil ou émulateur n'a
pu être exécuté.** Ce rapport distingue les contrôles statiques du paquet des
tests d'exécution, qui sont absents.

## 1. Artefacts construits

> Les chemins `build/...` désignent des artefacts produits localement. `build/`
> est ignoré par Git et peut être absent d'un checkout propre ; les tailles et
> hashes documentent la passe de build, pas le contenu du dépôt.

| Artefact | Version | Taille | Signature |
| --- | --- | ---: | --- |
| `build/android/GalaxySiege3-0.10.0.apk` | 0.10.0 (`versionCode 1000`) | 165 013 263 o | APK Signature Scheme v2, certificat de test |
| `build/android/GalaxySiege3-0.10.0-debug.apk` | 0.10.0 (`versionCode 1000`) | 178 207 956 o | APK Signature Scheme v2, clé debug Godot |
| `build/android/GalaxySiege3-0.10.0.aab` | 0.10.0 (`versionCode 1000`) | 68 482 592 o | JAR signé, certificat de test |
| AAB historique du 1er décembre | 0.10.0 (`versionCode 1000`) | 64 030 157 o | absent du dossier depuis le build du 5 décembre |

Package : `com.myplayyard.gs3.reconstruction`. Certificat
`CN=Galaxy Siege 3 Reconstruction, O=MyPlayYard, C=FR`, SHA-256
`777cb3ce08e6590b95586f08c04b99b960be58ab8e0c1d6f93410f2971554eb1`.
C'est une **clé de test Android**, pas une identité de production Google Play.
Chacun des deux APK peut être installé/testé localement ; ils ne peuvent pas
être installés simultanément, car leurs signatures diffèrent. L'AAB courant
`GalaxySiege3-0.10.0.aab` a été produit localement (`build/` non versionné) et
signé avec la même clé de test ; l'AAB historique du 1er décembre n'est plus
conservé. Son SHA-256 est
`49024630574f4dcb0011036afaf758726508cb064c3145ed5b0e61997b3992e4` ;
`jarsigner -verify` et `bundletool validate` répondent 0.

## 2. Contrôles statiques effectués

| Contrôle | Résultat |
| --- | --- |
| `aapt dump badging` | package, versionName 0.10.0, versionCode 1000 |
| SDK | minSdk 24, targetSdk 36, compileSdk 36 |
| Architectures | `arm64-v8a`, `armeabi-v7a` |
| Orientation | `screenOrientation=0xb` (paysage utilisateur) |
| Sauvegarde Android | `allowBackup=false` |
| Permissions demandées | aucune permission dangereuse demandée (`dump permissions` vide) |
| Ressources | **808 fichiers `.ctex`** dans les APK ; **812** dans l'AAB courant |
| Données de niveaux | `assets/Data/levels.json`, SHA-256 `94307eb1c5295f55bd0113be1d79b248f9caeb3a24f96a278eb21bc38cb63470`, identique à la source |
| Captures/build/docs dans l'APK | absents |
| `apksigner verify` | v2 valide, 1 signataire |
| `bundletool validate` | code 0 pour l'AAB courant |
| `jarsigner -verify` | code 0 pour l'AAB courant, certificat auto-signé, pas d'horodatage |

`jarsigner -verify` normal répond 0 ; `-strict` renvoie 4 à cause des avertissements
`JarInputStream` du format AAB. `bundletool validate` (code 0) reste la
validation de référence.

Le manifeste contient aussi le receiver AndroidX `ProfileInstallReceiver`
protégé par `android.permission.DUMP` ; ce n'est pas une permission demandée
par l'application, mais un composant du template AndroidX.

## 3. Tests d'exécution : absents

| Test demandé | État | Preuve du blocage |
| --- | --- | --- |
| Installation de l'APK | **non exécuté** | `adb devices` : liste vide |
| Appareil physique | **non exécuté** | aucun téléphone connecté |
| Émulateur | **non exécuté** | binaire `emulator/emulator.exe` absent du SDK |
| Virtualisation | **indisponible** | `Win32_ComputerSystem.HypervisorPresent = False` |
| Plusieurs tailles d'écran | **non exécuté** | aucun appareil |
| Commandes tactiles | **non exécuté** | aucun appareil |
| Format paysage réel | **non exécuté** | orientation seulement vérifiée dans le manifeste |
| Interruptions / arrière-plan | **non exécuté** | aucun appareil |
| Reprise de partie après kill | **non exécuté** | aucun appareil, aucune instrumentation |
| Performance et mémoire | **non exécuté** | aucun appareil, aucun profiler Android |
| Chauffe / consommation | **non exécuté** | aucun appareil |

`adb get-state` renvoie `error: no devices/emulators found`. Le SDK contient
les build-tools 36.1.0, la platform 36 et `adb`, mais pas d'émulateur
utilisable ; l'hyperviseur Windows est désactivé. Aucun contournement
d'émulation n'a été tenté.

## 4. Ce que les tests statiques ne prouvent pas

- le rendu OpenGL ES réel sur un GPU mobile ;
- la mise à l'échelle et la lisibilité sur un écran de téléphone ;
- les événements tactiles réels et le multitouch ;
- le bouton Retour Android ;
- les notifications de pause/reprise ;
- la mort du processus en arrière-plan et la restauration exacte du profil ;
- les performances, la mémoire, la chauffe et la batterie ;
- le comportement de l'installation d'un APK de test sur Android 15/16.

La logique de sauvegarde Android est la même que celle testée sous Windows,
mais son exécution dans le wrapper Android n'est pas prouvée.

## 5. Conclusion Android

**Version Android : non vérifiée en exécution.** Les APK release et debug et
l'AAB courant sont construits, cohérents, signés avec une clé de test et
contiennent les bonnes données ; l'AAB est validé structurellement. Cela ne
permet pas de déclarer l'application stable, tactile ou compatible avec les
tailles d'écran demandées.

Pour poursuivre, il faut un appareil Android réel (ou un émulateur avec
virtualisation active) et exécuter : installation propre, lancement, paysage,
tactile, pause/reprise, fermeture forcée, corruption `.bak`, rotations et
mesure mémoire/performances.
