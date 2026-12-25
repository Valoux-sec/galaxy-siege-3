# Galaxy Siege: Reborn — notices tierces et provenance des assets

Mise à jour : 25 décembre 2026.

Ce dépôt contient deux familles d'assets très différentes :

1. des assets propres au projet ou sous licence libre compatible avec un usage
   commercial (créations originales, VFX Free Pack CC0, police Days One OFL,
   65 MP3 CC0) ;
2. des ressources encore héritées d'APK commerciaux (Galaxy Siege 3, Galaxy
   Siege 2, Space Arena), qui restent la propriété de leurs ayants droit et ne
   sont pas redistribuables sans autorisation.

Le dépôt distant `Valoux-sec/galaxy-siege-3` est **public** au 22 décembre
2026. Cette exposition ne vaut aucune autorisation de redistribution : les
ressources commerciales décrites ci-dessous restent tous droits réservés.
Depuis le 22 décembre 2026, les dossiers d'étude `apk-work/`, `apk2-work/`,
`space-arena-assets/`, l'APK `galaxy-siege-3.apk` et les outils `tools/ffdec/`
et `tools/jadx/` ne sont plus suivis par Git (copies locales hors dépôt,
ajoutées à `.gitignore`) ; `tools/apktool.jar` n'est plus suivi depuis le
23 décembre 2026. **L'historique Git les contient toujours** et doit être
réécrit ou recréé avant publication.

## 1. Synthèse

| Élément | Auteur / origine | Licence | Emplacement |
| --- | --- | --- | --- |
| VFX Free Pack (22 effets) | CodeManu (créé avec SpriteMancer) | **CC0 1.0 Universal** (domaine public) | Notice `VFX Free Pack/README.md` ; contenu source retiré du dépôt le 25 décembre 2026 (96,6 Mo) |
| Feuilles VFX dérivées | Conversions de 5 effets du VFX Free Pack | **CC0 1.0 Universal** | `assets/sprites/vfx/` |
| Audio (65 MP3) | 47 effets : Kenney *Sci-Fi Sounds* ; 18 musiques : 7 pages OpenGameArt (MintoDog, mrpoly, setaiso, yd, Centurion_of_war, rubberduck) ; remplacés le 21 décembre 2026 | **CC0 1.0 Universal** | `assets/audio/` |
| Galaxy Siege 3 (APK 1.1.0) | MyPlayYard, package `com.myplayyard.gs3` | **Tous droits réservés**, aucune licence accordée | Restes dans `assets/sprites/decompiled/` (162 PNG) et `assets/sprites/hd/` (359 PNG) ; les 53 PNG et le manifeste de `assets/sprites/hd_buttons/` sont des créations originales depuis le 23 décembre 2026 (`tools/build_original_buttons.py`) ; les 13 JSON `Data/` ont été reformulés le 22 décembre 2026 (`reborn.*`, 0 dérivé listé) ; `galaxy-siege-3.apk` et `apk-work/` en copie locale non suivie |
| Galaxy Siege 2 (APK 1.2.25) | MyPlayYard, package `air.air.galaxysiege2.myplayyard.com` | **Tous droits réservés**, aucune licence accordée | `apk2-work/` en copie locale non suivie, `docs/GALAXY-SIEGE-2.md` |
| Space Arena 3.35.0 | HeroCraft, package `com.herocraft.game.free.spaceshipbattles` | **Tous droits réservés**, aucune licence accordée | `space-arena-assets/` en copie locale non suivie |
| Planètes de carte et de fiche (`Pic_mapStar`) | Images originales générées par IA (Freebuff) le 19 décembre 2026 | **Originales**, aucune licence tierce | `assets/sprites/hd/DefineSprite_568_Pic_mapStar/1..7.png`, sources `docs/art-sources/p1..p7.jpg` |
| Icône Galaxy Siege Reborn | Image originale générée par IA (Freebuff) le 19 décembre 2026 | **Originale**, aucune licence tierce | `assets/icons/*`, source `docs/art-sources/icon_reborn_1024.png` |
| Police Days One | Jovanny Lemonad | **SIL Open Font License 1.1** | `assets/fonts/DaysOne-Regular.ttf`, `assets/fonts/OFL-DaysOne.txt` |
| Atlas de police bitmap (texture 16) | Days One (OFL 1.1), généré par `tools/build_original_font_atlas.py` le 22 décembre 2026 (153 glyphes, 1025 × 456) | **SIL Open Font License 1.1** | `assets/sprites/decompiled/DefineSprite_181_Font_clip_title/1.png`, `Data/fonts.json` |
| Police `172_Days.ttf` | Extraite de Galaxy Siege 3 (MyPlayYard) | **Tous droits réservés** | `apk-work/extract/data/fonts/172_Days.ttf` (source locale) ; `assets/fonts/172_Days.ttf` **retiré** le 21 décembre 2026 |
| Sprites Phase 2 (36) | 3 images IA + 33 sprites procéduraux (`tools/build_original_sprites.py`), 21-22 décembre 2026 | **Originales**, aucune licence tierce | `assets/sprites/base.png`, `backgroundhangar.png`, `fonddujeu.png`, ennemis, nébuleuses, tourelles |
| Tuiles et décors spatiaux (Phase 5) | 12 PNG procéduraux (`tools/build_original_world_art.py`) + 3 replis 1x des planètes IA (`tools/build_background_planets.py`), 22 décembre 2026 | **Originales**, aucune licence tierce | `Tiles_s1..s4`, `Space_StarB_pic`, `Space_StarF_pic`, `Space_p1..p3` (HD et décompilés) |
| Kits du projet | Châssis, kits tourelles 60/61/62, lance-roquettes, boucliers, réservoirs, pince, aimants, coque alien, module détruit, cabine | **Originaux** (outils du dépôt ou art fourni au projet) | `assets/sprites/*.png`, `assets/sprites/turrets/` |
| Outils de développement | FFDec, JADX, apktool, Godot Engine | GPLv3, Apache 2.0, Apache 2.0, MIT | Copies locales non suivies : `tools/ffdec/`, `tools/jadx/`, `tools/apktool.jar`, `tools/godot/` |

