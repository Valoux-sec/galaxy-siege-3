# Captures responsive

Captures Windows du jeu à trois tailles de fenêtre, avec cinq écrans par taille.

| Vue | Résolution | Dossier |
| --- | --- | --- |
| Mobile, téléphone en paysage | 1600 × 720 (20:9) | `mobile/` |
| Tablette en paysage | 1180 × 820 (4:3) | `tablet/` |
| Bureau | 1600 × 900 (16:9) | `desktop/` |

Écrans : `main-menu`, `hangar`, `map`, `shop`, `game`.

## Régénération

```bash
bash tools/capture_responsive.sh
```

Le script utilise `tools/godot/Godot_v4.7.2-stable_win64_console.exe` et
`--capture-ui`. Il faut une session Windows avec rendu OpenGL : `--headless`
ne produit pas d'image. Les captures `game` passent par
`tools/capture_game_centered.gd`, qui reprend le cadrage des rendus de
référence (vaisseau de démonstration, caméra centrée).

## Cadrage

- `StageLayout` garde les proportions du stage 820 × 480 pour les écrans
  jusqu'à 16:9 (+8 %). Une fenêtre 4:3 (tablette) garde des bandes en haut et
  en bas.
- Sur un écran plus large que 16:9 (mobile 20:9), le hangar étend son stage
  jusqu'aux bordures latérales : le fond remplit la largeur, les commandes
  restent ancrées à droite et la grille du vaisseau s'agrandit dans l'espace
  libre entre le HUD et les bordures.
- Sur Android en paysage, le hangar garde son fond et son décor plein écran,
  mais replace l'overlay (HUD, grille, vaisseau) dans la zone sûre lue par
  `DisplayServer.get_display_safe_area()` : encoche et découpes, plus une garde
  latérale de 6 % pour les coins arrondis. Bureau, headless et tablette 4:3
  (stage en bandes) gardent leur cadrage. Aucun appareil Android n'a servi à
  vérifier ce placement.
- Les captures `game` montrent le vaisseau entier. La vue de départ réelle le
  place au bord bas du niveau, comme dans le jeu.
- Les panneaux bas de `map` et `shop` sont coupés au bord bas dans les rendus
  de référence 820 × 480 aussi. Les captures sont fidèles à ce cadrage.

## Limite

Ces images viennent de Windows, par redimensionnement de la fenêtre. Aucun
appareil mobile ou tablette réel n'a été utilisé.
