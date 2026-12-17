# Galaxy Siege 3 — notices tierces et provenance des assets

Mise à jour : 17 décembre 2026.

Ce dépôt contient deux familles d'assets très différentes :

1. des assets sous licence libre ou domaine public (VFX Free Pack, police
   Days One) ;
2. des ressources extraites d'APK commerciaux (Galaxy Siege 3, Galaxy Siege 2,
   Space Arena), qui restent la propriété de leurs ayants droit et ne sont pas
   redistribuables.

Le dépôt distant `Valoux-sec/galaxy-siege-3` est **privé**. Il doit le rester
tant que les ressources commerciales n'ont pas été retirées ou autorisées.

## 1. Synthèse

| Élément | Auteur / origine | Licence | Emplacement |
| --- | --- | --- | --- |
| VFX Free Pack (22 effets) | CodeManu (créé avec SpriteMancer) | **CC0 1.0 Universal** (domaine public) | `VFX Free Pack/` |
| Feuilles VFX dérivées | Conversions de 5 effets du VFX Free Pack | **CC0 1.0 Universal** | `assets/sprites/vfx/` |
| Galaxy Siege 3 (APK 1.1.0) | MyPlayYard, package `com.myplayyard.gs3` | **Tous droits réservés**, aucune licence accordée | `galaxy-siege-3.apk`, `apk-work/`, `assets/`, `Data/`, `docs/` |
| Galaxy Siege 2 (APK 1.2.25) | MyPlayYard, package `air.air.galaxysiege2.myplayyard.com` | **Tous droits réservés**, aucune licence accordée | `apk2-work/`, `docs/GALAXY-SIEGE-2.md` |
| Space Arena 3.35.0 | HeroCraft, package `com.herocraft.game.free.spaceshipbattles` | **Tous droits réservés**, aucune licence accordée | `space-arena-assets/` |
| Police Days One | Jovanny Lemonad | **SIL Open Font License 1.1** | `assets/fonts/DaysOne-Regular.ttf`, `assets/fonts/OFL-DaysOne.txt` |
| Police `172_Days.ttf` | Extraite de Galaxy Siege 3 (MyPlayYard) | **Tous droits réservés** | `assets/fonts/172_Days.ttf` |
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
- **Usage autorisé dans ce dépôt** : reconstruction privée, étude et
  interopérabilité uniquement. Ne pas publier le dépôt, l'APK, l'AAB, l'EXE,
  les assets extraits ou les builds sur un store, un site public ou un service
  de partage sans autorisation écrite des ayants droit.
- **Icônes d'application** : `assets/icons/*` (`.ico`, PNG 192/200, fond et
  avant-plan adaptatifs) sont dérivées des ressources de l'APK et restent
  soumises aux droits de MyPlayYard.
- **Exceptions dans `assets/`** :
  - `assets/sprites/vfx/*` : VFX Free Pack, CC0 1.0 (voir §2) ;
  - `assets/fonts/DaysOne-Regular.ttf` : police Days One, OFL 1.1 (voir §5) ;
  - `assets/video/loading.ogv` : convertie depuis `loading.mp4` fourni ;
    aucune licence explicite n'est documentée dans le dépôt, à confirmer avant
    toute diffusion.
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
- **`172_Days.ttf`** : police extraite de l'APK Galaxy Siege 3 (MyPlayYard),
  tous droits réservés. Elle reste dans `assets/fonts/` comme référence
  d'inventaire ; la police d'exécution est `DaysOne-Regular.ttf` (OFL).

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

1. Garder le dépôt privé et ne pas diffuser les APK, AAB, EXE ou archives
   contenant les assets extraits.
2. Pour une publication publique, retirer ou remplacer les assets Galaxy
   Siege 3, Galaxy Siege 2 et Space Arena, ou obtenir une autorisation écrite
   de leurs ayants droit.
3. Réécrire l'historique Git ou créer un nouveau dépôt sans les assets
   commerciaux : un simple commit de suppression ne les retire pas de
   l'historique.
4. Conserver `THIRD_PARTY_NOTICES.md`, `licenses/CC0-1.0.txt` et
   `licenses/OFL-1.1-DaysOne.txt` avec les builds qui embarquent les feuilles
   VFX ou la police Days One. Les presets d'export incluent désormais
   `LICENSE`, `THIRD_PARTY_NOTICES.md`, `licenses/*` et
   `assets/fonts/OFL-DaysOne.txt` ; les binaires déjà construits avant le
   17 décembre 2026 ne les embarquent pas encore : les joindre ou les
   réexporter.
5. Choisir explicitement une licence pour le code de reconstruction si le
   dépôt doit devenir public ; `LICENSE` indique aujourd'hui « tous droits
   réservés ».
