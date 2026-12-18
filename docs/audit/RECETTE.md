# Fiche de recette manuelle

**Date de la fiche : 15 décembre 2026.**
**Statut : session humaine NON exécutée.** Aucune personne n'a joué le parcours
complet dans cette passe ; les colonnes « Manuel » restent donc vides ou
« non joué ». Ce document décrit le parcours à faire, ce que l'automatisation
couvre déjà et ce qu'elle ne remplace pas.

- Version : `0.10.0-step10`, Godot 4.7.2.stable.
- Build Windows : `GalaxySiege3.exe` du 16 décembre 2026, 261 105 936 o,
  SHA-256 `b565090d119b0895bdde0def2acb7ce484dcde2235ee4dd01adf2642ebfc03d9`
  (voir [`RELEASE.md`](RELEASE.md)).
- Profil conseillé : dossier `APPDATA` temporaire vide pour ne pas toucher la
  sauvegarde réelle.
- Android : non testé sur appareil physique ni émulateur (voir
  [`ANDROID.md`](ANDROID.md)).

## 1. Parcours demandé et couverture automatisée

| # | Étape | Résultat manuel (15 déc. 2026) | Couverture automatisée disponible |
| ---: | --- | --- | --- |
| 1 | Démarrage → vidéo de chargement → menu principal, Continuer, Trophées, Réglages | **Non joué** | `--verify-screens` (238 contrôles), captures et comparaison statique 11/11 (6 écarts connus bornés) |
| 2 | Menu → hangar : modules, glisser-déposer, achat/vente, amélioration | **Non joué** | `--verify-hangar-ui` (351), `--verify-ship` (194), `--verify-modules` (45) |
| 3 | Hangar → carte : défilement, sélection, verrouillage, fiche `details` | **Non joué** | `--verify-map-nav` (113), `--verify-progress` (308), `--verify-screens` |
| 4 | Carte → partie (`level1`) : pilotage, carburant, armes, ennemis, boss | **Non joué** | `--verify-game` (946), `--verify-enemies` (779), audit 128/128 |
| 5 | Victoire (cœur détruit) et défaite (dernière cabine détruite) | **Non joué** | `--verify-game` (946), `--verify-crystal-return` (271), audit 128/128 par projectile réel |
| 6 | Récompense : choix, crédit des cristaux/modules, retour carte | **Non joué** | `--verify-reward-recovery` (64), `--verify-crystal-return` (271), `--verify-game` |
| 7 | Sauvegarde : fermeture, `.bak`, corruption volontaire, reprise | **Non joué** | `--verify-progress` (308), `--verify-crystal-return` (271), `--verify-reward-recovery` (64) |
| 8 | Écrans annexes : boutique, atelier, trophées, records, réglages, winroom | **Non joué** | `--verify-screens` (238), `--verify-ui-geometry` (69), `--verify-audio` (110) |
| 9 | Fin de partie : défaite puis nouvelle partie, fermeture/réouverture | **Non joué** | `--verify-reward-recovery` (64), `--verify-screens` (238) |
| 10 | Android réel : installation, tactile, paysage, pause/reprise, mémoire | **Non exécuté** | aucun appareil (`adb devices` vide), hyperviseur indisponible |

Total des rapports au 17 décembre 2026 : **14 suites, 3 744 contrôles, 0 échec**
(suites jeu, audio, écrans et ennemis rejouées le 17 décembre, les autres rapports datent du 16 ou du 17 décembre)
(rapports dans `build/reports/**/*-report.json`, dossier ignoré) ; audit des 128 niveaux :
**1 408 contrôles, 0 échec** ; comparaison visuelle stricte : **11/11**
(`ok`/`rawOk`), dont 6 écarts connus bornés (coins vifs sur hangar, boutique,
records, trophées et menu principal, plus `level1`). Voir
[`TECHNICAL.md`](../TECHNICAL.md) §4 et [`GAMEPLAY.md`](GAMEPLAY.md).

## 2. Ce que la recette manuelle doit vérifier en plus

- le ressenti réel des contrôles clavier/souris/tactile et de la caméra ;
- la lisibilité des textes, boutons et HUD aux résolutions usuelles ;
- la lecture de la vidéo de chargement puis le passage automatique au menu
  sans action (fin de vidéo ou délai de secours), et le saut facultatif par
  clic, touche ou Retour Android ;
- la compréhension des écrans sans connaître les tests (menu, hangar, carte,
  boutique, atelier, trophées, records, `details`, réglages, `winroom`) ;
- le déroulé complet sans blocage : `menu → hangar → carte → partie →
  victoire ou défaite → récompense → sauvegarde → fermeture → reprise` ;
- la stabilité sur une session longue (mémoire, FPS, chauffe Windows/Android) ;
- l'audio à l'oreille (musiques, boucles, effets, absence de superposition) ;
- le comportement Android réel (tactile, orientation, bouton Retour,
  arrière-plan, reprise après mort du processus, mémoire).

## 3. Protocole à exécuter par un humain

1. Utiliser un profil isolé : créer un dossier temporaire vide et lancer
   l'exécutable avec `APPDATA` pointant sur ce dossier.
2. Cocher chaque étape ci-dessous, noter la date, la durée, la résolution et
   tout écart observé (capture si possible).
3. Pour la sauvegarde : jouer un niveau, fermer, relancer, vérifier la reprise ;
   sauvegarder une copie du JSON, corrompre le principal, vérifier la
   restauration `.bak` et la réécriture d'un JSON valide.
4. Rejouer le parcours sur Android réel dès qu'un appareil est disponible,
   avec les mêmes points plus le tactile, le paysage, le bouton Retour et la
   mise en arrière-plan.
5. Reporter les résultats dans la section 4 avec le hash du build testé.

## 4. Résultats de la session humaine (à remplir)

| Étape | Fait (oui/non) | Date/heure | Résolution/appareil | Observations |
| --- | :---: | --- | --- | --- |
| Menu principal | non | — | — | — |
| Hangar (achat, vente, déplacement, amélioration) | non | — | — | — |
| Carte (défilement, sélection, `details`) | non | — | — | — |
| Partie (combat, armes, boss) | non | — | — | — |
| Victoire | non | — | — | — |
| Défaite | non | — | — | — |
| Récompense | non | — | — | — |
| Sauvegarde / `.bak` / reprise | non | — | — | — |
| Fermeture et relance | non | — | — | — |
| Android réel | non | — | — | — |

**Conclusion de la recette : en attente de session humaine.** Les résultats
automatisés ci-dessus ne sont pas présentés comme une validation manuelle.
