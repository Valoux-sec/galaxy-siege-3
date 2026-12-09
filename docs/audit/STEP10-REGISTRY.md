# Registre des découvertes — étape 10

Version 0.10.0-step10. Chaque entrée indique l'emplacement, l'état observé,
la différence avec l'AS3, la décision et le résultat vérifié.

Catégories : **B** bloquant, **D** différence importante avec l'original,
**T** amélioration technique recommandée, **F** amélioration facultative.

## 1. Défauts et différences traitées

| ID | Cat. | Description | Emplacement | État initial | Différence / preuve AS3 | Correction | Résultat |
| --- | :---: | --- | --- | --- | --- | --- | --- |
| STEP10-01 | D | Menu principal absent | `scripts/main.gd`, `Router` | démarrage direct au hangar | `MainMenu.as` est la scène de lancement ; symboles et textures présents | routes `main_menu`, écran `scenes/main_menu.tscn`, overlay à quatre boutons | route par défaut, 4 boutons, captures 1280/800/1920, 5 contrôles `--verify-screens` |
| STEP10-02 | D | Écran des trophées absent | `scripts/menu/` | simple stockage de booléens | `TrophyRoom.as`, `Data/scenes.json` : 5 trophées, `countToGive` | `scenes/trophies.tscn`, sélection, compteurs, défilement, description | 5 noms, `WINNER` sélectionné, bornes de défilement testées, capture |
| STEP10-03 | D | Écran final absent | `scripts/menu/winroom_screen.gd` | retour à la carte après le niveau 127 | `WinRoom.as` valide `WINNER` | route `winroom`, affichage final, validation `WINNER`, retour menu | capture du binaire, `WINNER` validé dans `--verify-screens` |
| STEP10-04 | D | `SAVE20` validé au premier sauvetage | `ship_state.gd`, `Resource.as` | `achievements["SAVE20"] = true` immédiat | `Resource.as` appelle `giveIt` à chaque ressource ; `countToGive=10` | compteur `achievementCounts`, seuil 10, compteur figé | test 0/10 à 9, validé à 10, compteur 10 |
| STEP10-05 | D | `KILL3BOSS`/`WINNER` non raccordés | `game_screen.gd`, `winroom_screen.gd` | compteurs sans déclencheur complet | `AlienHeart.onDie` et `WinRoom.onShow` | gain `KILL3BOSS` à la victoire (cœur objectif de chaque niveau), `WINNER` dans `winroom` | tests de seuil 1/3, 2/3, 3/3 et validation `WINNER` |
| STEP10-06 | B | Profil partiellement chargé après JSON valide mais module invalide | `ship_state.gd:from_dict` | mutation directe de l'état courant | la lecture doit être tout-ou-rien | candidat `ShipState`, validation modules/coordonnées/emplacements/IDs, adoption finale | module inconnu et cellule invalide refusés, état et taille conservés |
| STEP10-07 | T | Retour du hangar fermait l'application | `hangar_screen.gd` | pas de `handle_back` | `mainMenu` doit rester accessible | sauvegarde puis route `main_menu` | route couverte par tests et exécution |
| STEP10-08 | T | Réglages toujours retour hangar | `settings_screen.gd` | `Router.goto("hangar")` codé en dur | retour au contexte d'ouverture | `returnRoute` transmis par hangar/menu | test de route et capture |
| STEP10-09 | T | État d'appui conteneur collant après annulation | `hangar_overlay.gd` | `_container_down` non remis à faux | robustesse des entrées | remise à faux dans `_cancel_drag()` | suite hangar 26/26 |
| STEP10-10 | T | Historique de routes non borné | `router.gd` | ajout à chaque navigation | usage prolongé | `MAX_HISTORY=32`, `pop_front` | suite écrans 18/18 |
| STEP10-11 | T | Masquage de nœud par nom ambigu | `scene_view.gd` | deux nœuds `container` | `trophyRoom` réutilise le nom | `set_hidden_paths`, chemin hiérarchique | rendu trophées avec description conservée |
| STEP10-12 | F | Démarrages de vérification absents pour les nouveaux écrans | `app.gd`, `main.gd` | aucune suite dédiée | reproductibilité | `--verify-screens`, `--main-menu`, `--trophies`, `--winroom` | 18 contrôles, rapport JSON |

## 2. Différences importantes identifiées mais non corrigées

| ID | Cat. | Description | Emplacement | État | Preuve / justification | Suite recommandée |
| --- | :---: | --- | --- | --- | --- | --- |
| STEP10-R01 | D | `details`, `recordsRoom` partiels | `details_screen.gd`, `records_screen.gd` | partiels | routes et scènes présentes ; fiche de planète et records locaux incomplets ; `craft` est présent | compléter leurs données et interactions |
| STEP10-R02 | D | `GameplayScene.reset()` après `winroom` | `winroom_screen.gd` | résolu | reset appliqué à l'affichage, persisté immédiatement ; trophées permanents conservés ; reprise après kill couverte | — |
| STEP10-R03 | D | `KILL3BOSS` non lié à un signal de destruction du cœur | `game_screen.gd` | validé au gain | `AlienHeart.onDie` ; tous les niveaux ont un cœur, donc équivalence en jeu normal | exposer `boss_defeated` et déplacer le gain dans ce chemin |
| STEP10-R04 | D | IAP, cristaux premium, publicité récompensée | boutique / menu | absents | dépendances Google Play/Apple non reproductibles | décision produit ; ne pas simuler un achat |
| STEP10-R05 | D | Modules niveaux 11–20 | `module_catalog.gd` | résolu (calculé) | plafond 20 pour 10/15/30 ; statistiques calculées par le modèle AS3 ; `UPGRADE20` couvert | valider les valeurs sur appareil |
| STEP10-R06 | D | Couverture EN/FR/RU partielle | textes / menu / réglages | résolu pour le sélecteur | 143 textes par langue ; sélecteur et persistance présents | étendre les libellés codés en dur |
| STEP10-R07 | F | Animations de trophées absentes | `trophy_overlay.gd` | écran statique + survol | `TrophyRoom.scrolledToAchievement` : étoiles, son, auto-scroll | reproduire après capture de référence |
| STEP10-R08 | F | Retour `winroom` au hangar au lieu de fermer les scènes | `winroom_screen.gd` | conservé | choix de sécurité pour une application de bureau | — |
| STEP10-R09 | F | Carte par pas, pas scroll continu | `map_overlay.gd` | pas de défilement | simplification documentée | animation de carte |
| STEP10-R10 | T | Scripts de test compilés dans les exports | filtres d'export | `menu_tests.gdc` etc. présents | les suites sont préchargées par `main.gd` | séparer un build de release d'un build de test |

## 3. Anomalies bloquantes

Aucune anomalie **P0** n'est connue dans le chemin Windows 0.10.0. Les tests
de corruption produisent volontairement des erreurs JSON : elles sont
attendues et suivies d'un chargement sain.

## 4. Priorisation

1. **Avant une diffusion plus large** : décider du reset final, brancher
   `KILL3BOSS` sur la destruction du cœur, valider Android sur appareil.
2. **Parité fonctionnelle** : `details`, `recordsRoom`, IAP ; les modules
   11–20 et le sélecteur EN/FR/RU sont déjà en place, la couverture des libellés
   reste à étendre.
3. **Fidélité visuelle/audio** : animations de trophées, transitions,
   trajectoires de boss, comparaison temporelle avec une vidéo originale.
4. **Technique** : build de release sans scripts de test, profilage
   FPS/mémoire, signature de production.
