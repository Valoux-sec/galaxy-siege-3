# Découpage des écrans : geometry / skin / overlay

## Le problème que ça résout

Un écran du projet est un `Control` qui se dessine lui-même dans `_draw()`.
Jusqu'ici chaque écran tenait dans **un seul fichier de 250 à 1 400 lignes** qui
mélangeait :

- des constantes de géométrie (`Rect2(747, 4, 64, 52)`, `Vector2(410, 380)`) ;
- du dessin (`draw_rect`, `draw_string`, `draw_texture_rect`, polices) ;
- de la souris, du tactile et du clavier (`_gui_input`, `_begin_press`, …) ;
- de l'état (`_hover_key`, `_pressed_key`, `_time`, `show_confirm`) ;
- des actions (toggle musique, remise à zéro, cycle de langue) ;

Cinq contextes dans un même fichier : pour corriger un bouton invisible, il
fallait lire 1 000 lignes en gardant en tête les quatre autres contextes. C'est
aussi ce qui rendait une édition ciblée risquée.

## Le découpage

Trois fichiers par écran, dans le même dossier que l'écran :

| fichier | contenu | dépend de |
|---|---|---|
| `<écran>_geometry.gd` | les nombres : identifiants de textures, métriques, et les accesseurs vers `Data/ui/<écran>.json` | `ui_geometry.gd` |
| `<écran>_skin.gd` | **tout le dessin**, méthodes statiques qui reçoivent le `Control` | `<écran>_geometry.gd` |
| `<écran>_overlay.gd` | état, entrées, actions ; `_draw()` délègue au skin | les deux autres |

Résultat : `settings` est passé de 281 lignes à 210 pour l'overlay, plus 112
lignes de géométrie et 114 de dessin.

### Pourquoi ces choix

**La géométrie est déjà dans le JSON.** Depuis l'étape 2, les `Rect2` et
`Vector2` vivent dans `Data/ui/<écran>.json`. Le module `_geometry` n'ajoute que
ce qui n'est pas une position : identifiants de textures du SWF d'origine,
tailles de police, rayons, couleurs de secours. Il expose un accesseur par
valeur (`music_rect()`) plutôt qu'une constante, pour qu'un test puisse vérifier
le JSON sans connaître le nom des constantes.

**Le skin est statique et reçoit le `Control`.** `draw_string`, `draw_rect`,
`draw_texture_rect` sont des méthodes de `CanvasItem` : on les appelle sur
l'instance passée en paramètre. Le skin ne conserve donc **aucun état**, ce qui
rend un rendu reproductible — indispensable pour le test golden-image.

**L'overlay réexpose la géométrie en `static var`.** `SettingsOverlay.MUSIC_RECT`
continue d'exister après le découpage, donc `settings_screen.gd` et les tests
n'ont pas eu à changer. C'est le point qui rend un découpage *incrémental*
possible : un écran peut être découpé sans casser ses appelants.

**Pas de `class_name` sur les nouveaux modules.** Une classe globale Godot est
enregistrée via `.godot/global_script_class_cache.cfg`, qui n'existe pas dans un
export : la classe serait introuvable au chargement du PCK. Les nouveaux modules
sont donc déclarés en `const X := preload(...)` par leurs utilisateurs.

**Attention aux noms qui masquent une classe native.** `const Skin := ...` est
refusé par GDScript : « The member "Skin" shadows a native class ». Utiliser des
majuscules (`GEOMETRY`, `SKIN`).

## Pièges rencontrés (les trois ont coûté un cycle de golden-test chacune)

**1. Ne pas exposer une géométrie en `static var := f()`.** Un `static var`
initialisé par un appel de fonction n'a pas de type résolvable
statiquement : tout autre script qui lit `MonOverlay.OK_RECT` échoue avec
« Could not resolve external class member ». C'est ce qui a empêché `craft` de
se compiler (21 appels dans `hangar_interaction_tests.gd`). Exposer des
**fonctions statiques** (`ok_rect()`, `add_rects()`) et adapter les appelants.
Pour `settings`/`trophyRoom`/`winroom`/`details`/`recordsRoom`/`mainMenu`/
`gameHud` personne ne relit la géométrie, donc leurs `static var` restent
inoffensifs — mais c'est une bombe à retardement au premier appelant.

**2. `match` avec `_:` en dernier bloc, dans un module préchargé.** L'analyseur
statique refuse un `match` dont le dernier cas est `_:` après des cas littéraux,
quand le script est *préloadé* (un `load()` runtime, lui, passe). Remplacer par
des `if / if / if` successifs.

