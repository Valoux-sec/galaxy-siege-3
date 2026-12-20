# Étape 8 — Exports Windows et Android

Cette étape produit les deux versions autonomes de Galaxy Siege 3 à partir du
même projet Godot 4.7.2. Aucune mécanique, aucune statistique et aucune donnée
de gameplay n'ont été modifiées : les exports utilisent les ressources et les
règles validées aux étapes 1 à 7.

## 1. Statut et identité des livrables

| Élément | Valeur |
| --- | --- |
| Version du jeu | `0.8.0-step8` |
| Version Windows | `0.8.0.0` |
| Version Android (`versionName`) | `0.8.0` |
| Code Android (`versionCode`) | `800` |
| Package Android | `com.myplayyard.gs3.reconstruction` |
| Godot | `4.7.2.stable.official.ed1daf0bf` |
| Date de compilation | 2026-12-01 |
| Commit de base | `8a5bdbf` (étape 7), plus les changements de l'étape 8 |

| Livrable | Chemin local | Taille | SHA-256 |
| --- | --- | ---: | --- |
| Exécutable Windows autonome | `build/windows/GalaxySiege3.exe` | 120 906 392 octets | `28f3e2981b35a989dc34aa1393bc2400f87721b6cbfe62050dee427cdf36a01c` |
| APK Android | `build/android/GalaxySiege3-0.8.0.apk` | 161 728 328 octets | `f5e5090a4df6aa4a13f15b9f096e82a55fcb0917f81a6eaabb25afed59bfa4d8` |
| AAB Android | `build/android/GalaxySiege3-0.8.0.aab` | 63 980 055 octets | `dceb724d39c506aec98b22beb7430ddb39940c1f5f95d8d9b07217105c4f88ec` |

`build/` est ignoré par Git : les binaires ne sont pas dans le dépôt, mais les
sources, `export_presets.cfg`, les assets copiés et cette procédure permettent
de les reconstruire. Les empreintes sont également dans
`build/SHA256SUMS.txt` et `build/BUILD-INFO.txt` sur la machine de build.

## 2. Préparation du projet

### 2.1 Intégrité des données et des ressources

L'audit `--verify-data` charge les 12 fichiers JSON de `Data/` :

- 12 fichiers, 127 objets, 11 scènes, 289 symboles, 205 textures,
  202 textures avec sprite, 17 modules, 62 sons, 2 polices, 143 textes EN ;
- **0 référence non résolue** ;
- les avertissements connus restent non bloquants : 402 entrées `HISTORY:*`
  exclues, 3 textures sans sprite (`NoImagePic` ×2, `InG_resur_ fuel`),
  variantes A/B du RNG AS3 à confirmer sur appareil, et limites du viewer
  statique.

> **Photo historique de l'étape 8.** Les compteurs ci-dessous (935) ne sont
> pas l'état courant ; voir `TECHNICAL.md` §4 et
> `COMPARAISON-ORIGINAL-RECONSTRUCTION.md` §13 pour les 2 528 contrôles
> actuels.

La suite logique complète a été rejouée après les changements d'export :

| Commande | Résultat |
| --- | --- |
| `--verify-data` | 12 fichiers JSON, 0 référence non résolue |
| `--verify-ship` | 160 vérifications, 0 échec |
| `--verify-hangar-ui` | 26 vérifications, 0 échec |
| `--verify-game` | 214 vérifications, 0 échec |
| `--verify-enemies` | 247 vérifications, 0 échec |
| `--verify-audio` | 84 vérifications, 0 échec |
| `--verify-generators` | 72 générations, 0 échec |
| `--verify-progress` | 132 vérifications, 0 échec |

Soit **935 vérifications logiques** hors audit des données. Les messages
`N resources still in use at exit` apparaissent parfois à la fermeture des
suites headless ; ils n'ont produit aucun échec ni erreur de gameplay.

### 2.2 Chargement des ressources dans un export

Les PNG de `apk-work/` ne peuvent pas être lus directement par
`Image.load_from_file` dans un PCK ou un APK, car ce dossier est exclu de
l'import Godot. L'adaptation d'export est la suivante :

