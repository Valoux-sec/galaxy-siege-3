# Pipeline de données (étape 0)

Convertit les données d'éditeur extraites de l'APK en JSON et fournit un rendu de
contrôle des 11 scènes nommées. Aucune donnée n'est inventée : chaque valeur vient
des blobs `DefineBinaryData`, de `symbols.csv` ou des scripts AS3 décompilés.

## Commandes

```bash
# Conversion (idempotente, sans dépendance externe)
python tools/convert_apk.py

# Ré-extraction complète si apk-work/ est absent (FFDec + Java requis)
python tools/convert_apk.py --extract

# Statistiques de modules (variantes RNG A/B)
python tools/compute_module_stats.py

# Rendu de contrôle : serveur à la RACINE du projet (les sprites restent dans apk-work/)
python -m http.server 8765 --bind 127.0.0.1
# puis http://127.0.0.1:8765/Data/control/index.html?scene=hangar
```

`Data/manifest.json` contient les empreintes SHA-256 des entrées et sorties, les
compteurs et les limites connues. Le script n'écrit aucune date : deux exécutions
sur les mêmes entrées produisent des fichiers identiques.

## Entrées → sorties

| Sortie | Contenu | Source |
| --- | --- | --- |
| `Data/scenes.json` | 11 scènes nommées, arbre complet (classe, attributs typés, enfants) | `5_scenes_xml*.bin` |
| `Data/objects.json` | 127 objets de bibliothèque référencés par `libReference` | `8_objects_xml.bin` |
| `Data/textures.json` | 205 textures : nom de classe, rect, point milieu, sprite lié | `1_greest_xml.bin` + `symbols.csv` |
| `Data/symbols.json` | 289 symboles `id → nom`, dossier de frames, taille | `symbolClass/symbols.csv` |
| `Data/sounds.json` | 65 sons : index, classe, id de caractère, MP3, taille | `2_sounds_xml.bin` + `sounds/*.mp3` |
| `Data/fonts.json` | 1 police bitmap Days One (153 glyphes, atlas original) + TTF Days One ; l'ancien atlas Walibi (189 glyphes) est remplacé par `tools/build_original_font_atlas.py` le 22 décembre 2026 | `4_fonts_xml.bin` + `fonts/*.ttf` |
| `Data/texts.json` | 146 clés, sections `default` et `ru` | `3_text_txt*.bin` |
| `Data/texts_fr.json` | 146 clés françaises ajoutées par la reconstruction | traduction manuelle |
| `Data/ui_texts.json` | 312 libellés d'interface EN/FR/RU ajoutés par la reconstruction (fusionnés après validation) | traduction manuelle |
| `Data/class_registry.json` | `classID → nom de classe` | `7_classes_xml.bin` |
| `Data/modules.json` | 20 types : prix, ordre des paramètres, croissance, visuel, déblocages | `Player.as`, `ParametersSet.as`, `Module.as` |
| `Data/enemies.json` | tailles, génération, vagues, plafond d'ennemis | `Alien*.as`, `Wave.as`, `Galaxy.as` |
| `Data/levels.json` | 128 niveaux, carte, récompenses, économie, port 9×5, schéma de sauvegarde | `Galaxy.as`, `Hangar.as`, `Player.as` |
| `Data/control/index.html` | rendu de contrôle (voir plus bas) | `tools/control_viewer.html` |

## Conventions de conversion

- **Attributs typés** : `true/false` → booléens, entiers/décimaux → nombres, `NaN` →
  `null`. Les attributs absents ne sont pas ajoutés.
- **Scènes** : les 402 entrées `HISTORY:*` (états d'undo de l'éditeur MEngine) sont
  exclues ; les 11 scènes nommées conservent l'ordre et la hiérarchie d'origine.
- **Texture → sprite** : `greest.cn` est le nom de classe ; `symbols.csv` donne l'id
  de caractère, puis le dossier `DefineSprite_<id>_<nom>` fournit les frames PNG.
  202/205 textures sont liées. Les 3 restantes : `NoImagePic` (ids 0 et 8, texture
  nulle) et `InG_resur_ fuel` (icône sans symbole exporté, nom avec espace).
