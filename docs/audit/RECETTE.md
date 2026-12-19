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
| 1 | Démarrage → choix de langue au premier lancement → vidéo de chargement → menu principal, Continuer, Trophées, Réglages | **Non joué** | `--verify-screens` (543 contrôles), `--verify-user-path` (133), captures et comparaison statique 11/11 (9 écarts connus bornés) |
| 2 | Menu → hangar : modules, glisser-déposer, achat/vente, amélioration | **Non joué** | `--verify-hangar-ui` (417), `--verify-ship` (224), `--verify-modules` (51), `--verify-user-path` (133) |
| 3 | Hangar → carte : défilement, sélection, verrouillage, fiche `details` | **Non joué** | `--verify-map-nav` (123), `--verify-progress` (320), `--verify-screens`, `--verify-user-path` (133) |
| 4 | Carte → partie (`level1`) : pilotage, carburant, armes, ennemis, boss | **Non joué** | `--verify-game` (1036), `--verify-enemies` (801), audit 128/128 |
| 5 | Victoire (cœur détruit) et défaite (dernière cabine détruite) | **Non joué** | `--verify-game` (1036), `--verify-crystal-return` (271), audit 128/128 par projectile réel |
| 6 | Récompense : choix, crédit des cristaux/modules, retour hangar | **Non joué** | `--verify-reward-recovery` (64), `--verify-crystal-return` (271), `--verify-game`, `--verify-user-path` (133) |
| 7 | Sauvegarde : fermeture, `.bak`, corruption volontaire, reprise | **Non joué** | `--verify-progress` (320), `--verify-crystal-return` (271), `--verify-reward-recovery` (64), `--verify-user-path` (133) |
| 8 | Écrans annexes : boutique, atelier, trophées, records, réglages, winroom | **Non joué** | `--verify-screens` (543), `--verify-ui-geometry` (69), `--verify-audio` (114), `--verify-user-path` (133) |
| 9 | Fin de partie : défaite puis nouvelle partie, fermeture/réouverture | **Non joué** | `--verify-reward-recovery` (64), `--verify-screens` (543), `--verify-user-path` (133) |
| 10 | Android réel : installation, tactile, paysage, pause/reprise, mémoire | **Non exécuté** | aucun appareil (`adb devices` vide), hyperviseur indisponible |

Total des rapports au 19 décembre 2026 : **15 suites, 4 422 contrôles, 0 échec**
(toutes les suites rejouées le 18 décembre 2026)

Le parcours automatisé `--verify-user-path` (133 contrôles) enchaîne sur un
profil isolé : tutoriel (dont bouton langue EN/FR/RU et détection de la locale
système), menu, hangar, boutique, réglages, carte, fiche, partie, victoire et
récompense, défaite, Faille, atelier, reset, trophées, records, reprise de
récompense, niveau final et `winroom`, en vérifiant le profil et son chemin de
sauvegarde à chaque transition.
(rapports dans `build/reports/**/*-report.json`, dossier ignoré) ; audit des 128 niveaux :
**1 408 contrôles, 0 échec** ; comparaison visuelle stricte : **11/11**
(`ok`/`rawOk`), dont 9 écarts connus bornés (coins vifs sur hangar, carte,
trophées, atelier et menu principal, panneau boutique rétréci, VENDRE décalé et bouton
restaurer masqué, bouton langue FR encadré, boutons inertes masqués et retour encadré
dans records, HUD `level1`, et planètes de fond redessinées sur une base commune
dans les décors de carte, trophées, boutique, réglages, atelier et jeu ; `winroom`
et `details` restent sous les seuils). Voir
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
