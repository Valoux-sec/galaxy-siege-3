# Écrans et rendus visuels — synthèse

Relevé du 2026-12-24 depuis le routeur (`scripts/autoload/router.gd`), les scènes, `Data/ui_texts.json`, `Data/ux_texts.json`, `scripts/ui/*.gd` et les PNG de `docs/renders` et `docs/audit/captures/step10`.

## Routes et captures

- 18 routes dans `Router.ROUTES` : `language_select`, `loading`, `main_menu`, `trophies`, `winroom`, `details`, `craft`, `records`, `viewer`, `render`, `generators`, `modules`, `hangar`, `map`, `farm`, `shop`, `settings`, `game`.
- 13 écrans ont un rendu courant 820×480 du 2026-12-23 dans `docs/renders/screens/` : `main_menu`, `hangar`, `map`, `game`, `farm`, `shop`, `craft`, `trophies`, `winroom`, `details`, `records`, `settings`, `modules`.
- Aucune capture publiée pour `language_select`, `loading`, `generators` et `render`.
- `viewer` n'a qu'une capture ancienne (`renders/viewer-ui.png`, 1280×720, 2026-12-01, étape 1) qui montre l'outil et le hangar de référence.
- Autres séries utiles : `docs/renders/progress/` (carte aux niveaux 0, 30, 100, 127), `docs/renders/modules/` (planche 2000×1700), `docs/renders/hangar/`, `docs/renders/responsive/` (bureau 1600×900, mobile 1600×720, tablette 1180×820), `docs/audit/captures/step10/` (fenêtre 1280×720, 2026-12-05).

## Cadrage et zone sûre

- Stage de référence : 820×480 (`App.STAGE_SIZE`), comme le SWF d'origine.
- `scripts/ui/stage_layout.gd` : au-delà de 16:9, étirement horizontal limité à +8 % sur bureau ; jusqu'à +60 % sur mobile, sinon largeur logique étendue sans étirement (20:9, 21:9) avec fond plein écran. Textes en oversampling à l'échelle réelle.
- Safe area Android (`scripts/ui/android_safe_area.gd`, `safe_area_screen.gd`) : garde de 6 % du petit côté pour les coins arrondis quand le stage touche haut et bas ; zone sûre relue toutes les 0,5 s ; 10 écrans passent par `SafeAreaScreen` (details, settings, winroom, trophies, map, records, shop, main_menu, craft, game) ; le hangar a son propre repli. Le fond reste plein écran, l'overlay et la vue de base sont repliés ensemble.

## Pattern geometry / skin / overlay et langues

- Pattern 3 fichiers : `_geometry` (nombres + `Data/ui/<écran>.json`), `_skin` (dessin statique sans état), `_overlay` (état, entrées, actions). 10 écrans découpés : mainMenu, settings, trophyRoom, winroom, details, recordsRoom, craft, mapScene, gameHud, shop. Le hangar garde son dessin dans `hangar_overlay.gd` (geometry et responsive_geometry existent).
- 11 fichiers `Data/ui/*.json` ; 69 contrôles de géométrie OK, 694 contrôles écrans OK, 351 contrôles hangar UI OK, 123 contrôles navigation carte OK.
- Langues EN (default), FR, RU : 146 textes de jeu par langue, 386 libellés UI × 3 langues, 101 libellés UX × 3 langues. Premier lancement : `language_select` → `loading` (2 s) → `main_menu`.

## Images recommandées pour le rapport (12)

| # | Image (chemin depuis docs/) | Format | Légende |
| --- | --- | --- | --- |
| 1 | `renders/screens/map.png` | 820×480 | Carte galactique : ARCHYAMN sélectionnée, danger O, coordonnées, boutons OK / info / retour |
| 2 | `renders/progress/map-level100.png` | 820×480 | Carte au niveau 100 : planètes terminées et suivantes |
| 3 | `renders/screens/hangar.png` | 820×480 | Hangar : grille 9×5, stock, fiche vaisseau 3/13, CONFIGS, SELL, LAUNCH |
| 4 | `renders/modules/module-lab.png` | 2000×1700 | Planche des 20 types et 347 modules, aperçu CABIN niveau 1 |
| 5 | `renders/screens/modules.png` | 820×480 | Laboratoire des modules en 820×480 |
| 6 | `renders/screens/game.png` | 820×480 | Partie au niveau 1 : vaisseau, ennemis, HUD complet |
| 7 | `renders/screens/main_menu.png` | 820×480 | Menu principal : logo, RECORDS, Trophies, Settings, CONTINUE |
| 8 | `renders/screens/shop.png` | 820×480 | Boutique : WEAPONS / SERVICES / PREMIUM, inventaire, fiche RIFLE GUN |
| 9 | `renders/screens/craft.png` | 820×480 | Atelier : cristaux R / G / B, ingénieurs 0/3 |
| 10 | `renders/screens/details.png` | 820×480 | Fiche ARCHYAMN : danger O, occupant WHELP |
| 11 | `renders/screens/trophies.png` | 820×480 | Trophées : Hunter, Rescuer, Builder, Huge gun |
| 12 | `renders/screens/settings.png` | 820×480 | Réglages : audio, langue EN, export/import de sauvegarde |

Autres images disponibles : `renders/screens/records.png`, `winroom.png`, `farm.png`, `renders/progress/map-start.png`, `map-level30.png`, `map-final.png`, `renders/hangar/hangar-demo.png`, `renders/responsive/mobile/map.png`.
