# Fiche de recette manuelle

**Date de la fiche : 20 décembre 2026.**
**Statut : session humaine NON exécutée.** Aucune personne n'a joué le parcours
complet dans cette passe ; les colonnes « Manuel » restent donc vides ou
« non joué ». Ce document décrit le parcours à faire, ce que l'automatisation
couvre déjà et ce qu'elle ne remplace pas.

- Version : `0.10.0-step10`, Godot 4.7.2.stable.
- Build Windows : `GalaxySiege3.exe` du 20 décembre 2026, 214 417 168 o,
  SHA-256 `91415dd37a9be330b0e987e4f741fae3a85f27cfa7756f8f73f2a58e5ba94ecc`
  (voir [`RELEASE.md`](RELEASE.md)).
- Profil conseillé : dossier `APPDATA` temporaire vide pour ne pas toucher la
  sauvegarde réelle.
- Android : non testé sur appareil physique ni émulateur (voir
  [`ANDROID.md`](ANDROID.md)).

## 1. Parcours demandé et couverture automatisée

| # | Étape | Résultat manuel (20 déc. 2026) | Couverture automatisée disponible |
| ---: | --- | --- | --- |
| 1 | Démarrage → choix de langue au premier lancement → écran de chargement (titre en fondu, 2 s ; vidéo retirée des sources le 21 décembre 2026) → menu principal, Continuer, Trophées, Réglages | **Non joué** | `--verify-screens` (689 contrôles), `--verify-user-path` (134), captures et comparaison statique 11/11 (10 écarts connus bornés) |
| 2 | Menu → hangar : modules, glisser-déposer, achat/vente, amélioration | **Non joué** | `--verify-hangar-ui` (456), `--verify-ship` (310, dont historique économique et coûts 3 800), `--verify-modules` (59), `--verify-user-path` (134) |
| 3 | Hangar → carte : défilement, sélection, verrouillage, fiche `details` | **Non joué** | `--verify-map-nav` (123), `--verify-progress` (371), `--verify-screens`, `--verify-user-path` (134) |
| 4 | Carte → partie (`level1`) : pilotage, carburant, armes, ennemis, boss | **Non joué** | `--verify-game` (1189), `--verify-enemies` (903, dont rôles renforcés et 3 paliers du boss avec télégraphes, vulnérabilité et récompense), audit comportemental 128/128 (2 048 contrôles, paliers 2 et 3, 3 zones télégraphiées, vulnérabilité 72 images, récompense base + 2) |
| 5 | Victoire (cœur détruit) et défaite (dernière cabine détruite) | **Non joué** | `--verify-game` (1189, dont 38 contrôles de l'écran de fin refondu : neuf cas de mission, ventilation, héritage, reprise, HUD masqué, ratios mobiles), `--verify-crystal-return` (275), audit 128/128 par projectile réel |
| 6 | Récompense : choix, crédit des cristaux/modules, retour hangar | **Non joué** | `--verify-reward-recovery` (71, dont sélection sans dépense puis CONFIRMER), `--verify-crystal-return` (275), `--verify-game`, `--verify-user-path` (134) |
| 7 | Sauvegarde : fermeture, `.bak`, corruption volontaire, reprise, export/import par code | **Non joué** | `--verify-progress` (371), `--verify-crystal-return` (275), `--verify-reward-recovery` (71), `--verify-user-path` (134), `--verify-ship` (310), `--verify-screens` (689, dont écritures atomiques UX et langue) |
| 8 | Écrans annexes : boutique, atelier, trophées, records (panneau historique paginé EN/FR/RU), réglages, winroom | **Non joué** | `--verify-screens` (689, dont panneau historique), `--verify-ui-geometry` (69), `--verify-audio` (130, dont réglages atomiques et pause d'application), `--verify-user-path` (134) |
| 9 | Fin de partie : défaite puis nouvelle partie, fermeture/réouverture | **Non joué** | `--verify-reward-recovery` (71), `--verify-screens` (689), `--verify-user-path` (134) |
| 10 | Android réel : installation, tactile, paysage, pause/reprise, mémoire | **Non exécuté** | aucun appareil (`adb devices` vide), hyperviseur indisponible |

Total des rapports au 20 décembre 2026 : **15 suites, 5 039 contrôles, 0 échec**
(toutes les suites rejouées le 20 décembre 2026)

Mise à jour du 21 décembre 2026 après le kit graphique du lance-roquettes :
**15 suites, 5 054 contrôles, 0 échec** (`--verify-game` 1 189).

Mise à jour du 23 décembre 2026 : **15 suites, 5 064 contrôles, 0 échec**
(`--verify-game` 1 189, `--verify-screens` 689, `--verify-audio` 130), après
ajout des tests d'écriture atomique (état UX, langue, réglages audio) et de
pause audio d'application.

Phase 3 du 19 décembre 2026 : les tests couvrent aussi les comportements
distincts des rôles (fureur, récupération exposée, ciblage distant, surcharge)
et les paliers du boss (attaques télégraphiées, fenêtres de vulnérabilité avec
armes figées, récompense adaptée), avec 5 nouveaux contrôles par niveau et une
sonde comportementale dans l'audit des 128 niveaux (paliers 2 et 3 franchis,
3 zones télégraphiées 46 images, vulnérabilité 72 images, reprise, victoire
par projectile et récompense base + 2) ; la lisibilité en main reste à vérifier.

Passe du 19 décembre 2026 — historique économique et rééquilibrage :
l'historique des gains et dépenses (schéma `saveVersion` 6, 100 entrées,
9 types, 4 monnaies, panneau records paginé de 7 lignes, 18 clés EN/FR/RU),
le supplément tardif (+496 cristaux, budget effectif 13 468), les paliers
cosmétiques à 3 800 cristaux et le tirage corrigé (HEAL/CALL/NUKE tirables)
sont couverts par `--verify-ship` (310), `--verify-progress` (371),
`--verify-farm` (192), `--verify-ship`/`--verify-screens` pour la migration
et le panneau ; aucune vérification manuelle de ces
écrans ni de l'équilibre ressenti.