## 2. VFX Free Pack — CC0 1.0

- **Auteur** : CodeManu — <https://codemanu.itch.io/>
- **Pack** : *Free VFX Asset Pack* / *VFX Free Pack*
- **Sources** :
  - <https://codemanu.itch.io/vfx-free-pack>
  - <https://opengameart.org/content/free-vfx-asset-pack>
- **Outil de création** : SpriteMancer — <https://codemanu.itch.io/spritemancer>
- **Licence** : CC0 1.0 Universal (domaine public). Texte complet dans
  [`licenses/CC0-1.0.txt`](licenses/CC0-1.0.txt).
- **Conditions** : usage personnel et commercial autorisé, modification et
  redistribution autorisées, aucun crédit obligatoire. Crédit apprécié :
  « VFX by CodeManu (CC0 1.0) ».
- **Contenu source** : 22 effets, versions 30 fps et 60 fps, images PNG
  (frames et spritesheets), GIF et projets SpriteMancer `.smp`. Ce contenu
  (96,6 Mo) a été retiré du dépôt le 25 décembre 2026 pour réduire sa taille ;
  seul ce README de provenance et de licence subsiste dans
  `VFX Free Pack/`.
- **Utilisation dans le jeu** : cinq effets sont convertis en feuilles dans
  `assets/sprites/vfx/` :
  - `small_hit.png` ← `Effect_SmallHit` (28 frames) ;
  - `big_hit.png` ← `Effect_BigHit` (22 frames) ;
  - `effect_impact.png` ← `Effect_Impact` (60 frames) ;
  - `explosion_1.png` ← `Effect_Explosion` (52 frames) ;
  - `explosion_2.png` ← `Effect_Explosion2` (52 frames).