- `tools/sync_export_assets.py` copie les 766 PNG vers
  `assets/sprites/decompiled/` et `172_Days.ttf` vers `assets/fonts/` ;
- `App.load_texture()` et `App.load_image()` utilisent
  `res://assets/sprites/decompiled` dans les exports ;
- `GeneratorAssets`, `SceneView`, `HangarAssets` et `GameView` passent par ces
  helpers au lieu de charger `apk-work/` ;
- les 62 MP3 sont déjà dans `assets/audio/` et sont référencés par le
  catalogue audio commun.

Les captures autonomes Windows prouvent le chargement de ces ressources depuis
le PCK. L'APK contient **804 fichiers `.ctex`** (766 sprites, icônes et
ressources associées) et la police importée `172_Days.ttf-….fontdata`. Le JSON
`assets/Data/levels.json` de l'APK a le même SHA-256 que le fichier source :

```
2f6faaaac12ac033c82a07a7c8201e97b83fbbcd47b2a8c71e8fe366c6bdec52
```

### 2.3 Affichage, entrées et sauvegardes

- scène de référence 820 × 480, agrandie uniformément par les écrans ; le
  mode `window/stretch/mode="disabled"` évite une seconde mise à l'échelle ;
- fenêtre Windows 1280 × 720 par défaut, redimensionnable ;
- `F11` et `Alt+Entrée` basculent plein écran/fenêtré sur Windows ;
- Android en paysage utilisateur (`screenOrientation=11`), immersif,
  tactile activé, `emulate_mouse_from_touch=false` pour éviter les doublons
  souris/tactile ;
- sauvegarde JSON commune `user://galaxy_siege_ship.json`, écriture atomique
  `.tmp` puis renommage, secours `.bak` et validation du schéma
  `gs3.ship/1` ;
- réglages audio dans `user://galaxy_siege_audio.json`.

## 3. Export Windows

### 3.1 Configuration

Preset **Windows Desktop** (`export_presets.cfg`) :

- cible `x86_64` ;
- PCK intégré à l'exécutable (`binary_format/embed_pck=true`) ;
- aucune dépendance à une installation de Godot ;
- ressources filtrées : `Data/*.json` inclus, `apk-work/`, `android/`,
  `build/`, `docs/` et `tools/` exclus ;
- métadonnées : `Galaxy Siege 3`, version `0.8.0.0`, société `MyPlayYard`,
  description et mention de reconstruction non commerciale ;
- icône native Windows multi-résolutions dérivée de l'icône d'origine
  (`assets/icons/icon.ico`) ;
- signature de code non activée (aucun certificat fourni).

### 3.2 Tests effectués