Passe du 19 décembre 2026 : les tests couvrent aussi l'export/import de
sauvegarde dans les réglages (12 contrôles UI) et le cadrage 21:9, mais la copie
et la lecture du presse-papiers sur Android, les interruptions réelles et
l'écoute audio restent à vérifier sur téléphone physique.

Le parcours automatisé `--verify-user-path` (134 contrôles) enchaîne sur un
profil isolé : tutoriel (dont bouton langue EN/FR/RU et détection de la locale
système), menu, hangar, boutique, réglages, carte, fiche, partie, victoire et
récompense, défaite, Faille, atelier, reset, trophées, records, reprise de
récompense, niveau final et `winroom`, en vérifiant le profil et son chemin de
sauvegarde à chaque transition.
(rapports dans `build/reports/**/*-report.json`, dossier ignoré) ; audit des 128 niveaux :
**2 048 contrôles, 0 échec** ; comparaison visuelle stricte : **11/11**
(`ok`/`rawOk`), dont 10 écarts connus bornés (coins vifs sur hangar, carte,
trophées, atelier et menu principal, panneau boutique rétréci, VENDRE décalé et bouton
restaurer masqué, bouton langue FR encadré, boutons inertes masqués et retour encadré
dans records, HUD `level1`, planètes de carte et de fiche régénérées par IA, et planètes de fond `Space_p1/p2/p3` régénérées par IA le 20 décembre 2026
dans les décors de carte, trophées, boutique, réglages, atelier et jeu ; `winroom`
et `details` restent sous les seuils). Voir
[`TECHNICAL.md`](../TECHNICAL.md) §4 et [`GAMEPLAY.md`](GAMEPLAY.md).

## 2. Ce que la recette manuelle doit vérifier en plus

- le ressenti réel des contrôles clavier/souris/tactile et de la caméra ;
- la lisibilité des textes, boutons et HUD aux résolutions usuelles ;
- le fondu du titre puis le passage automatique au menu après 2 s sans action,
  et le saut facultatif par clic, touche ou Retour Android (la vidéo
  `loading.ogv` n'est plus dans les sources depuis le 21 décembre 2026 ; les
  artefacts antérieurs l'embarquent encore, voir [`RELEASE.md`](RELEASE.md)) ;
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



