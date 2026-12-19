# Registre des découvertes — étape 10

État au **18 décembre 2026**. Chaque entrée indique l'emplacement, l'état
observé, la différence avec l'AS3, la décision et le résultat vérifié.

Catégories : **B** bloquant, **D** différence importante avec l'original,
**T** amélioration technique recommandée, **F** amélioration facultative.

## 1. Défauts et différences traités

| ID | Cat. | Description | Correction | Résultat |
| --- | :---: | --- | --- | --- |
| STEP10-01 | D | Menu principal absent | route `main_menu`, écran `scenes/main_menu.tscn`, overlay à quatre boutons | route après l'écran de chargement vidéo, 4 boutons, captures, contrôles écran |
| STEP10-02 | D | Écran des trophées absent | `scenes/trophies.tscn`, sélection, compteurs, défilement, description | 5 noms, `WINNER` sélectionné, bornes testées, capture |
| STEP10-03 | D | Écran final absent | route `winroom`, affichage final, validation `WINNER`, retour hangar | capture du binaire, `WINNER` validé |
| STEP10-04 | D | `SAVE20` validé au premier sauvetage | compteur `achievementCounts`, seuil 10, compteur figé | 0/10 à 9, validé à 10 |
| STEP10-05 | D | `KILL3BOSS`/`WINNER` non raccordés | gain `KILL3BOSS` à la victoire, `WINNER` dans `winroom` | tests de seuil 1/3, 2/3, 3/3 |
| STEP10-06 | B | Profil partiellement chargé après module invalide | candidat `ShipState` validé avant adoption | module inconnu et cellule invalide refusés |
| STEP10-07 | T | Retour du hangar fermait l'application | sauvegarde puis route `main_menu` | route couverte par tests et exécution |
| STEP10-08 | T | Réglages toujours retour hangar | `returnRoute` transmis par hangar/menu | test de route et capture |
| STEP10-09 | T | État d'appui conteneur collant | remise à faux dans `_cancel_drag()` | suite hangar |
| STEP10-10 | T | Historique de routes non borné | `MAX_HISTORY=32`, `pop_front` | suite écrans |
| STEP10-11 | T | Masquage de nœud par nom ambigu | `set_hidden_paths`, chemin hiérarchique | rendu trophées avec description conservée |
| STEP10-12 | F | Démarrages de vérification absents | `--verify-screens`, routes CLI | rapport JSON |

## 2. Différences importantes : état au 15 décembre 2026

| ID | Cat. | Description | Emplacement | État | Preuve / justification | Suite |
| --- | :---: | --- | --- | --- | --- | --- |
| STEP10-R01 | D | `details`, `recordsRoom` | `details_screen.gd`, `records_screen.gd` | résolu (hors Google Play) | routes, scènes, fiche planète, records locaux, musique 41, captures | classement/soumission Google Play hors périmètre |
| STEP10-R02 | D | `GameplayScene.reset()` après `winroom` | `winroom_screen.gd` | résolu | reset appliqué et persisté, trophées permanents conservés | — |
| STEP10-R03 | D | `KILL3BOSS` lié à la victoire | `game_screen.gd` | validé au gain | `AlienHeart.onDie` ; chaque niveau a un cœur | — |
| STEP10-R04 | D | IAP, cristaux premium, publicité récompensée | boutique / menu | absents | dépendances Google Play/Apple non reproductibles | décision produit ; ne pas simuler un achat |
| STEP10-R05 | D | Modules niveaux 11–20 | `module_catalog.gd` | résolu (règles AS3) | modules standards et nouvelles armes 60/61/62 jusqu'à 20, module fabriqué 50 jusqu'à 38 ; autres types à 20 maximum (grappin relevé de 3 à 20), récompenses 3 pour `57`, 2 pour `55`, 1 pour `56` ; `UPGRADE20` couvert | validation visuelle sur appareil |
| STEP10-R06 | D | Couverture EN/FR/RU partielle | textes / `language_select` / réglages / tutoriel / `Data/ui_texts.json` / `Data/ux_texts.json` | résolu (écrans complets) | Écran `language_select` avant l'accueil au premier lancement (choix persisté, locale système par défaut), réglages et tutoriel ; 143 textes par langue + 271 libellés UI EN/FR/RU (tous les écrans) + 101 libellés UX ; sélection clavier/manette/souris/tactile et focus visibles sur tous les écrans (`--verify-screens` 543 contrôles) | relecture par des locuteurs natifs et validation sur appareil réel |
| STEP10-R07 | F | Animations de trophées | `trophy_overlay.gd` | résolu (logique) | auto-scroll, étoiles, son 1 et notification livrés | notification Android non testée |
| STEP10-R08 | F | Retour `winroom` au hangar au lieu de fermer | `winroom_screen.gd` | conservé | choix de sécurité pour une application de bureau | — |
| STEP10-R09 | F | Défilement de la carte | `map_overlay.gd` | résolu | défilement continu avec élan ; rendu exact non comparé à une vidéo | — |
| STEP10-R10 | T | Scripts de test compilés dans les exports | `main.gd`, `export_presets.cfg` | résolu | chargement paresseux en CLI ; presets release Windows et AAB avec exclusions | build Windows release du 15 déc. |

### Passe du 18 décembre 2026

- `savePath` est propagé par toutes les routes du parcours (hangar, boutique,
  réglages, carte, fiche, menu, atelier, records, trophées, `winroom`) : un
  profil isolé reste le même jusqu'au bout.
- Les focus différés du hangar et de la carte vérifient que le nœud est encore
  dans l'arbre avant `grab_focus()`.
- Le retour de `winroom` est documenté vers le hangar, comme dans le jeu.
- `--verify-user-path` (133 contrôles) fige ce parcours sur un profil isolé.
- Le tutoriel guidé propose un bouton langue EN/FR/RU immédiat et la langue
  suit la locale du système au premier lancement ; le choix est persisté.
- Premier lancement : l'écran `language_select` s'affiche avant l'accueil et
  enregistre la langue choisie, utilisée par le tutoriel et tout le jeu.
- Traductions : 271 libellés UI EN/FR/RU (`Data/ui_texts.json`), 101 libellés UX
  (`Data/ux_texts.json`) et 143 textes de données par langue ; tous les écrans
  sont couverts.
- Sélection : clavier (flèches, Tab/Maj+Tab, Entrée/Espace/Échap), manette
  (croix, stick, A/B, gâchettes), souris et tactile avec focus visible sur tous
  les écrans ; `--verify-screens` (543 contrôles) couvre cette sélection.
- Les défauts des écrans mobiles (Scores, Boutique, Trophées, Menu, Réglages)
  sont corrigés : croix et retour de records, boutons inertes masqués, panneau
  boutique rétréci, `restoreBtn` masqué, titre de trophée remonté, textes
  localisés, bouton FR encadré et fond plein stage des bandes latérales Android.

## 3. Anomalies bloquantes

Aucune anomalie **P0** n'est connue dans le chemin Windows 0.10.0. Les tests
de corruption produisent volontairement des erreurs JSON : elles sont
attendues et suivies d'un chargement sain.

## 4. Priorisation

1. **Avant une diffusion plus large** : valider Android sur appareil réel et
   faire jouer la recette humaine ; obtenir une signature de production.
2. **Parité fonctionnelle** : IAP et services Google Play si exigés ; couverture
   complète EN/FR/RU.
3. **Fidélité visuelle/audio** : comparaison temporelle avec une vidéo
   originale si elle est fournie.
4. **Technique** : profilage FPS/mémoire et tests de longue durée.
