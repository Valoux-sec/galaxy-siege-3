# Bilan général de la reconstruction

Version auditée : **0.10.0-step10** (Godot 4.7.2.stable), état des vérifications
au **15 décembre 2026**. Build Windows release reconstruit le 15 décembre 2026
(voir [`RELEASE.md`](RELEASE.md)).

> Matrice d'équilibrage détaillée des 128 niveaux, armes, boss et récompenses : [`../BALANCE-MATRIX.md`](../BALANCE-MATRIX.md).

## 1. Verdict

**La reconstruction est consolidée comme version Windows jouable, testée et
documentée. Elle n'est pas déclarée intégralement conforme à l'APK original.**
La version Android est construite et contrôlée statiquement, mais n'a pas été
exécutée sur un appareil ou un émulateur.

Le niveau de fidélité atteint est celui d'une reconstruction fonctionnelle des
systèmes principaux, des 128 niveaux et des onze écrans, avec une parité
visuelle/statique complète sur les routes rendues et une parité Android non
prouvée.

Aucune anomalie **P0** n'est connue dans le chemin Windows. Les réserves
restantes sont les services Google Play/IAP, des approximations sans vidéo de
référence et les validations impossibles dans cet environnement.

## 2. Fonctionnalités reproduites et testées

- démarrage sur le menu principal original, Continuer, Trophées, Réglages et
  classement expliqué ;
- hangar, assemblage, déplacement des modules, amélioration du vaisseau et
  lancement d'une partie ;
- carte de 128 niveaux, défilement continu avec élan et règles de déblocage ;
- chargement et configuration individuelle des 128 niveaux ;
- physique du vaisseau, carburant, caméra et bords ;
- six familles d'armes, cadence, ciblage et projectiles ;
- collisions, dégâts, boucliers et destruction des modules ;
- conditions de défaite et de victoire, dont la victoire par projectile réel
  sur les 128 niveaux ;
- ennemis de trois tailles, espion, vagues et apparitions ;
- base-boss, phases, tourelles, faisceaux, rayons, bras ravisseur et cœur ;
- ressources, grappin, conteneurs et récompenses ;
- progression, économie standard et boutique standard ;
- cinq trophées, compteurs, seuils, panneau de description et animations
  (auto-scroll, étoiles, son 1, notification) ;
- écrans `details` (fiche planète, musique 41) et `records` (records locaux),
  atelier `craft` avec textes volants ;
- écran final `winroom`, reset final persistant et validation `WINNER` ;
- sauvegarde atomique, secours `.bak`, récupération persistante et lecture
  transactionnelle ;
- routeur, transitions, retours menu/hangar/réglages, sélecteurs EN/FR/RU (réglages, tutoriel) et locale système au premier lancement ;
- 766 PNG et 65 MP3 intégrés aux données et aux exports ;
- build Windows release autonome sans scripts de test, presets release
  Windows/AAB excluant tests et outils de développement.

## 3. Corrections et compléments récents

1. `details` et `recordsRoom` livrés ; `mainMenu`, `trophyRoom`, `winroom`,
   `craft` et `details` routés.
2. Reset final de `winroom` appliqué et persisté, trophées permanents conservés.
3. Modules 1–20 pour les armes 10/15/30, module fabriqué 50 jusqu'à 38 ;
   autres types à 20 maximum (grappin relevé de 3 à 20), avec les plafonds de
   récompense 3 pour `57`, 2 pour `55`, 1 pour `56`.
4. Animations de trophées et de l'atelier, défilement continu de la carte.
5. Rayons et bras du boss alignés sur les classes AS3 ; faisceaux à émetteurs oscillants lents autour du cœur (période ~177–199 frames, proche des timelines ; collision sur le faisceau visible, un seul module par impact et recharge 36 frames (0,6 s) par faisceau et par cible testés, y compris quatre faisceaux superposés au niveau 32).
6. Scripts de test retirés des préchargements et des exports release ;
   sorties `--verify-game` et `--verify-audio` nettoyées.
7. Garde-fou visuel automatique `tools/check_visual_guard.py` et contrôle des
   statuts `tools/check_docs.py`.

## 4. Différences restantes