L'exécutable final a été copié **seul** dans
`%LOCALAPPDATA%\Temp\gs3_standalone_test\`, sans projet ni PCK externe, puis
lancé deux fois :

| Test | Résultat |
| --- | --- |
| Lancement depuis un dossier ne contenant que l'exe | code 0, fenêtre 1280 × 720 |
| Lancement `--fullscreen` | code 0, image 1920 × 1080 |
| Ouverture du hangar par défaut | capture non vide, rendu complet |
| Partie (`--game`) | capture non vide, vaisseau, armes, décor et HUD |
| Carte (`--map`) | capture non vide, planètes, nœuds et boutons |
| Boutique (`--shop`) | capture non vide, modules et catégories |
| Réglages (`--settings`) | capture non vide, boutons et fond |
| Sauvegarde valide existante | profil relu au lancement |
| JSON principal corrompu | `.bak` restauré, code 0, capture valide |
| Absence de sauvegarde | profil par défaut chargé, code 0 |
| Fermeture après capture | code 0 pour tous les lancements |

Les captures sont produites par les modes CLI des écrans (les mêmes routes que
les boutons du jeu) ; elles ne constituent pas un parcours manuel clic par
clic. Les zones de clic, les combats et la progression sont couverts par les
suites `--verify-hangar-ui`, `--verify-game`, `--verify-enemies` et
`--verify-progress`. Le basculement interactif `F11`/`Alt+Entrée` n'a pas été
piloté au clavier : le mode plein écran a été vérifié au lancement avec
`--fullscreen`.

Captures conservées localement dans `build/validation/` à la date de l'étape
(ce dossier n'est plus présent dans le dépôt courant) :
`windows-standalone.png` (fenêtré), `windows-fullscreen.png`,
`windows-hangar.png`, `windows-game.png`, `windows-map.png`,
`windows-shop.png`, `windows-settings.png`, `windows-corrupt-save.png`,
`windows-fresh-save.png`.

Le test de corruption a été réalisé sur le profil réel après sauvegarde de
celui-ci ; le profil a été restauré à l'identique ensuite. Le test « profil
absent » a également été nettoyé et le profil d'origine restauré.

### 3.3 Contrôles et audio

Le clavier, la souris et les commandes tactiles dessinées sont communs au
projet ; la partie Windows utilise la souris et les touches déjà validées aux
étapes 4 à 7. Les captures montrent le joystick tactile et le bouton retour
Android, qui restent visibles dans la version de bureau comme dans le rendu
d'origine ; ils ne remplacent pas les entrées clavier/souris.

L'audio repose sur les 62 MP3 et les bus `Music`/`SFX` de l'étape 7. La
vérification headless contrôle les identifiants, les transitions et les
volumes, mais **aucune écoute sur haut-parleurs n'a été automatisée**. Les
captures ne permettent pas non plus de mesurer le FPS ou la mémoire.

## 4. Export Android

### 4.1 Configuration

Presets **Android APK** et **Android AAB** :

- package `com.myplayyard.gs3.reconstruction` ;
- `versionName=0.8.0`, `versionCode=800` ;
- `minSdk=24`, `compileSdk=36`, `targetSdk=36` ;
- architectures `arm64-v8a` et `armeabi-v7a` ;
- APK et AAB signés avec la clé de test locale de la machine de build ;
- `allowBackup=false` : aucune sauvegarde cloud Android automatique ;
- aucune permission demandée : pas d'Internet, pas de stockage externe, pas de
  vibration ;
- catégorie jeu, rendu `gl_compatibility`, assets compressés en ETC2/ASTC ;
- orientation paysage `11`, écran immersif, support des tailles d'écran
  small/normal/large/xlarge.

L'APK final a été contrôlé avec `aapt`, `apksigner` et `unzip` ; l'AAB avec
`bundletool 1.18.3` et `jarsigner` :

| Contrôle | Résultat |
| --- | --- |
| `aapt dump badging` | package/version/SDK/label corrects |
| Permissions | aucune |
| Code natif | `arm64-v8a`, `armeabi-v7a` |
| Signature APK | schéma v2 valide, certificat de test RSA 4096 |
| `bundletool validate` | code 0, module `base` valide |
| `jarsigner -verify` | `jar verified`, certificat auto-signé attendu |
| Manifeste AAB | `allowBackup=false`, `isGame=true`, `screenOrientation=11`, `gl_compatibility` |
| Ressources | 804 `.ctex`, police et `Data` identiques à la source |
| Captures de validation | absentes de l'APK/AAB |

Empreinte du certificat APK :
`dc8e639f25d4a91b1c48bd94be5a59339c57f8e4bf4d1036e4e84ad376a41b30`.

### 4.2 Tests Android réalisés et limite d'appareil

Les contrôles de structure, de manifeste, de signature et d'assets sont
réalisés. En revanche, **l'installation, le premier lancement, le tactile, les
interruptions et les performances sur appareil n'ont pas pu être testés** :

- `adb devices` ne liste aucun appareil ;
- aucun émulateur et aucun AVD ne sont installés ;
- la virtualisation matérielle n'est pas disponible sur cette machine
  (`HypervisorPresent=False`), donc un émulateur Android ne serait pas
  exploitable ;
- l'APK livrable ne contient volontairement pas de bibliothèques x86/x86_64.

Le code Android correspondant est néanmoins commun et compilé :

- `InputEventScreenTouch` est traité dans les overlays du hangar, de la carte,
  de la boutique, des réglages et de la partie ;
- les zones interactives de jeu font 62 × 52 unités scène ou plus (boutons de
  carte, boutique et réglages), agrandies avec l'écran ; les cartes de modules
  et le joystick sont plus grands ;
- le bouton retour Android remonte au hangar depuis les menus et revient au
  hangar depuis une partie ; depuis le hangar, il quitte le jeu ;
- les notifications de pause Android mettent l'arbre en pause après sauvegarde
  de l'écran ; la reprise relance le traitement ;
- un debounce de 250 ms évite le double traitement du retour.

### 4.3 Signature et distribution

Le keystore de release utilisé pour cette validation est un **keystore de
test local**, situé hors du dépôt et protégé par un mot de passe non versionné.
Il ne doit pas être utilisé pour une publication Google Play : il faut créer
un upload key de production, conservé par le propriétaire, puis rejouer les
exports. L'APK est installable avec ce certificat de test sur un appareil
acceptant les sources inconnues ; l'AAB est structurellement valide mais ne
constitue pas encore un paquet de publication signé par une identité de
production.

## 5. Compatibilité entre plateformes

- **Même projet, mêmes données** : le PCK Windows et l'APK sont générés depuis
  le même arbre Godot et les mêmes `Data/*.json`. Le hash de
  `Data/levels.json` est identique.
- **Mêmes règles** : aucun code conditionnel de gameplay n'a été ajouté ; les
  seules différences sont les entrées (souris/clavier contre tactile), le
  bouton retour, la pause, l'orientation et le format de texture.
- **Mêmes assets** : 766 sprites, même police, mêmes 62 sons.
- **Différence de compression** : Android importe en ETC2/ASTC ; Windows
  utilise S3TC/BPTC. Les pixels sources sont identiques ; une différence de
  compression GPU peut produire des nuances légères, sans changement de
  contenu.
- **Sauvegardes** : même schéma JSON et même code d'écriture sur les deux
  plateformes. Seul le chemin `user://` est résolu par le système
  (répertoire de données de l'utilisateur sous Windows, stockage privé de
  l'application sous Android). Aucune synchronisation cloud.
- **Pas de fonctionnalité exclusive** : les menus, la carte, la boutique, les
  réglages, la partie et la progression sont présents dans les deux builds.
  Les contrôles tactiles dessinés restent visibles sous Windows, comme dans
  le rendu de référence.

## 6. Sauvegardes et données utilisateur

Fichiers :

| Fichier | Rôle |
| --- | --- |
| `user://galaxy_siege_ship.json` | vaisseau, modules, ressources, progression, essais, score |
| `user://galaxy_siege_ship.json.tmp` | écriture atomique en cours |
| `user://galaxy_siege_ship.json.bak` | dernière sauvegarde complète |
| `user://galaxy_siege_audio.json` | volumes et activation musique/effets |

Le format est le même sur Windows et Android (`schema: "gs3.ship/1"`). La
lecture essaie le fichier principal puis `.bak` ; une sauvegarde incohérente
est refusée et le profil de secours est utilisé. L'écriture passe par `.tmp`
puis un remplacement, ce qui évite un JSON tronqué en cas de coupure.

Tests :

- `--verify-progress` couvre la sauvegarde, le rechargement et la validation
  (21 + 2 vérifications) ;
- le test réel Windows avec un JSON principal invalide a restauré `.bak` ;
- le test réel sans fichier a chargé le profil par défaut et le jeu a démarré
  normalement ; le fichier n'est créé qu'à la première sauvegarde d'état ;
- Android utilise le même code mais n'a pas pu être exécuté sur appareil.

Aucune sauvegarde cloud, aucun compte et aucune synchronisation ne sont
introduits.

## 7. Performance et stabilité

Optimisations déjà en place, sans modifier le rendu :

- textures importées et chargées à la demande, pas de chargement de tous les
  PNG dans des nœuds séparés ;
- catalogue audio borné : un lecteur par identifiant d'effet, deux lecteurs de
  musique, pas de nœud audio créé par frame ;
- effets visuels légers, retirés à la fin de leur durée de vie ;
- aucun changement de règle, de cadence ou de portée pour « accélérer » le jeu.

Contrôles disponibles :

- 214 vérifications de partie et 247 d'ennemis, dont le cycle de vie et les
  performances structurelles ;
- captures stables en 1280 × 720 et 1920 × 1080 sur Windows ;
- sessions de capture courtes, sans fuite visible ni erreur bloquante.

**Non mesuré** : FPS instrumenté, mémoire résidente, temps de chargement
compté, consommation énergétique, chauffe et sessions longues. Ces mesures
demandent un appareil Android réel et un outil de profilage ; elles restent à
faire avant une diffusion grand public.

## 8. Problèmes rencontrés et corrections

| Problème | Correction |
| --- | --- |
| Assets de `apk-work/` absents du PCK/APK | copie versionnée dans `assets/`, helpers `App.load_texture/load_image` |
| Capture Windows vide, erreurs d'ouverture de police/sprites | assets copiés et chemins d'export corrigés |
| Export Android : `Release keystore incorrectly configured` | chemins du fichier d'environnement en forward slashes |
| Godot signalait `ETC2/ASTC` requis pour Android | `textures/vram_compression/import_etc2_astc=true` |
| Template Android introuvable | extraction dans `android/build`, marqueur `android/.build_version` |
| Export Android bloqué après `[DONE] export` | `GRADLE_OPTS=-Dorg.gradle.daemon=false` ; le processus se termine alors avec le code 0 |
| Captures de validation importées dans le projet | `build/*` ajouté aux filtres d'exclusion des trois presets |
| Retour Android pouvant être traité deux fois | debounce de 250 ms |
| Pause/reprise Android | sauvegarde de l'écran puis pause de l'arbre, reprise au retour |
| Démarrage dans le viewer au lieu du jeu | démarrage normal sur le hangar ; viewer conservé via `--viewer`/`--scene=` |
| Icône Godot par défaut | icônes Reborn générées par IA, icône native Windows |

## 9. Reproduction des exports

### 9.1 Prérequis

- Godot **4.7.2** avec les templates d'export Windows et Android installés ;
- JDK 21, Android SDK platform 36, build-tools 36.1.0, NDK 29.0.14206865,
  CMake 3.10.2.4988404 ;
- template de build Android installé dans `android/build` (dossier ignoré par
  Git) ;
- Python 3 avec Pillow pour les icônes et la synchronisation des assets ;
- une clé de signature Android **hors dépôt** et un fichier d'environnement
  non versionné.

### 9.2 Assets reproductibles

Depuis la racine du projet :

```bash
python tools/sync_export_assets.py
python tools/build_export_icons.py
```

Le premier script copie les 766 PNG et la police depuis `apk-work/` ; le
second génère les icônes Windows et Android depuis l'icône originale générée
par IA `docs/art-sources/icon_reborn_1024.png` (voir
`docs/ART-INSPIRATION-APK.md`). Les fichiers d'origine ne sont jamais
modifiés.

### 9.3 Signature Android

Créer ou fournir un keystore hors du dépôt, puis définir les trois variables
attendues par Godot :

```bash
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="/chemin/absolu/gs3-release.keystore"
export GODOT_ANDROID_KEYSTORE_RELEASE_USER="alias"
export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="mot-de-passe"
```

Exemple de création d'un keystore **de test** (ne pas versionner) :

```bash
keytool -genkeypair -v \
  -keystore "$GODOT_ANDROID_KEYSTORE_RELEASE_PATH" \
  -alias "$GODOT_ANDROID_KEYSTORE_RELEASE_USER" \
  -keyalg RSA -keysize 4096 -validity 10000 \
  -dname "CN=Galaxy Siege 3 Reconstruction, O=MyPlayYard, C=FR"
```

Ne jamais écrire le mot de passe, le keystore ou `signing.env` dans Git.

### 9.4 Commandes d'export

Environnement Git Bash sous Windows :

```bash
export JAVA_HOME="/c/Program Files/Java/jdk-21"
export ANDROID_HOME="$LOCALAPPDATA/Android/Sdk"
export ANDROID_SDK_ROOT="$ANDROID_HOME"
export GRADLE_OPTS="-Dorg.gradle.daemon=false"

GODOT="${GODOT:-godot}"

"$GODOT" --headless --language en --path . \
  --export-release "Windows Desktop" build/windows/GalaxySiege3.exe

"$GODOT" --headless --language en --path . \
  --export-release "Android APK" build/android/GalaxySiege3-0.8.0.apk

"$GODOT" --headless --language en --path . \
  --export-release "Android AAB" build/android/GalaxySiege3-0.8.0.aab
```

`GRADLE_OPTS=-Dorg.gradle.daemon=false` est important : sans cette option,
Godot peut rester en attente après avoir écrit `[DONE] export` alors que
l'artefact est déjà produit.

### 9.5 Vérifications après build

```bash
export ANDROID_HOME="$LOCALAPPDATA/Android/Sdk"
APK=build/android/GalaxySiege3-0.8.0.apk
AAB=build/android/GalaxySiege3-0.8.0.aab

"$ANDROID_HOME/build-tools/36.1.0/aapt.exe" dump badging "$APK"
"$ANDROID_HOME/build-tools/36.1.0/apksigner.bat" verify --verbose --print-certs "$APK"
java -jar "$LOCALAPPDATA/Temp/godot_export_setup/bundletool.jar" validate --bundle="$AAB"
"/c/Program Files/Java/jdk-21/bin/jarsigner.exe" -verify -certs "$AAB"

unzip -l "$APK" | grep -c '\.ctex$'       # 804
unzip -p "$APK" assets/Data/levels.json | sha256sum
sha256sum Data/levels.json
sha256sum build/windows/GalaxySiege3.exe "$APK" "$AAB"
```

Les captures de `build/validation/` ne doivent pas apparaître dans les
archives (filtre `build/*`). Le bureau Windows peut être testé en copiant
seulement `GalaxySiege3.exe` dans un dossier vide.

### 9.6 Checklist de validation

- [x] Version Windows compilée, autonome, ressources intégrées ;
- [x] fenêtre et plein écran testés par captures ;
- [x] cinq écrans parcourus par captures (hangar, jeu, carte, boutique,
      réglages) ;
- [x] 935 vérifications logiques sans échec (photo de l'étape 8 ; état courant : 2 639) ;
- [x] sauvegarde, secours `.bak` et profil neuf testés sous Windows ;
- [x] APK compilé, signé, manifeste et assets vérifiés ;
- [x] AAB compilé, signé et validé par `bundletool` ;
- [x] aucun secret, keystore ou binaire dans Git ;
- [ ] installation et parcours tactile Android sur appareil ;
- [ ] écoute audio réelle, FPS, mémoire et chauffe Android ;
- [ ] signature de production et publication Google Play.

## 10. Limites restantes

1. **Android non exécuté** : aucun appareil ni émulateur disponible, et pas de
   virtualisation matérielle. L'APK est installable en théorie (minSdk 24,
   ARM 64/32) mais l'installation réelle reste à valider.
2. **Signature Android de test** : l'APK/AAB ne sont pas signés avec une
   identité de production. Un upload key Play est requis avant distribution.
3. **Windows non signé** : SmartScreen peut afficher un avertissement.
4. **Parcours humain complet non automatisé** : les tests couvrent les règles,
   les combats, les écrans et les captures, mais pas une session manuelle
   intégrale ni l'écoute de chaque son.
5. **Performances non instrumentées** : aucun FPS/mémoire/chauffe mesuré sur
   appareil ; les tests structurels et les captures ne remplacent pas un
   profilage.
6. **Fidélité héritée** : les limites documentées aux étapes précédentes
   restent valables (3 textures sans sprite, niveaux 2–10 calculés avec la
   variante B du RNG AS3, textes/assemblages du viewer statique).
7. **Pas de synchronisation cloud** : volontaire, conformément à la demande ;
   `allowBackup=false` sur Android.

L'étape 9 (audit final et comparaison avec le jeu original) n'est pas
commencée : les exports doivent d'abord être validés sur un appareil Android
réel et, si nécessaire, avec une identité de signature de production.
