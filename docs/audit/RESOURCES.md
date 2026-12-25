# Bilan des ressources graphiques et sonores

Version **0.10.0**. Sources : `Data/*.json`, `assets/`, inventaire
`docs/ASSET-INVENTORY.md`, `--verify-data`, `--verify-audio` et captures.

## 1. Volumétrie réellement embarquée

| Ressource | Quantité | Contrôle |
| --- | ---: | --- |
| Fichiers JSON de données | 12 chargés par `DataStore` (18 dans `Data/`) | 0 référence non résolue ; 13 JSON reformulés dans le schéma projet `reborn.*` |
| Textures déclarées | 205 | 202 avec sprite, 3 sans sprite |
| Frames PNG de sprites | 1 118 | PNG dans `assets/` : 473 décompilés (dont atlas Days One, 4 tuiles, 2 décors d'étoiles, 3 replis 1x de planètes), 375 HD (dont planètes de carte, 4 tuiles, 2 décors d'étoiles, 3 planètes de fond), 53 boutons HD, 141 top-level, kits, icônes, VFX |
| Symboles | 289 | registre chargé |
| Objets | 127 | registre chargé |
| Animations utilisées | 156 | références résolues |
| Sons / musiques MP3 | 65 | 18 musiques + 47 effets |
| Polices TTF | 1 d'exécution + 1 atlas bitmap | `Data/fonts.json` : police d'exécution `DaysOne-Regular.ttf` (OFL, accents français) et atlas bitmap Days One original (153 glyphes, 1025 × 456) ; `172_Days.ttf` retirée le 21 décembre 2026 et atlas Walibi remplacé le 22 décembre 2026 |
| Modules | 20 types | catalogue chargé |

