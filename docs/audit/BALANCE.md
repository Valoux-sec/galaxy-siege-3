# Bilan général de la reconstruction

Version auditée : **0.10.0-step10** (Godot 4.7.2.stable, build du 1er décembre
2026) ; état des vérifications au 5 décembre 2026.

## 1. Verdict

**La reconstruction est consolidée comme version Windows jouable, testée et
documentée. Elle n'est pas déclarée intégralement conforme à l'APK original.**
La version Android est construite et contrôlée statiquement, mais n'a pas été
exécutée sur un appareil ou un émulateur.

Le niveau de fidélité atteint est celui d'une reconstruction fonctionnelle des
systèmes principaux, des 128 niveaux et des écrans de jeu, avec une parité
visuelle/statique partielle et une parité Android non prouvée.

Aucune anomalie **P0** n'est connue dans le chemin Windows. Les réserves
restantes sont des différences fonctionnelles, des animations non reproduites,
des approximations et des validations impossibles dans cet environnement.

## 2. Fonctionnalités reproduites et testées

- démarrage sur le menu principal original, Continuer, Trophées, Réglages et
  classement expliqué ;
- hangar, assemblage, déplacement des modules et lancement d'une partie ;
- carte de 128 niveaux et règles de déblocage ;
- chargement et configuration individuelle des 128 niveaux ;
- physique du vaisseau, carburant, caméra et bords ;
- six familles d'armes, cadence, ciblage et projectiles ;
- collisions, dégâts, boucliers et destruction des modules ;
- conditions de défaite et de victoire, dont la victoire par projectile réel
  sur les 128 niveaux ;
- ennemis de trois tailles, espion, vagues et apparitions ;
- base-boss, phases, tourelles, faisceaux, rayons et cœur ;
- ressources, grappin, conteneurs et récompenses ;
- progression, économie standard et boutique standard ;
- cinq trophées, compteurs, seuils et panneau de description ;
- écran final `winroom` et validation `WINNER` ;
- sauvegarde atomique, secours `.bak`, récupération persistante et lecture
  transactionnelle ;
- routeur, transitions, retours menu/hangar/réglages ;
- 766 PNG et 62 MP3 intégrés aux données et aux exports ;
- build Windows autonome et paquets Android installables.

## 3. Corrections et améliorations de l'étape 10

1. Restauration fonctionnelle de `mainMenu`, `trophyRoom` et `winroom`.
2. `SAVE20` exige dix sauvetages, avec compteur persistant.
3. `KILL3BOSS` et `WINNER` sont déclenchés et suivis par seuil.
4. `ShipState.from_dict` est transactionnel : plus de profil partiellement
   chargé après une entrée module invalide.
5. Retour hangar vers le menu, retour contextuel des réglages, historique de
   routes borné, annulation de glisser corrigée.
6. Masquage hiérarchique dans `SceneView`, nécessaire au rendu fidèle des
   trophées.
7. Treize contrôles ajoutés à la progression et une suite de 18 contrôles
   dédiée aux nouveaux écrans.

## 4. Différences restantes

- `details` et `recordsRoom` ne sont pas reconstruits ; `craft` existe et est fonctionnel ;
- `GameplayScene.reset()` final n'est pas appliqué après `winroom` ;
- IAP, paquets de cristaux et classement Google Play absents ;
- niveaux de modules 11–20 non proposés ;
- animations de trophées/notifications non reproduites ;
- langues EN/RU sans sélecteur ;
- retour `winroom` au menu au lieu de fermer les scènes ;
- carte par pas plutôt que scroll continu ;
- terrain fBm, RNG AS3, glow et certaines frames/trajectoires de boss
  approximés ;
- pas de pixel-diff des overlays, seulement des captures inspectées.

## 5. Stabilité

**Windows :** pas de crash observé pendant les lancements de validation, les
captures et l'audit. Les suites logiques passent (2 639/2 639) et l'audit des
niveaux est propre. Les avertissements ObjectDB des suites de test sont
documentés et ne touchent pas l'audit des 128 niveaux.

**Android :** aucun crash observé ne peut être affirmé, car aucun lancement
n'a eu lieu. L'APK est cohérent, signé avec une clé de test et validé par
`aapt` et `apksigner` ; l'AAB historique avait été validé par `bundletool`.

## 6. Impossible à vérifier ici

- installation et exécution Android sur appareil/émulateur ;
- tactile, paysage, interruptions, arrière-plan, reprise et bouton Retour ;
- mémoire, chauffe, consommation et performances ;
- comparaison temporelle avec une vidéo de gameplay originale ;
- écoute intégrale des 62 MP3 ;
- comportement d'une manette Windows ;
- absence d'AAB courant et compatibilité Play Store non testée ; l'AAB
  historique signé avec une clé de test n'est plus présent.

## 7. Critères de validation

| Critère | Résultat |
| --- | --- |
| Projet entièrement revisité | **Oui**, rapport STEP10 |
| Fonctionnalités oubliées identifiées | **Oui**, registre STEP10 |
| Différences importantes traitées ou documentées | **Oui** ; reset final et systèmes secondaires documentés |
| Améliorations prioritaires effectuées | **Oui** pour les écrans/trophées/sauvegarde |
| 128 niveaux revérifiés | **Oui automatisé** (1 408 contrôles), pas manuellement |
| Versions Windows/Android retestées | Windows **oui** ; Android **statique seulement** |
| Aucun défaut bloquant connu | **Aucun P0 Windows** ; Android inconnu |
| Documentation à jour | **Partiellement** ; écarts et documents historiques signalés dans la comparaison |
| Version stable de référence créée | **Oui**, `0.10.0-step10` |

## 8. Travaux recommandés

1. Décider explicitement du comportement destructif de `GameplayScene.reset()`
   après `winroom`, puis l'implémenter et le tester si retenu.
2. Brancher `KILL3BOSS` sur un signal de destruction du cœur, même si le
   résultat actuel est équivalent.
3. Valider Android sur appareil réel : installation, tactile, orientation,
   arrière-plan, reprise, `.bak`, mémoire.
4. Reconstruire `details` et `recordsRoom`, puis l'IAP et les modules
   11–20 si une parité complète est exigée.
5. Produire un build de release sans scripts de test et une signature de
   production.
6. Comparer les timings et animations à une capture vidéo originale.

## 9. Conclusion

La version `0.10.0-step10` est la **référence stable de la reconstruction**.
Elle est prête à être conservée, distribuée comme version Windows de test ou
reprise pour une étape ultérieure. Elle ne doit pas être présentée comme un
portage Android validé ni comme une reproduction intégralement fidèle.