- **Exports** : le dossier source n'est plus présent dans le dépôt (seul
  son README reste, exclu des presets release Windows et Android par
  `VFX Free Pack/*` dans `export_presets.cfg`). Les feuilles dérivées
  `assets/sprites/vfx/*` sont embarquées dans les builds.
- **Notice locale** : [`VFX Free Pack/README.md`](VFX%20Free%20Pack/README.md)
  et [`assets/sprites/vfx/README.md`](assets/sprites/vfx/README.md).

### Audio CC0 (65 MP3)

Les 65 fichiers de `assets/audio/` ont été remplacés le 21 décembre 2026 par
des sons et musiques sous **CC0 1.0** issus de packs Kenney et OpenGameArt.
Aucun son de Galaxy Siege 3 n'est embarqué. Le mapping complet fichier par
fichier, les découpes, les URL, les empreintes SHA-256 et les corrélations
audio sont dans [`docs/art-sources/README.md`](docs/art-sources/README.md)
(section « Audio CC0 — mapping des 65 MP3 ») :

- 47 effets sonores : Kenney *Sci-Fi Sounds* (25 fichiers OGG sources),
  <https://kenney.nl/assets/sci-fi-sounds> ;
- 18 musiques : OpenGameArt, 7 pages CC0 — MintoDog (*Space Adventure*,
  *Space Boss Battle*), mrpoly (*Space Music*), setaiso (*Space ships - sounds
  and background music*), yd (*Galactic Temple*), Centurion_of_war (*Space
  Echo*), rubberduck (*60 CC0 Sci-Fi SFX*).

`Data/sounds.json` ne contient que les métadonnées de jeu. Aucune attribution
n'est obligatoire (CC0) ; crédit apprécié aux auteurs et à Kenney.

## 3. Ressources extraites de l'APK commercial Galaxy Siege 3

- **Jeu original** : Galaxy Siege 3, MyPlayYard.
- **APK source** : `galaxy-siege-3.apk` (20 469 242 octets, SHA-256
  `d4ae69073b832fca04c5911858b3b122bba469dcae4968a358395499575e06c7`),
  package `com.myplayyard.gs3`, version 1.1.0, runtime Adobe AIR. Copie locale
  non suivie par Git depuis le 22 décembre 2026.
