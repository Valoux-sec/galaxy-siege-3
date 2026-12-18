# Captures responsive

Captures Windows du jeu à trois tailles de fenêtre, avec cinq écrans par taille,
plus une capture mobile de contrôle de l'inventaire de la boutique
(`mobile/shop-inventory-35.png`).

| Vue | Résolution | Dossier |
| --- | --- | --- |
| Mobile, téléphone en paysage | 1600 × 720 (20:9) | `mobile/` |
| Tablette en paysage | 1180 × 820 (4:3) | `tablet/` |
| Bureau | 1600 × 900 (16:9) | `desktop/` |

Écrans : `main-menu`, `hangar`, `map`, `shop`, `game`.

La capture `mobile/shop-inventory-35.png` montre la boutique mobile avec
35 modules : nouvel HUD d'inventaire cadré à 12 px des bords de la zone sûre
(4 colonnes de cases agrandies, en-tête, flèches et aide dans le panneau),
grille boutique élargie à la largeur de la rangée information + VENDRE
(cartes de 74 px, 6 colonnes, pas de 113,28 px, jusqu'à 18 cartes sur 3
rangées, piste de défilement au bord droit de la vue ; 20 articles débloqués :
6 armes, 7 services, 7 premium ; en 820/compact, la grille reste à 5 colonnes),
derrière page (23 modules visibles sur 35, dernière rangée partielle),
et rangée panneau d'information + VENDRE centrée, sans recouvrement. Sur mobile, le HUD cadré remplace le
panneau du décor dans tous les formats : en 16:9 ou avec une grande encoche
(< 968 px logiques), il devient un panneau compact à 8 px des bords (cases de
40 px) au-dessus de la rangée basse. Ces deux cadrages avec encoche Android
sont simulés dans `--verify-screens` : l'overlay est replié dans la zone sûre
et le panneau garde ses marges. Avec encoche, un glissement tactile d'une
case de l'inventaire cadré vers VENDRE vérifie la vente en 20:9 (HUD large)
et en 16:9 (HUD compact, overlay réduit et centré).

## Régénération

```bash
bash tools/capture_responsive.sh
```

Le script utilise `tools/godot/Godot_v4.7.2-stable_win64_console.exe` et
`--capture-ui`. Il faut une session Windows avec rendu OpenGL : `--headless`
ne produit pas d'image. Les captures `game` passent par
`tools/capture_game_centered.gd`, qui reprend le cadrage des rendus de
référence (vaisseau de démonstration, caméra centrée). La capture de
l'inventaire passe par `tools/capture_shop_inventory.tscn` (1600 × 720,
35 modules, dernière page).

## Cadrage

- `StageLayout` garde les proportions du stage 820 × 480 pour les écrans
  jusqu'à 16:9 (+8 %) sur bureau. Sur mobile (Android/iOS), l'étirement
  horizontal est autorisé jusqu'à 60 % pour remplir toute la largeur des
  écrans 20:9 et 21:9. Une fenêtre 4:3 (tablette) garde des bandes en haut et
  en bas.
- Les captures `mobile/` simulent le cadrage mobile sur Windows avec
  `--fill-width` ; les menus et écrans qui gardent `StageLayout.apply()` y
  sont étirés en pleine largeur, tandis que le hangar, la partie (campagne et
  Faille) et le portail Faille gardent leur stage étendu sans étirement.
- Sur un écran plus large que 16:9 (mobile 20:9), le hangar étend son stage
  jusqu'aux bordures latérales : le fond remplit la largeur, les commandes
  restent ancrées à droite et la grille du vaisseau s'agrandit dans l'espace
  libre entre le HUD et les bordures. La partie et le portail Faille font de
  même : cadre de jeu 820 × 480 centré, décor (nébuleuse, planètes, terrain)
  prolongé dans les marges, HUD ancré aux bords réels du stage ; la capture
  `mobile/game.png` montre ce cadrage.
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