- IAP, paquets de cristaux, publicité et classement Google Play absents ;
- relecture par des locuteurs natifs non faite malgré des écrans traduits EN/FR/RU et un choix de langue dès le premier lancement ;
- retour `winroom` au hangar plutôt que fermeture des scènes ;
- terrain fBm, RNG AS3 (variante B), glow et rendu temporel du boss non
  comparés à une vidéo originale ; rayons et bras alignés AS3, faisceaux à
  oscillation lente proche des timelines ;
- pas de pixel-diff des overlays, seulement les captures inspectées ;
- exe Windows et APK/AAB Android non signés par une identité de production.

## 5. Stabilité

**Windows :** pas de crash observé pendant les lancements de validation, les
captures et l'audit. Les **15 suites** passent (**4 422 contrôles**, 0 échec),
l'audit des niveaux est propre (**128/128**, 1 408 contrôles) et la comparaison
visuelle stricte donne **11/11** (`ok`/`rawOk`), dont 9 écarts connus bornés
(coins vifs sur hangar, carte, trophées, atelier et menu principal, panneau boutique
rétréci, VENDRE décalé et bouton restaurer masqué, bouton langue FR encadré, boutons inertes
masqués et retour encadré dans records, HUD `level1`, et planètes de fond redessinées sur une base commune dans les décors de carte, trophées, boutique, réglages, atelier et jeu ; `winroom` et `details` restent sous les seuils). `--verify-game`,
`--verify-audio` et `--verify-enemies` ne laissent plus d'instance ObjectDB,
de RID ni de ressource à la sortie.

**Android :** aucun crash observé ne peut être affirmé, car aucun lancement
n'a eu lieu. Les paquets sont cohérents et signés avec une clé de test ; aucun
appareil n'a été connecté.

## 6. Impossible à vérifier ici

- installation et exécution Android sur appareil/émulateur ;
- tactile, paysage, interruptions, arrière-plan, reprise et bouton Retour ;
- mémoire, chauffe, consommation et performances ;
- comparaison temporelle avec une vidéo de gameplay originale ;
- écoute intégrale des 65 MP3 ;
- comportement d'une manette Windows ;
- session humaine complète de recette (voir [`RECETTE.md`](RECETTE.md)) ;
- compatibilité Play Store / signature de production.

## 7. Critères de validation

| Critère | Résultat |
| --- | --- |
| Projet entièrement revisité | **Oui**, rapports d'audit et comparaison |
| Écarts importants traités ou documentés | **Oui** ; services Google Play et Android réel documentés |
| 128 niveaux revérifiés | **Oui automatisé** (1 408 contrôles), pas manuellement |
| Suites logiques | **15 suites, 4 422 contrôles, 0 échec** |
| Comparaison visuelle | **11/11**, `ok` et `rawOk`, 9 écarts connus bornés (hangar, carte, trophées, atelier, menu principal, boutique, réglages, records, `level1`, planètes de fond redessinées), garde-fou automatique |
| Versions Windows/Android retestées | Windows **oui** (release 15 déc.) ; Android **statique seulement** |
| Aucun défaut bloquant connu | **Aucun P0 Windows** ; Android inconnu |
| Documentation à jour | **Oui**, contrôlée par `tools/check_docs.py` |
| Recette humaine complète | **Non faite** ; fiche et couverture automatisée établies |

## 8. Travaux recommandés

1. Valider Android sur appareil réel : installation, tactile, orientation,
   arrière-plan, reprise, `.bak`, mémoire et performances.
2. Faire jouer la session humaine complète de [`RECETTE.md`](RECETTE.md) et
   reporter les résultats datés.
3. Obtenir une signature de production Windows/Android si une diffusion
   publique est visée.
4. Décider du périmètre IAP / Google Play et du sélecteur EN/FR/RU complet.
5. Comparer timings et animations à une capture vidéo originale si elle est
   fournie.

## 9. Conclusion

La version `0.10.0-step10` est la **référence stable de la reconstruction**.
Elle est prête à être conservée, distribuée comme version Windows de test ou
reprise pour une étape ultérieure. Elle ne doit pas être présentée comme un
portage Android validé ni comme une reproduction intégrée aux services Google
Play.