- **Contenu extrait** : `apk-work/` (classes ActionScript décompilées, sprites,
  formes, sons, polices, données d'éditeur ; copie locale non suivie),
  `assets/` (restes : sprites décompilés, HD et boutons HD), `Data/` (13 JSON
  reformulés le 22 décembre 2026 dans le schéma projet `reborn.*` ; noms de
  symboles et métadonnées d'extraction remplacés, règles de jeu conservées),
  `docs/ASSET-INVENTORY.md` et les autres documents de comparaison.
- **Droits** : toutes les ressources originales restent la propriété de
  MyPlayYard et de leurs ayants droit. **Aucune licence n'est accordée** pour
  les redistribuer, les publier ou les vendre.
- **Usage autorisé dans ce dépôt** : usage privé, étude et interopérabilité
  uniquement. Le dépôt distant étant public, ne pas y ajouter de nouveaux
  APK, AAB, EXE, archives ou assets extraits, et ne pas les diffuser sur un
  store, un site public ou un service de partage sans autorisation écrite des
  ayants droit. Des builds ou archives déjà publiés doivent être retirés.
- **Icônes d'application** : `assets/icons/*` (`.ico`, PNG 192/200, fond et
  avant-plan adaptatifs) ne dérivent plus de l'APK depuis le 19 décembre 2026 :
  elles sont reconstruites depuis l'icône originale générée par IA
  `docs/art-sources/icon_reborn_1024.png` (voir §1).
- **Exceptions dans `assets/`** (tout le reste des dossiers `decompiled/` et
  `hd/` est encore hérité de l'APK ; `hd_buttons/` est entièrement original
  depuis le 23 décembre 2026) :
  - `assets/sprites/hd_buttons/**` : 53 PNG + `manifest.json` générés par
    `tools/build_original_buttons.py` le 23 décembre 2026 (boutons originaux à
    coins vifs, aucune licence tierce) ;
  - `assets/sprites/vfx/*` : VFX Free Pack, CC0 1.0 (voir §2) ;
  - `assets/fonts/DaysOne-Regular.ttf` : police Days One, OFL 1.1 (voir §5) ;
  - `assets/sprites/decompiled/DefineSprite_181_Font_clip_title/1.png` :
    atlas de glyphes Days One généré par `tools/build_original_font_atlas.py`
    (OFL 1.1, voir §5) ;
  - `assets/icons/*` : icône Galaxy Siege Reborn originale générée par IA
    (voir §1) ;
  - `assets/sprites/hd/DefineSprite_568_Pic_mapStar/1..7.png` : planètes
    originales générées par IA, inspirées de Space Arena sans reprise de
    pixels (voir §1 et `docs/ART-INSPIRATION-APK.md`) ;
  - `assets/sprites/hd/fonddujeu_hd.webp` et
    `assets/sprites/hd/backgroundhangar_hd.webp` : versions 3× des fonds
    originaux `fonddujeu.png` et `backgroundhangar.png` (IA, 21 décembre 2026),
    régénérées le 23 décembre 2026 depuis les sources mises à jour le 22 décembre 2026 ;
  - `assets/video/loading.ogv` : **retiré** le 21 décembre 2026 (fichier et
    `.uid` supprimés). L'écran de chargement affiche le nom du jeu sans vidéo ;
  - `assets/audio/*` : 65 MP3 remplacés le 21 décembre 2026 par des sons
    **CC0** (packs Kenney et OpenGameArt, voir §2) ;
  - `assets/sprites/base.png`, `backgroundhangar.png`, `fonddujeu.png` :
    images originales générées par IA le 21 décembre 2026 ;
  - `assets/sprites/enemy_s.png`, `enemy_m.png`, `enemy_b.png`,
    `nebula2.png`, `nebula3.png`, `nebula5.png` à `nebula9.png`,
    `Nebula Blue.png`, `Nebula Red.png`,
    `Nebula Aqua-Pink.png`, `riffle1.png` à `riffle5.png`,
    `newmodelelaserniveau1hd.png`, `laserniveau2.png` à `laserniveau5.png`,
    `laser6.png` à `laser10.png`, `aliengun1.png` à `aliengun5.png` : images
    originales calculées le 22 décembre 2026 par `tools/build_original_sprites.py`
    (aucun pixel des APK, aucune licence tierce) ;
  - tous les autres sprites top-level (`basealien`, `dead`, `cockpit`,
    `baseniveau2..10`, `shield1..10`, `protoshield1..10`, `fuellevel1..10`,
    `grabberferme`, `grabberouvert`, `filgrabber`, `magnet4..10`,
    `roquette_*`, `railgun/scatter/tesla_tier*`) : art fourni au projet
    (ajouts du 2 au 9 décembre 2026 ; châssis et `basealien` redessinés le
    18 décembre 2026 par `tools/build_module_bases.py`) ou généré par les
    outils du dépôt ; preuves et limites dans `docs/art-sources/README.md`
    (section « Art fourni au projet »). Les drones HD `grabber2.png`,
    `grabber3.png` et `grabber_flamme.png` (ajoutés le 20 décembre 2026 par
    `7a4be3af`) sont hors du lot fourni : leur origine n'est pas établie par
    le dépôt ;
  - `assets/sprites/turrets/**` : kit de calques original du projet.
- **Nettoyage du 22 décembre 2026** : 37 sprites top-level non référencés
  (dont `fuelreserve.png`, `nabula1.png`, `nabula4.png`, `fonddujeu.webp`,
  `explosion_1..8.png`, `selection_outline.png`) et 210 dossiers de sprites
  décompilés jamais chargés (293 PNG) ont été supprimés de `assets/` ; la
  police bitmap Walibi (texture 16) est remplacée par l'atlas Days One.
  Le 22 décembre 2026, les tuiles `Tiles_s1..s4`, les décors
  `Space_StarB_pic`/`Space_StarF_pic` et les replis 1x des planètes
  `Space_p1..p3` sont remplacés par des créations originales (15 PNG) et les
  3 planètes HD déjà IA sont reclassées. Le 23 décembre 2026, les 53 PNG de
  boutons HD et leur `manifest.json` sont remplacés par des créations
  originales (`tools/build_original_buttons.py`) ; 301 PNG décompilés inutilisés
  sont supprimés le 25 décembre 2026 : il reste **521 fichiers
  hérités** dans `assets/` (162 PNG décompilés, 359 PNG HD) ; les 13 fichiers
  `Data/` sont reformulés depuis le 22 décembre 2026 (0 dérivé listé). Voir
  `docs/COMMERCIAL_READINESS.md`, `docs/renders/replacement/` et
  `docs/renders/replacement-boutons-hd/`.
- **Historique Git** : les assets commerciaux et les dossiers d'étude sont
  déjà présents dans l'historique du dépôt. Les retirer de l'index ne les
  efface pas de l'historique. Il faut réécrire l'historique ou créer un
  nouveau dépôt propre avant toute publication.

## 4. Autres ressources extraites d'APK commerciaux

### Galaxy Siege 2

- **Jeu** : Galaxy Siege 2, MyPlayYard, version 1.2.25.
- **APK source** : `apk2-work/source/galaxy-siege-2-1.2.25.apk`, package
  `air.air.galaxysiege2.myplayyard.com` (copie locale non suivie depuis le
  22 décembre 2026).
- **Contenu** : `apk2-work/` (décompilation FFDec, apktool, jadx ; local) et
  `docs/GALAXY-SIEGE-2.md`.
- **Droits** : tous droits réservés, aucune licence accordée. Usage privé
  d'étude uniquement ; ne pas redistribuer.

### Space Arena 3.35.0

- **Jeu** : Space Arena 3.35.0, HeroCraft, package
  `com.herocraft.game.free.spaceshipbattles`.
- **Contenu** : `space-arena-assets/` (sprites, textures, polices, ressources
  Android, manifestes et galerie, copie locale non suivie depuis le
  22 décembre 2026).
- **Droits** : tous droits réservés, aucune licence accordée. L'extraction est
  conservée pour l'étude personnelle, la préservation et l'interopérabilité
  uniquement ; voir `space-arena-assets/README.md`.

## 5. Polices

- **Days One** : `assets/fonts/DaysOne-Regular.ttf`, Copyright (c) 2011
  Jovanny Lemonad, SIL Open Font License 1.1. Le texte complet est dans
  `assets/fonts/OFL-DaysOne.txt` et `licenses/OFL-1.1-DaysOne.txt`.
- **Atlas bitmap (texture 16)** :
  `assets/sprites/decompiled/DefineSprite_181_Font_clip_title/1.png` est
  généré depuis Days One par `tools/build_original_font_atlas.py` (153 glyphes,
  1025 × 456, OFL 1.1). `Data/fonts.json` déclare `DaysOne-Regular.ttf`
  (« Days One ») ; `Data/manifest.json` porte l'empreinte du fichier.
  L'ancienne police bitmap Walibi et `DefineSprite_16` (non utilisé) ne sont
  plus dans `assets/`.
- **`172_Days.ttf`** : **retiré** le 21 décembre 2026. La source reste dans
  `apk-work/extract/data/fonts/172_Days.ttf` (copie locale non suivie). La
  police d'exécution est `DaysOne-Regular.ttf` (OFL).

La copie `assets/fonts/OFL-DaysOne.txt` accompagne la police dans son dossier ;
`licenses/OFL-1.1-DaysOne.txt` est la copie centralisée pour les builds et les
notices.

## 6. Outils de développement

Ces outils ne font pas partie du jeu livré ; leurs licences restent dans leurs
copies locales et ils ne sont plus suivis par Git (FFDec et JADX depuis le
22 décembre 2026, apktool depuis le 23 décembre 2026) :

- **FFDec** : GNU GPL v3, `tools/ffdec/license.txt` ;
- **JADX** : Apache License 2.0, `tools/jadx/LICENSE` et `tools/jadx/NOTICE` ;
- **apktool** : Apache License 2.0, `tools/apktool.jar` (copie locale ignorée par Git) ;
- **Godot Engine** : MIT ; binaire local ignoré par Git dans `tools/godot/`.

## 7. Avant toute publication

1. Le dépôt distant est déjà public : ne pas y ajouter d'APK, AAB, EXE ou
   archives contenant les assets extraits, et retirer ceux qui y seraient
   publiés. Les builds locaux restent réservés à un usage privé.
2. Pour une version distribuable, retirer ou remplacer toutes les ressources
   Galaxy Siege 3 encore embarquées (`assets/sprites/decompiled/`,
   `hd/`) par des créations originales ou sous licence établie,
   ou obtenir une autorisation écrite des ayants droit. Les 13 fichiers `Data/`
   sont déjà reformulés dans le schéma projet (`reborn.*`, 0 dérivé listé) et
   l'atlas de police bitmap est original (Days One, OFL 1.1).
3. Réécrire l'historique Git ou créer un nouveau dépôt sans les assets
   commerciaux : un simple commit de suppression ne les retire ni de
   l'historique ni des anciens objets distants. Le script
   `python tools/prepare_clean_repo.py` crée un instantané propre dans
   `build/clean-repo` (un commit, sans dépôt distant) sans les 521 fichiers
   graphiques hérités, les dossiers d'étude, l'ancien prototype web, les
   captures du jeu original, le pack source `VFX Free Pack/` (feuilles CC0
   dérivées, licences et notices conservées), `.agents/`, `skills-lock.json` et
   `tools/apktool.jar` ; il ajoute `CLEAN-SNAPSHOT.md` et régénère le rapport
   de poids. `python tools/check_export_hygiene.py --strict` y sort en 0. Les
   copies locales `apk-work/`, `apk2-work/`, `space-arena-assets/`,
   `tools/ffdec/` et `tools/jadx/` ne sont plus suivies depuis le
   22 décembre 2026, et `tools/apktool.jar` depuis le 23 décembre 2026,
   mais restent dans l'historique du dépôt d'origine.
4. Lancer `python tools/check_export_hygiene.py` avant chaque export et
   `python tools/check_export_hygiene.py --strict` avant toute publication du
   dépôt : il classe chaque fichier de `assets/` (original, licence établie,
   hérité GS3), compte les `Data/` encore listés comme dérivés (0 aujourd'hui),
   vérifie que les 5 presets excluent
   les dossiers d'étude et incluent les licences. `--strict` échoue tant qu'il
   reste une ressource héritée, une donnée dérivée ou un dossier suivi.
5. Conserver `THIRD_PARTY_NOTICES.md`, `licenses/CC0-1.0.txt` et
   `licenses/OFL-1.1-DaysOne.txt` avec les builds qui embarquent les feuilles
   VFX ou la police Days One. Les presets d'export incluent désormais
   `LICENSE`, `THIRD_PARTY_NOTICES.md`, `licenses/*` et
   `assets/fonts/OFL-DaysOne.txt` ; les binaires déjà construits avant le
   17 décembre 2026 ne les embarquent pas encore : les joindre ou les
   réexporter.
6. Vérifier la disponibilité de la marque « Galaxy Siege: Reborn » avant toute
   exploitation commerciale : « Galaxy Siege » est le titre d'un jeu
   MyPlayYard et ce projet est indépendant (voir `LICENSE` et
   `docs/COMMERCIAL_READINESS.md`).
