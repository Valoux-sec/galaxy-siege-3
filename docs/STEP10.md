# Étape 10 — revisite critique et consolidation finale

**Version consolidée : `0.10.0-step10`** — Godot 4.7.2.stable — 1er décembre 2026.

## 1. Objet et méthode

Cette étape ne part pas du principe que les validations précédentes étaient
complètes. Le projet a été relu dans son ensemble, puis confronté à nouveau à
trois sources :

1. les classes ActionScript décompilées et les JSON extraits de l'APK ;
2. les scènes originales rendues par `SceneView` et les captures réelles ;
3. les suites Godot et les binaires Windows/Android effectivement produits.

La revisite a privilégié les questions qui n'avaient pas reçu de réponse
précise : écrans réellement routés, conditions exactes des trophées, lecture
transactionnelle d'une sauvegarde, retour entre écrans, état après la fin du
jeu et contenu réel des exports.

**Verdict :** la version Windows 0.10.0 est consolidée au niveau testé. La
version Android est construite et contrôlée statiquement, mais **toujours pas
exécutée** sur appareil ou émulateur. La reproduction n'est pas déclarée
intégralement fidèle : les différences restantes sont listées au § 5.

## 2. Découvertes et corrections

### 2.1 Écrans originaux réellement absents

Les symboles `mainMenu`, `trophyRoom` et `winroom` existaient déjà dans les
données et les textures, mais aucune route ne les affichait. Ils sont
désormais construits à partir de la scène extraite, avec une couche
interactive qui reprend les rectangles de `Data/scenes.json` :

- `scenes/main_menu.tscn` — décor et logo originaux, quatre boutons
  (Continuer, Trophées, Réglages, More games), niveau courant affiché ;
- `scenes/trophies.tscn` — cinq trophées, verrous, compteurs, flèches de
  défilement et panneau de description ;
- `scenes/winroom.tscn` — félicitations, « Galaxy is saved », remerciement et
  bouton de fermeture.

Le démarrage normal passe maintenant par `main_menu`, comme `MainMenu.as`.
Les options `--main-menu`, `--trophies` et `--winroom` permettent de les
vérifier directement. Le retour du hangar mène au menu au lieu de fermer
l'application.

### 2.2 Trophées : conditions et compteurs

`SAVE20` était validé au premier sauvetage de ressource. C'était faux :
`Resource.as` appelle `AchievementButton.giveIt("SAVE20")` à chaque ressource
sauvegardée et `Data/scenes.json` fixe `countToGive=10`. Le profil conserve
maintenant un compteur `achievementCounts`, et le trophée n'est validé qu'au
dixième sauvetage.

`KILL3BOSS` (cible 3), `WINNER` et les autres trophées utilisent la même
règle de seuil et de compteur figé. `KILL3BOSS` est validé à la victoire de
niveau ; l'AS3 le valide dans `AlienHeart.onDie`, et chaque niveau reconstruit
a effectivement un cœur comme objectif unique, donc le comportement de jeu
normal est équivalent. `WINNER` est validé à l'ouverture de `winroom`.

### 2.3 Sauvegarde transactionnelle

`ShipState.from_dict()` construisait directement l'état courant : un module
invalide rencontré au milieu de la liste pouvait laisser un profil
partiellement chargé. La lecture construit désormais un candidat complet,
valide les modules, les coordonnées, les emplacements et les identifiants,
puis adopte le candidat seulement en cas de succès. Un échec ne modifie plus
le profil en mémoire.

La récupération `.bak` persistante et la réécriture atomique de l'étape 9 sont
conservées. Les tests couvrent un module de type inconnu, une cellule
invalide, un JSON invalide et le maintien de l'état antérieur.

### 2.4 Navigation et petits défauts

- `Router.history` est plafonné à 32 entrées pour éviter une croissance
  indéfinie pendant les changements d'écran répétés.
- `SettingsScreen` accepte `returnRoute` : ouvert depuis le menu, il y
  retourne ; ouvert depuis le hangar, il revient au hangar.
- Le bouton retour du hangar sauvegarde puis ouvre le menu principal.
- L'annulation d'un glisser de conteneur remet aussi `_container_down` à faux,
  ce qui évite un état d'appui collant après une interruption.
- `SceneView` peut masquer un nœud par chemin hiérarchique. C'était nécessaire
  car `trophyRoom` réutilise le nom `container` à deux niveaux : masquer la
  rangée de trophées sans effacer le fond de la `DescriptionPane`.

### 2.5 Ce qui a été examiné et volontairement laissé

