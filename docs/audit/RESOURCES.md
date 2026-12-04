# Bilan des ressources graphiques et sonores

Version **0.10.0-step10**. Sources : `Data/*.json`, `assets/`, inventaire
`docs/ASSET-INVENTORY.md`, `--verify-data`, `--verify-audio` et captures.

## 1. Volumétrie réellement embarquée

| Ressource | Quantité | Contrôle |
| --- | ---: | --- |
| Fichiers JSON de données | 12 | chargés, 0 référence non résolue |
| Textures déclarées | 205 | 202 avec sprite, 3 sans sprite |
| Frames PNG de sprites | 766 | 766 fichiers dans les assets d'export |
| Symboles | 289 | registre chargé |
| Objets | 127 | registre chargé |
| Animations utilisées | 156 | références résolues |
| Sons / musiques MP3 | 62 | 18 musiques + 44 effets |
| Polices TTF | 2 | importées |
| Modules | 17 types | catalogue chargé |

Les 766 PNG sont copiés vers `assets/sprites/decompiled/` par
`tools/sync_export_assets.py` avant l'export ; l'APK final contient **804
fichiers `.ctex`** (sprites, icônes et ressources associées).

## 2. Couverture graphique

### 2.1 Textures et frames

- 205 entrées dans `Data/textures.json` ;
- 202 entrées pointent vers un sprite ; **366 frames** sont déclarées par ces
  entrées ;
- **aucune frame déclarée n'est manquante** ;
- 3 entrées n'ont pas de sprite : `NoImagePic` (identifiants 0 et 8) et
  `InG_resur_ fuel` (identifiant 137). Ce sont des emplacements ou libellés
  sans image, pas des textures perdues ;
- 218 symboles ont un `spriteDir` et tous leurs dossiers existent.

### 2.2 Frames hors registre de textures

Le dossier extrait contient 766 PNG, dont **261 frames dans 205 dossiers de
clips** qui ne sont référencés ni par `textures.json` ni par les `spriteDir`
de `symbols.json`. Ils appartiennent à des MovieClips/animations internes non
utilisés par les écrans actuels. Ils n'ont pas été supprimés : la consigne de
conserver les ressources originales et le viewer statique justifient leur
présence. Ils ne sont pas comptés comme textures de jeu validées.

Deux autres avertissements de données sont connus :

- 402 entrées `HISTORY:*` de l'éditeur sont exclues (états d'undo sans usage
  de jeu) ;
- 1 animation n'a pas de sprite résolu, ce qui est signalé par
  `--verify-data` mais ne produit aucune référence cassée.

### 2.3 Rendu et effets

Les 11 scènes statiques sont comparées dans
[`VISUAL.md`](VISUAL.md). Les effets runtime (glow, flashs, particules,
explosions, faisceaux) ne sont pas comparés image par image à l'original : le
`GlowFilter` Flash est approximé, et les animations de boss sont partielles.
Les PNG et les compositions statiques sont donc **conformes visuellement au
niveau statique**, pas les animations.

## 3. Audio : les 62 MP3

`Data/sounds.json` contient 62 entrées : **18 musiques** et **44 effets**.
`--verify-audio` effectue 85 contrôles (inventaire, catalogue, musiques de
scène, boss, mappings gameplay/UI, gestionnaire et audio de partie), sans
échec. Les 62 fichiers sont présents et importables. L'écoute physique de
chaque piste n'a pas été réalisée.

### 3.1 Statuts d'utilisation

| Statut | Nombre | Identifiants / justification |
| --- | ---: | --- |
| Confirmés et déclenchés | **53** | musiques de scènes, boss, tirs, impacts, modules, UI, victoire/défaite |
| Confirmés mais inatteignables | **3** | 1 trophée (écran absent), 26 explosion nucléaire (module 55 non simulé), 56 appel du support (module 57 non simulé) |
| Incertains | **2** | 38 soin, 39 téléportation : aucun appel `Sounder.snd()` identifié |
| Inutilisés | **4** | 58, 60, 61, 62 : aucune musique de scène ni appel `Music.playMusic()` |

Les 4 musiques inutilisées sont `1125_Mus_f3_2_i.mp3`,
`1127_Mus_fn3.mp3`, `1128_Mus_fn3_i.mp3` et `1129_Mus_fn3_i2.mp3`. Leur
absence d'appel est justifiée par l'analyse AS3 ; elles ne sont pas jouées
arbitrairement.

### 3.2 Boucles, volumes et superpositions

Les associations scène → musique et les volumes sont catalogués depuis les
attributs AS3 ; les tests vérifient les transitions hangar/carte/boutique/
réglages/jeu, les musiques d'intro/boucle et les identifiants d'effets. Les
boucles et volumes **n'ont pas été validés à l'oreille** ni par analyse
spectrale. Les canaux sont bornés (pas de création d'`AudioStreamPlayer` par
frame) ; les superpositions normales de musique et d'effets restent possibles.
Aucune coupure ou superposition anormale n'a été constatée par les tests
automatiques, mais cela ne remplace pas une écoute.

Les pistes 58 et 60–62 restent dans les assets pour préserver l'original ; les
pistes 1, 26 et 56 restent également, bien que leurs fonctionnalités ne soient
pas accessibles.

## 4. Ce qui manque ou reste incertain

- trois textures sans sprite (emplacements/libellé) ;
- 261 frames de clips non utilisées par le jeu actuel, conservées ;
- animations de boss et effets runtime partiellement reproduits ;
- 9 sons non exercés (3 inatteignables, 2 incertains, 4 inutilisés) ;
- écoute et mesure de volume non réalisées ;
- aucun test Android audio (pas d'appareil).
