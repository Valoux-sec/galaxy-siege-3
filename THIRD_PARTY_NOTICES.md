# Galaxy Siege 3 — notices tierces et provenance des assets

Mise à jour : 19 décembre 2026.

Ce dépôt contient deux familles d'assets très différentes :

1. des assets sous licence libre ou domaine public (VFX Free Pack, police
   Days One) ;
2. des ressources extraites d'APK commerciaux (Galaxy Siege 3, Galaxy Siege 2,
   Space Arena), qui restent la propriété de leurs ayants droit et ne sont pas
   redistribuables.

Le dépôt distant `Valoux-sec/galaxy-siege-3` est **public** au 19 décembre 2026.
Cette exposition ne vaut aucune autorisation de redistribution : les
ressources commerciales décrites ci-dessous restent tous droits réservés et
sont déjà présentes dans l'historique Git. Le dépôt doit être assaini
(retrait des ressources commerciales et réécriture de l'historique ou nouveau
dépôt) avant toute diffusion légitime ; `assets/` en contient encore qui sont
embarquées par le jeu.

## 1. Synthèse

| Élément | Auteur / origine | Licence | Emplacement |
| --- | --- | --- | --- |
| VFX Free Pack (22 effets) | CodeManu (créé avec SpriteMancer) | **CC0 1.0 Universal** (domaine public) | `VFX Free Pack/` |
| Feuilles VFX dérivées | Conversions de 5 effets du VFX Free Pack | **CC0 1.0 Universal** | `assets/sprites/vfx/` |
| Galaxy Siege 3 (APK 1.1.0) | MyPlayYard, package `com.myplayyard.gs3` | **Tous droits réservés**, aucune licence accordée | `galaxy-siege-3.apk`, `apk-work/`, `assets/`, `Data/`, `docs/` |
| Galaxy Siege 2 (APK 1.2.25) | MyPlayYard, package `air.air.galaxysiege2.myplayyard.com` | **Tous droits réservés**, aucune licence accordée | `apk2-work/`, `docs/GALAXY-SIEGE-2.md` |
| Space Arena 3.35.0 | HeroCraft, package `com.herocraft.game.free.spaceshipbattles` | **Tous droits réservés**, aucune licence accordée | `space-arena-assets/` |
| Planètes de carte et de fiche (`Pic_mapStar`) | Images originales générées par IA (Freebuff) le 19 décembre 2026 | **Originales**, aucune licence tierce | `assets/sprites/hd/DefineSprite_568_Pic_mapStar/1..7.png`, sources `docs/art-sources/p1..p7.jpg` |
| Icône Galaxy Siege Reborn | Image originale générée par IA (Freebuff) le 19 décembre 2026 | **Originale**, aucune licence tierce | `assets/icons/*`, source `docs/art-sources/icon_reborn_1024.png` |
| Police Days One | Jovanny Lemonad | **SIL Open Font License 1.1** | `assets/fonts/DaysOne-Regular.ttf`, `assets/fonts/OFL-DaysOne.txt` |
| Police `172_Days.ttf` | Extraite de Galaxy Siege 3 (MyPlayYard) | **Tous droits réservés** | `apk-work/extract/data/fonts/172_Days.ttf` (source) ; `assets/fonts/172_Days.ttf` **retiré** le 21 décembre 2026 |
| Outils de développement | FFDec, JADX, Godot Engine | GPLv3, Apache 2.0, MIT | `tools/ffdec/`, `tools/jadx/`, `tools/godot/` (ignoré) |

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
- **Contenu présent** : 22 effets, versions 30 fps et 60 fps, images PNG
  (frames et spritesheets), GIF et projets SpriteMancer `.smp`.
- **Utilisation dans le jeu** : cinq effets sont convertis en feuilles dans
  `assets/sprites/vfx/` :
  - `small_hit.png` ← `Effect_SmallHit` (28 frames) ;
  - `big_hit.png` ← `Effect_BigHit` (22 frames) ;
  - `effect_impact.png` ← `Effect_Impact` (60 frames) ;
  - `explosion_1.png` ← `Effect_Explosion` (52 frames) ;
  - `explosion_2.png` ← `Effect_Explosion2` (52 frames).
- **Exports** : le dossier source `VFX Free Pack/*` est exclu des presets
  release Windows et Android (`export_presets.cfg`). Les feuilles dérivées
  `assets/sprites/vfx/*` sont embarquées dans les builds.
- **Notice locale** : [`VFX Free Pack/README.md`](VFX%20Free%20Pack/README.md)
  et [`assets/sprites/vfx/README.md`](assets/sprites/vfx/README.md).

## 3. Ressources extraites de l'APK commercial Galaxy Siege 3

- **Jeu original** : Galaxy Siege 3, MyPlayYard.
- **APK source** : `galaxy-siege-3.apk` (20 469 242 octets, SHA-256
  `d4ae69073b832fca04c5911858b3b122bba469dcae4968a358395499575e06c7`),
  package `com.myplayyard.gs3`, version 1.1.0, runtime Adobe AIR.