- **`GameplayScene.reset()` / `winroom`** : le `WinRoom.as` original appelle
  `GameplayScene.reset()`, qui vide la progression de partie et recharge un
  hangar neuf ; les trophées permanents survivent. La reconstruction valide
  `WINNER`, sauvegarde puis revient au menu **sans effacer le profil**. Cette
  différence est conservative et documentée ; l'automatiser détruirait un
  profil sans confirmation et n'a pas été improvisé dans cette passe.
- **`KILL3BOSS`** n'est pas branché sur un signal `boss_destroyed` distinct ;
  il est validé au gain, ce qui revient au même tant que le cœur est
  l'objectif de chaque niveau. La dépendance exacte à l'événement est notée
  dans le registre.
- **`details`, `recordsRoom`, `craft`** restent non reconstruits.
- **IAP**, classement Google Play, paquets de cristaux et niveaux de modules
  11–20 restent hors périmètre.
- Les animations de notification de trophée (toile d'étoiles, défilement
  automatique, `showAnimationSound`) ne sont pas rejouées ; l'écran et les
  interactions de base le sont.

### 2.6 Champ de force des boucliers (3 décembre 2026)

Le joueur a confirmé le comportement perçu en jeu : le **rond entier** du
bouclier (types 20/40) bloque les tirs et les renvoie, et pas seulement
quand un tir vise le module. `GameProjectile` intercepte donc tout projectile
ennemi qui entre dans le disque, le place sur le cercle, inverse sa vitesse
vers l'extérieur et le laisse s'éloigner ; le bouclier encaisse les dégâts par
son propre `ShipModuleTarget` (réduction des cabines 2 comprise), ce qui
consomme ses PV et déclenche l'arc `shield_f` du côté de l'attaquant ainsi que
le son d'impact. Un tir déjà renvoyé n'est plus bloqué, et un tir qui passe à
côté du rond touche normalement son module. Le rayon est celui du rendu
(`shield_field_radius`, plancher 24 px), donc l'écran ne peut pas afficher un
champ plus petit ou plus grand que la zone réellement bloquante.

Les rayons de boss et les aliens accrocheurs (`AlienSpy`) ne sont pas des
projectiles et ne sont pas interceptés par le champ.

Contrôles après ce correctif : `--verify-game` **276 / 276** et
`--verify-enemies` **876 / 876**, 0 échec. Le tableau du § 3 reste la photo
du 1er décembre (216 et 247 contrôles).

## 3. Vérifications réellement exécutées

| Contrôle | Résultat |
| --- | ---: |
| `--verify-data` | 12 JSON, 0 référence non résolue |
| `--verify-ship` | 160 / 160 |
| `--verify-hangar-ui` | 26 / 26 |
| `--verify-game` | 216 / 216 |
| `--verify-enemies` | 247 / 247 |
| `--verify-audio` | 84 / 84 |
| `--verify-generators` | 72 / 72 |
| `--verify-progress` | 149 / 149 |
| `--verify-screens` | 18 / 18 |
| **Total logique** | **972 / 972, 0 échec** |
| `--audit-levels` | **128 / 128 niveaux, 0 échec** |
| Audit agrégé des niveaux | **1 408 contrôles** (`128 × 11`) |
| Comparaison statique | **11 / 11 scènes** sous les seuils |
| Windows 0.10.0 | exe lancé, menu par défaut, 8 routes capturées |
| Résolutions Windows | 1280×720, 800×600, 1920×1080 |
| Android | APK/AAB construits et contrôlés statiquement ; **aucune exécution** |

Les deux erreurs `Parse JSON failed` de `--verify-progress` sont produites par
les tests de corruption et attendues. Les avertissements ObjectDB de
`--verify-game` (161) et `--verify-screens` (6) proviennent des fixtures de
test ; l'audit des 128 niveaux se termine sans fuite.

### Captures inspectées

- `docs/renders/step10/main-menu.png`
- `docs/renders/step10/trophies.png`
- `docs/renders/step10/winroom.png`
- captures du binaire dans `build/validation/` : menu aux trois résolutions,
  démarrage par défaut, hangar, carte, boutique, réglages, jeu, trophées et
  `winroom`.

Les captures montrent le menu complet, les quatre boutons, les cinq trophées
(dont quatre visibles et le cinquième accessible par défilement), le panneau
de description et l'écran final. L'état **déverrouillé** d'un trophée n'a pas
été capturé sur le profil réel ; il est couvert par `--verify-screens`
(`WINNER` sélectionné) mais pas par une capture.

## 4. Versions consolidées

