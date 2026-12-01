# Rapport de tests Android

Version 0.9.0-step9. **Aucun test Android sur appareil ou émulateur n'a pu
être exécuté.** Ce rapport distingue les contrôles statiques du paquet des
tests d'exécution, qui sont absents.

## 1. Artefacts construits

| Artefact | Version | Taille (indicative) | Signature |
| --- | --- | ---: | --- |
| `build/android/GalaxySiege3-0.9.0.apk` | 0.9.0 (`versionCode 900`) | ~155 Mio | APK Signature Scheme v2, certificat `CN=Android Debug` |
| `build/android/GalaxySiege3-0.9.0.aab` | 0.9.0 (`versionCode 900`) | ~62 Mio | JAR/AAB signé avec le même certificat de test |

Package : `com.myplayyard.gs3.reconstruction`. Il s'agit d'une **clé de test
Android**, pas d'une identité de production Google Play. Les deux paquets
peuvent être installés/testés localement, mais l'AAB n'est pas publiable en
l'état sur le Play Store avec cette identité.

## 2. Contrôles statiques effectués

| Contrôle | Résultat |
| --- | --- |
| `aapt dump badging` | package, versionName 0.9.0, versionCode 900 |
| SDK | minSdk 24, targetSdk 36, compileSdk 36 |
| Architectures | `arm64-v8a`, `armeabi-v7a` |
| Orientation | `screenOrientation=0xb` (paysage utilisateur) |
| Sauvegarde Android | `allowBackup=false` |
| Permissions demandées | aucune permission dangereuse demandée (`dump permissions` vide) |
| Ressources | **804 fichiers `.ctex`** |
| Données de niveaux | `assets/Data/levels.json`, SHA-256 identique à la source |
| Captures/build/docs dans l'APK | absents |
| `apksigner verify` | v2 valide, 1 signataire |
| `bundletool validate` | code 0 |
| `jarsigner -verify` | signature vérifiée, avertissement d'absence d'horodatage |
| Manifeste | activité Godot exportée, alias launcher, `resizeableActivity=true` |

Le manifeste contient aussi le receiver AndroidX `ProfileInstallReceiver`
protégé par `android.permission.DUMP` ; ce n'est pas une permission demandée
par l'application, mais un composant du template AndroidX. Aucun écran,
service ou permission spécifique au jeu n'est ajouté.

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
les build-tools 36.1.0, la platform 36 et `adb` 37.0.3, mais pas d'émulateur
utilisable ; l'hyperviseur Windows est désactivé. Aucun contournement
d'émulation n'a été tenté.

## 4. Ce que les tests statiques ne prouvent pas

Les suites headless Windows ne valident pas :

- le rendu OpenGL ES réel sur un GPU mobile ;
- la mise à l'échelle et la lisibilité sur un écran de téléphone ;
- les événements tactiles réels et le multitouch ;
- le bouton Retour Android ;
- les notifications de pause/reprise ;
- la mort du processus en arrière-plan et la restauration exacte du profil ;
- les performances, la mémoire, la chauffe et la batterie ;
- le comportement de l'installation d'un APK debug sur Android 15/16.

La logique de sauvegarde Android est la même que celle testée sous Windows,
mais son exécution dans le wrapper Android n'est pas prouvée.

## 5. Conclusion Android

**Version Android : non vérifiée en exécution.** L'APK et l'AAB sont
construits, cohérents, signés avec une clé de test et contiennent les bonnes
données. Cela ne permet pas de déclarer l'application stable, tactile ou
compatible avec les tailles d'écran demandées.

Pour poursuivre, il faut un appareil Android réel (ou un émulateur avec
virtualisation active) et exécuter : installation propre, lancement, paysage,
tactile, pause/reprise, fermeture forcée, corruption `.bak`, rotations et
mesure mémoire/performances.