- **Contenu extrait** : `apk-work/` (classes ActionScript décompilées, sprites,
  formes, sons, polices, données d'éditeur), `assets/` (sprites, audio,
  polices, vidéo), `Data/` (JSON dérivés), `docs/ASSET-INVENTORY.md` et les
  autres documents de comparaison.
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
- **Exceptions dans `assets/`** :
  - `assets/sprites/vfx/*` : VFX Free Pack, CC0 1.0 (voir §2) ;
  - `assets/fonts/DaysOne-Regular.ttf` : police Days One, OFL 1.1 (voir §5) ;
  - `assets/icons/*` : icône Galaxy Siege Reborn originale générée par IA
    (voir §1) ;
  - `assets/sprites/hd/DefineSprite_568_Pic_mapStar/1..7.png` : planètes
    originales générées par IA, inspirées de Space Arena sans reprise de
    pixels (voir §1 et `docs/ART-INSPIRATION-APK.md`) ;
  - `assets/video/loading.ogv` : **retiré** le 21 décembre 2026 (fichier et
    `.uid` supprimés). L'écran de chargement affiche le nom du jeu sans vidéo.
- **Historique Git** : les assets commerciaux sont déjà présents dans
  l'historique du dépôt. Passer le dépôt en public exposerait aussi cet
  historique. Il faudrait réécrire l'historique ou créer un nouveau dépôt
  propre.

## 4. Autres ressources extraites d'APK commerciaux

### Galaxy Siege 2

- **Jeu** : Galaxy Siege 2, MyPlayYard, version 1.2.25.
- **APK source** : `apk2-work/source/galaxy-siege-2-1.2.25.apk`, package
  `air.air.galaxysiege2.myplayyard.com`.
- **Contenu** : `apk2-work/` (décompilation FFDec, apktool, jadx) et
  `docs/GALAXY-SIEGE-2.md`.
- **Droits** : tous droits réservés, aucune licence accordée. Usage privé
  d'étude uniquement ; ne pas redistribuer.

### Space Arena 3.35.0

- **Jeu** : Space Arena 3.35.0, HeroCraft, package
  `com.herocraft.game.free.spaceshipbattles`.
- **Contenu** : `space-arena-assets/` (3 340 fichiers suivis : sprites,
  textures, polices, ressources Android, manifestes et galerie).
- **Droits** : tous droits réservés, aucune licence accordée. L'extraction est
  conservée pour l'étude personnelle, la préservation et l'interopérabilité
  uniquement ; voir `space-arena-assets/README.md`.

## 5. Polices

- **Days One** : `assets/fonts/DaysOne-Regular.ttf`, Copyright (c) 2011
  Jovanny Lemonad, SIL Open Font License 1.1. Le texte complet est dans
  `assets/fonts/OFL-DaysOne.txt` et `licenses/OFL-1.1-DaysOne.txt`.
- **`172_Days.ttf`** : **retiré** le 21 décembre 2026. La source reste dans
  `apk-work/extract/data/fonts/172_Days.ttf`. La police d'exécution est
  `DaysOne-Regular.ttf` (OFL).

La copie `assets/fonts/OFL-DaysOne.txt` accompagne la police dans son dossier ;
`licenses/OFL-1.1-DaysOne.txt` est la copie centralisée pour les builds et les
notices.

## 6. Outils de développement

Ces outils ne font pas partie du jeu livré ; leurs licences sont conservées
dans leurs dossiers :

- **FFDec** : GNU GPL v3, `tools/ffdec/license.txt` ;
- **JADX** : Apache License 2.0, `tools/jadx/LICENSE` et `tools/jadx/NOTICE` ;
- **Godot Engine** : MIT ; binaire local ignoré par Git dans `tools/godot/`.

## 7. Avant toute publication

1. Le dépôt distant est déjà public : ne pas y ajouter d'APK, AAB, EXE ou
   archives contenant les assets extraits, et retirer ceux qui y seraient
   publiés. Les builds locaux restent réservés à un usage privé.
2. Pour une version distribuable, retirer ou remplacer toutes les ressources
   Galaxy Siege 3, Galaxy Siege 2 et Space Arena encore embarquées
   (`assets/`, `Data/` dérivés, polices) par des créations originales ou sous
   licence établie, ou obtenir une autorisation écrite des ayants droit.
   `assets/` contient environ 2 860 fichiers (après retrait de `172_Days.ttf` et
  `loading.ogv` le 21 décembre 2026), surtout issus de l'APK Galaxy Siege 3
   Galaxy Siege 3 : aucune version 100 % redistribuable n'est prête.
3. Réécrire l'historique Git ou créer un nouveau dépôt sans les assets
   commerciaux : un simple commit de suppression ne les retire ni de
   l'historique ni des anciens objets distants. Les dossiers `apk-work/`,
   `apk2-work/` et `space-arena-assets/`, bien qu'exclus des exports, sont
   aussi suivis dans l'historique.
4. Lancer `python tools/check_export_hygiene.py` avant chaque export et `python tools/check_export_hygiene.py --strict` avant toute publication du dépôt : il
   vérifie que les 5 presets excluent `apk-work/*`, `apk2-work/*`,
   `space-arena-assets/*`, `docs/*`, `tools/*`, `android/*`, `build/*`, les
   APK/EXE sources et les fichiers web, et qu'ils incluent les licences.
5. Conserver `THIRD_PARTY_NOTICES.md`, `licenses/CC0-1.0.txt` et
   `licenses/OFL-1.1-DaysOne.txt` avec les builds qui embarquent les feuilles
   VFX ou la police Days One. Les presets d'export incluent désormais
   `LICENSE`, `THIRD_PARTY_NOTICES.md`, `licenses/*` et
   `assets/fonts/OFL-DaysOne.txt` ; les binaires déjà construits avant le
   17 décembre 2026 ne les embarquent pas encore : les joindre ou les
   réexporter.
5. Choisir explicitement une licence pour le code de reconstruction si le
   dépôt doit devenir public ; `LICENSE` indique aujourd'hui « tous droits
   réservés ».