| Artefact | Taille | SHA-256 |
| --- | ---: | --- |
| `build/windows/GalaxySiege3.exe` | 120 953 976 o | `79b7905b517ba05848b88580f851d333ade426652337aa115e1c0e464c232964` |
| `build/android/GalaxySiege3-0.10.0.apk` | 161 775 388 o | `ad56fee1caf8a7eea4ef1780ac9b9ff16c550d9acabb6f72966c22b831e73b1e` |
| `build/android/GalaxySiege3-0.10.0.aab` | 64 030 157 o | `faa42be14f5a3ed406e6de83eb95e485dfe034ff8c06617e02260d64aac9d86d` |

Version Windows `0.10.0.0` vérifiée dans les propriétés du fichier. APK :
`versionName 0.10.0`, `versionCode 1000`, `minSdk 24`, `targetSdk 36`,
architectures `arm64-v8a` et `armeabi-v7a`. L'APK contient 804 textures
`.ctex`, le `Data/levels.json` source et aucun dossier de documentation,
`build`, `apk-work`, `android` ou secret.

L'APK et l'AAB sont signés avec la clé de **test**
`CN=Galaxy Siege 3 Reconstruction, OU=Build, O=MyPlayYard, C=FR`
(SHA-256 `dc8e639f25d4a91b1c48bd94be5a59339c57f8e4bf4d1036e4e84ad376a41b30`).
Ce n'est pas une identité de production Google Play.

Les anciennes versions 0.9.0 sont conservées (`GalaxySiege3-0.9.0.exe`,
`GalaxySiege3-0.9.0.apk`, `GalaxySiege3-0.9.0.aab`) pour revenir à un état
fonctionnel.

## 5. Différences restantes avec l'original

### Différences fonctionnelles

1. `details`, `recordsRoom` et `craft` ne sont pas reconstruits ; `mainMenu`,
   `trophyRoom` et `winroom` le sont désormais.
2. Le `reset` final de `GameplayScene` n'est pas appliqué par `winroom`.
3. IAP, paquets de cristaux, publicité récompensée et classement Google Play
   sont absents ou remplacés par une explication honnête.
4. Les niveaux de modules 11–20 ne sont pas proposés.
5. Les animations de trophée (auto-défilement, étoiles, son de révélation) et
   les notifications Android ne sont pas reproduites.
6. Le sélecteur de langue EN/RU reste absent.
7. Le retour depuis `winroom` va au menu ; l'original ferme les scènes et
   réinitialise la partie.
8. La carte se parcourt par pas, pas par défilement continu.
9. Les récompenses de fin de niveau sont choisies dans une interface
   reconstruite, pas dans le panneau exact de l'APK.

### Approximations de fidélité

10. Terrain procédural Godot (fBm) différent du Perlin Flash exact.
11. RNG AS3 : la variante de débordement uint reste A/B, non confirmée par
    une exécution de référence.
12. Intérieurs de boss, certaines frames et trajectoires de faisceaux/rayons
    sont reconstruits à partir des données, pas comparés à une vidéo.
13. `GlowFilter` Flash est approximé par shader.
14. Trois textures sans sprite et une animation sans sprite restent des
    avertissements de données non bloquants.

### Validation impossible dans cet environnement

- Android réel : `adb devices` est vide, aucun émulateur utilisable et
  `HypervisorPresent=False`. Tactile, paysage, pause/reprise, bouton Retour,
  mémoire, chauffe et performances ne sont pas testés.
- Aucune vidéo originale de gameplay : timings, difficulté et trajectoires ne
  peuvent pas être comparés temporellement.
- Aucune écoute intégrale des 62 MP3 ; 9 sons restent non exercés.
- Pas de session humaine complète ni de 128 parties manuelles.
- Pas de profilage FPS/mémoire Windows ou Android.

## 6. Non-régression et rollback

Les suites listées au § 3 ont été exécutées après les dernières corrections de
code, avant les exports. Les nouveaux écrans ont ensuite été vérifiés dans le
binaire Windows 0.10.0, et les paquets Android ont été contrôlés par `aapt`,
`apksigner`, `bundletool` et `jarsigner`.

Le détail des contrôles et des commandes est dans
[`audit/STEP10-REGRESSION.md`](audit/STEP10-REGRESSION.md). Le registre des
découvertes est dans
[`audit/STEP10-REGISTRY.md`](audit/STEP10-REGISTRY.md).

## 7. Conclusion

La reconstruction dispose maintenant de ses trois écrans manquants les plus
visibles, de trophées correctement comptés et d'une lecture de sauvegarde
transactionnelle. Elle reste une **reconstruction Windows jouable et
testée**, avec une version Android **construite mais non validée en
exécution**, et une parité imparfaite sur les écrans secondaires, l'IAP, les
modules avancés et les animations de récompense.

La version `0.10.0-step10` est la référence stable de cette phase. Elle ne
doit pas être présentée comme un portage Android validé ni comme une copie
pixel-perfect de l'APK original.