**3. Indexer une constante `Dictionary`** (`const D := {"a": 1}` puis `D["a"]`)
est refusé dans le même contexte. Passer par des constantes `String` séparées
pour les préfixes, et par `.get(clé, défaut)` pour les tables de Rect.

Le symptôme des trois est le même et il est trompeur : **rien n'est dessiné du
tout**, parce que le module ne compile pas et que son appelant échoue en chaîne.
Le décor de la scène (rendu par SceneView) reste visible, donc l'écran a l'air
« presque bon ». Seul le golden-image test l'attrape.

## Procédure pour découper un écran

1. **Lire le fichier et classer chaque ligne** en géométrie / dessin / entrée /
   état / action. Ne rien déplacer avant d'avoir ce tableau.
2. **Créer `_geometry`** : y mettre les constantes non géométriques (textures,
   tailles, couleurs de secours) et un accesseur statique par valeur du JSON.
   Les couleurs de dessin restent dans le skin, sauf si un test les vérifie.
3. **Créer `_skin`** : copier les méthodes `_draw*` en statiques, en remplaçant
   chaque lecture d'état (`_hover_key`, `_time`, `show_confirm`) par un
   paramètre, et chaque `draw_xxx(...)` par `overlay.draw_xxx(...)`.
4. **Réduire l'overlay** : il ne garde que l'état et les entrées, et son
   `_draw()` appelle `SKIN.draw(self, …)`. Les `static var` de géométrie
   redirigent vers `_geometry` pour préserver l'API publique.
5. **Vérifier** — les trois portes doivent rester vertes, sinon le rendu a
   changé et ce n'est plus un refactor :

```bash
node tools/pck/build_runner.mjs --exe GalaxySiege3.exe --out build/gs3-run.exe
build\gs3-run.exe -- --render-screens=build/renders --verify-screens-compare
build\gs3-run.exe -- --verify-screens
build\gs3-run.exe -- --verify-hangar-ui      # pour les écrans liés au hangar
```

Un `diff` non nul sur l'écran découpé signifie une différence de dessin
introduite au passage (largeur de label décalée, ordre de dessin, constante
modifiée). Corriger jusqu'à obtenir 0.0000 avant de commiter.

## Reste à faire

Découpés : `settings`, `trophyRoom`, `winroom`, `details`, `recordsRoom`,
`mainMenu`, `gameHud`, `craft`, `mapScene` — neuf écrans, tous vérifiés à
`diff 0.0000` sur le test golden-image.

À découper (même procédure) :

| écran | fichier actuel | lignes | particularité |
|---|---|---|---|
| `shop` | `scripts/shop/shop_overlay.gd` | 1 306 | **dépose le dessin sur des couches séparées** : `_build_layers()` crée deux `ShopLayer` et les `_paint_*(canvas: CanvasItem)` dessinent sur le canvas de la couche, pas sur l'overlay. Le skin doit donc prendre un `CanvasItem` et non un `Control` (les méthodes `draw_*` existent sur les deux). Lire `Data/ui/shop.json` pour les 12 rects déjà extraits. |
| `hangar` | `scripts/hangar/hangar_overlay.gd` | 1 724 | le plus gros : grille de modules, glisser-déposer, HUD, sélection, vente. Les rectangles par défaut sont dans `hangar_geometry.gd` ; la géométrie responsive (rectangles par instance dans `Frame` typée et calcul de grille) est regroupée dans `hangar_responsive_geometry.gd`. Le dessin reste dans l'overlay. Son interaction (`_begin_press` / `_move_pointer` / `_end_press`) est déjà pilotée par `hangar_interaction_tests.gd` via `.call(...)`, donc les noms de méthodes à conserver sont connus. Sur Android en paysage, `hangar_screen.gd` place l'overlay dans la zone sûre calculée par `scripts/ui/android_safe_area.gd` (encoche et coins arrondis) pendant que le fond reste plein écran ; bureau et tablette 4:3 ne changent pas. |

Trois raccourcis apparus en découpant les écrans de menu, à reprendre partout :

- `winroom` décrit ses trois lignes de victoire en **données**
  (`{"key", "y", "size", "color"}`) et son skin n'est plus qu'une boucle ;
- `recordsRoom` décrit ses trois lignes de records de la même façon, avec la
  valeur choisie par nom (`score`, `level_plus_one`, `tries`) ;
- `mainMenu` décrit ses cinq boutons en données (`{"key", "label"}`), avec
  `label_of()` qui résout `text:CLÉ` depuis `Data/texts.json`. Le survol et la
  détection de clic se font alors par une boucle sur la même liste : un bouton
  ajouté au JSON et à `BUTTONS` fonctionne sans toucher au dessin ni aux
  entrées.

Ne découper qu'un écran par commit, avec les trois portes vertes.