Les 473 PNG décompilés (dont l'atlas Days One) sont versionnés dans
`assets/sprites/decompiled/` ; l'APK de référence présent (1er décembre 2026)
contient **808 fichiers `.ctex`** (sprites, icônes et ressources associées).
Le détail courant des 1 193 fichiers de `assets/` (185,4 Mio) est dans
`docs/APP-WEIGHT-REPORT.md` et `docs/COMMERCIAL_READINESS.md`.

## 2. Couverture graphique

### 2.1 Textures et frames

- 205 entrées dans `Data/textures.json` ;
- 202 entrées pointent vers un sprite ; **366 frames** sont déclarées par ces
  entrées ;
- **aucune frame déclarée n'est manquante** ;
- 3 entrées n'ont pas de sprite : identifiants 0, 8 et 137. Ce sont des
  emplacements ou libellés sans image, pas des textures perdues ;
- `Data/symbols.json` (289 entrées neutres, sans noms ni dossiers de sprites)
  est un index ; les dossiers de frames des textures avec sprite existent.

### 2.2 Frames hors registre de textures

Le dossier extrait contient 766 PNG. Le 22 décembre 2026, **210 dossiers de
clips (293 PNG)** qui ne sont référencés ni par `textures.json` ni par les
`spriteDir` de `symbols.json` ni par un littéral `DefineSprite_*` du code ont
été supprimés ; ils appartenaient à des MovieClips/animations internes jamais
chargés. Il reste 473 PNG décompilés dans `assets/sprites/decompiled/` :
463 hérités (419 chargés par les registres ou littéraux, 44 fichiers de
dossiers encore référencés) et 10 originaux (atlas Days One, 4 tuiles, 2 décors
d'étoiles, 3 replis 1x de planètes). Voir `docs/UNREFERENCED_TOP_LEVEL_SPRITES.md`.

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

## 3. Audio : les 65 MP3

`Data/sounds.json` contient 65 entrées : **18 musiques** et **47 effets**.
`--verify-audio` effectue 130 contrôles (inventaire, catalogue, musiques de
scène, variantes de niveau, boss, mappings gameplay/UI, gestionnaire, réglages
atomiques, pause d'application et audio de partie), sans échec. Les 65 fichiers sont présents et importables. Le
catalogue reformulé garde l'index, un nom projet (`audio_NN`), le fichier et
l'indicateur musique ; les statuts d'utilisation ci-dessous sont documentaires.
L'écoute physique de chaque piste n'a pas été réalisée.

### 3.1 Statuts d'utilisation

Les statuts du catalogue ne se confondent pas avec les IDs réellement joués :
63 IDs sont joués (les 62 `confirmed` et le 1 `confirmed-unreachable`), tandis
que 39 (incertain) et 62 (inutilisé) ne le sont pas.

| Statut | Nombre | Identifiants / justification |
| --- | ---: | --- |
| Confirmés (`confirmed`) | **62** | musiques de scènes, boss, 58/60/61 selon le niveau, tirs (dont 63/64/65 des armes 60/61/62), impacts, modules 55/56/57, UI, victoire/défaite |
| Confirmé, inatteignable (`confirmed-unreachable`) | **1** | 1 : notification de trophée, jouée avec la notification animée livrée |
| Incertains (`uncertain`) | **1** | 39 téléportation : aucun appel `Sounder.snd()` identifié |
| Inutilisés (`unused`) | **1** | 62 : aucune musique de scène ni appel `Music.playMusic()` |

La seule musique inutilisée est `1129_Mus_fn3_i2.mp3` (62). Les pistes 58,
60 et 61 sont jouées par `GameScreen` selon `niveau % 3`, conformément à
`GameplayScene.as` ; 41 est jouée par `details`.

### 3.2 Boucles, volumes et superpositions

Les associations scène → musique et les volumes sont catalogués depuis les
attributs AS3 ; les tests vérifient les transitions hangar/carte/boutique/
réglages/jeu, les musiques d'intro/boucle et les identifiants d'effets. Les
boucles et volumes **n'ont pas été validés à l'oreille** ni par analyse
spectrale. Depuis le 19 décembre 2026, le gestionnaire audio utilise un pool
borné de 16 `AudioStreamPlayer` et 3 voix simultanées par identifiant d'effet :
une quatrième demande du même identifiant coupe la voix la plus ancienne de
cet effet, puis la plus ancienne du pool s'il est plein ; `stop_sfx` libère
toutes les voix de l'identifiant et `stop_all_sfx` annule aussi les effets
différés. Les canaux restent bornés (pas de création d'`AudioStreamPlayer` par
frame) ; les superpositions normales de musique et d'effets restent possibles.
Aucune coupure ou superposition anormale n'a été constatée par les tests
automatiques (130 contrôles audio, dont polyphonie, plafond global, arrêt
ciblé), mais cela ne remplace pas une écoute.

Les pistes 58/60/61 sont désormais jouées par `GameScreen` ; 26 et 56 sont
joués par les modules 55/57, et 1 est joué avec la notification de trophée.
Les IDs 39 et 62 restent les deux seuls non joués.

## 4. Ce qui manque ou reste incertain

- trois textures sans sprite (emplacements/libellé) ;
- 261 frames de clips non utilisées par le jeu actuel, conservées ;
- animations de boss et effets runtime partiellement reproduits ;
- son 1 joué avec la notification animée livrée, 41 avec `details` ; 1 incertain (39), 1 inutilisé (62) ;
- écoute et mesure de volume non réalisées ;
- aucun test Android audio (pas d'appareil).

## 5. Provenance et licences

- **VFX Free Pack** : 22 effets de CodeManu, sous **CC0 1.0 Universal** ;
  contenu source (96,6 Mo) retiré du dépôt le 25 décembre 2026, notice
  `VFX Free Pack/README.md` conservée, et cinq feuilles dérivées
  `assets/sprites/vfx/` (`Effect_SmallHit`, `Effect_BigHit`, `Effect_Impact`,
  `Effect_Explosion`, `Effect_Explosion2`). Aucun crédit obligatoire ; crédit
  apprécié « VFX by CodeManu (CC0 1.0) ».
- **Galaxy Siege 3** : sprites et décompilation extraits de l'APK MyPlayYard
  (`com.myplayyard.gs3`, 1.1.0) ; **tous droits réservés**, aucune licence
  accordée, usage privé uniquement. Les 13 JSON `Data/` ont été reformulés le
  22 décembre 2026 (`reborn.*`, 0 dérivé listé) ; l'audio est CC0 et les
  polices sont sous OFL (Days One).
- **Galaxy Siege 2** : décompilation de l'APK MyPlayYard (1.2.25) dans
  `apk2-work/` ; **tous droits réservés**, usage privé uniquement.
- **Space Arena 3.35.0** : assets extraits de l'APK HeroCraft dans
  `apk2-work/` et `space-arena-assets/` (copies locales non suivies depuis le
  22 décembre 2026) ; **tous droits réservés**, étude/préservation/
  interopérabilité uniquement.
- **Polices** : `DaysOne-Regular.ttf` sous SIL OFL 1.1
  (`assets/fonts/OFL-DaysOne.txt`) et atlas bitmap Days One original
  (`DefineSprite_181_Font_clip_title/1.png`, texture 16, généré par
  `tools/build_original_font_atlas.py`) ; `172_Days.ttf` et la police Walibi
  sont retirées de `assets/`.

Voir `THIRD_PARTY_NOTICES.md`, `LICENSE` et `licenses/` à la racine du dépôt.
Le dépôt distant `Valoux-sec/galaxy-siege-3` est **public** : `assets/` contient
encore 822 fichiers hérités de Galaxy Siege 3 (463 PNG décompilés, 359 PNG HD)
sur 1 193 fichiers (185,4 Mio ; 298 originaux, 73 sous licence) ; les 53 PNG de
boutons HD et leur manifeste sont des créations originales depuis le
23 décembre 2026 ; les 13 JSON `Data/` sont
reformulés dans le schéma projet (0 dérivé listé). L'historique Git conserve aussi
`apk-work/`, `apk2-work/` et `space-arena-assets/`, retirés du suivi de l'index
le 22 décembre 2026 (copies locales, `.gitignore`). Aucune redistribution
n'est autorisée sans accord écrit des ayants droit. Les 5 presets d'export
excluent `apk-work/*`, `apk2-work/*`, `space-arena-assets/*`, `docs/*`,
`tools/*`, `android/*`, `build/*`, les APK/EXE sources et les fichiers web ;
`tools/check_export_hygiene.py` le vérifie et classe la provenance
(`--strict` échoue tant qu'il reste un héritage). Préparer une version
distribuable exige de remplacer les 822 PNG restants, puis de repartir d'un
historique Git propre (voir
`docs/COMMERCIAL_READINESS.md`).