- **Rendu des textures** (vérifié dans `MSprite.as` / `MFillSprite.as`) : le quad est
  `[-1,1]`, `w_Global = scaleX × largeur/2`, donc les textures sont **centrées sur
  l'origine du nœud**, décalées de `-mid`. `rect.x/rect.y` ne servent qu'au packing
  de l'atlas. Les frames FFDec sont recadrées sur leur contenu : le viewer les
  dessine à leur **taille naturelle**, centrées (le `w/h` greest est la cellule
  d'atlas, pas la taille du PNG — l'étirer déforme les titres). Pour `MFillSprite`,
  les UV sont répétés `x_repeat/y_repeat` fois sur la même surface : le viewer
  découpe la surface en autant de tuiles.
- **Transformations** : `x/y`, `r` (radians), `scaleX/scaleY`, `alpha`, `visible`.
  `scale` est une propriété uniforme redondante : ne pas la multiplier avec
  `scaleX/scaleY` (4 nœuds divergent dans les scènes).
- **Textes** : les `MTextField` ne sont pas rendus (police bitmap + contenu
  dynamique). Le contenu est dans `texts.json`. Les libellés d'interface ajoutés
  par la reconstruction vivent dans `Data/ui_texts.json` (EN/FR/RU), fusionnés
  par `DataStore` après validation du manifeste.
- **Sons** : 65 fichiers (18 musiques, 47 effets), liés par le nom de classe.

## Rendu de contrôle

`Data/control/index.html` affiche les scènes à l'échelle 820×480, textures d'origine
comprises, avec sélection de scène, arbre des nœuds, panneau d'attributs bruts,
contours, noms et grille 50 px. Le paramètre `?scene=<nom>` ouvre directement une
scène (`hangar`, `mapScene`, `trophyRoom`, `shop`, `settings`, `level1`, `mainMenu`,
`winroom`, `details`, `recordsRoom`, `craft`).

Le viewer ne copie aucun asset : il lit les PNG dans `apk-work/decompiled/sprites/`
via le serveur local. Il ne remplace pas le jeu :

- les éléments construits au runtime (vaisseau, modules du port, tuiles de la carte,
  textes, boutons générés) sont absents ou réduits à leurs conteneurs ;
- `MTileGrid` n'est pas dessiné (la carte de `level1` est vide dans les données) ;
- le calque `fader` (voile de transition, alpha 0,95) est ignoré pour laisser voir
  la scène ;
- aucune animation n'est jouée : l'image `frame` demandée, sinon la première.

Captures de référence : `docs/renders/full-hangar.png`, `full-mainMenu.png`,
`full-level1.png`, `full-details.png`.

## Modules : deux corrections issues du code

1. `ParametersSet.setPrice()` n'ajoute pas `price` à `all`. Le prix ne subit donc
   **aucun pas aléatoire** ; il ne croît que par `priceStep()` (`+ start × max(2,n)/3`).
   La table `docs/MODULE-TABLE.md` a été recalculée en conséquence.
2. L'ordre des paramètres dans `all` est celui des appels de `Player.initModilesTable()`
   (et non l'ordre de déclaration) ; il détermine quel paramètre reçoit chaque pas.
   `Data/modules.json` conserve cet ordre exact.

Le prix et les PV de niveau 1 sont certains. Les valeurs de niveaux supérieurs restent
**calculées** : la sémantique du débordement `uint` d'AS3 (variantes A/B de
`docs/module_stats.json`) doit être confirmée sur appareil (hangar niveaux 3-5).

## Limites connues

- `docs/MODULE-TABLE.md` : variante B retenue, non validée par captures du jeu.
- Les achats intégrés sont exclus : les modules premium restent documentés dans
  `modules.json` (`premium: true`, `premiumUnlocks`), sans mode d'acquisition.
- Aucun asset n'est dupliqué dans `Data/` ; les exports restent la source unique.
