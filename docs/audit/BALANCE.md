# Bilan général de la reconstruction

Version auditée : **0.9.0-step9** (Godot 4.7.2.stable, 1er décembre 2026).

## 1. Verdict

**La reconstruction est fonctionnelle et testée sur Windows au niveau logique,
mais elle n'est pas entièrement validée au sens du cahier des charges.** Le
projet ne peut pas être déclaré totalement conforme à Galaxy Siege 3 original
tant que la version Android n'a pas été exécutée sur un appareil et que les
écrans/IAP manquants n'ont pas été traités.

Il n'y a **aucune anomalie P0 connue dans le code Windows** après les
corrections de l'étape. Les réserves restantes sont des différences
fonctionnelles, des approximations de fidélité et des validations impossibles
dans cet environnement, pas des crashes constatés.

## 2. Fonctionnalités intégralement reproduites (au niveau testé)

- lancement et chargement des 12 fichiers de données ;
- hangar, assemblage et lancement d'une partie ;
- carte de 128 niveaux et règles de déblocage ;
- chargement et configuration individuelle des 128 niveaux ;
- physique du vaisseau, carburant, caméra et bords ;
- six familles d'armes, cadence, ciblage et projectiles ;
- collisions, dégâts, boucliers et destruction des modules ;
- conditions de défaite et de victoire (dont victoire par projectile réel sur
  les 128 niveaux) ;
- ennemis de trois tailles, espion, vagues et apparitions ;
- base-boss, phases, tourelles, faisceaux et rayons au niveau des règles ;
- ressources, grappin et récompenses ;
- progression, économie standard et boutique standard ;
- sauvegarde atomique, secours `.bak` et récupération persistante ;
- routeur et transitions de base entre les écrans existants ;
- intégration des 766 PNG et des 62 MP3 dans les données et l'export ;
- build Windows autonome et build Android installable (paquet).

## 3. Fonctionnalités partiellement reproduites

- fidélité visuelle des écrans réels (captures inspectées, pas de pixel-diff
  des routes) ;
- animations, transitions, effets et timings (aucune vidéo originale) ;
- boss : intérieurs et trajectoires approximés ;
- audio : 53 sons confirmés/déclenchés, 9 non exercés, écoute absente ;
- interface : zones et captures, mais pas tous les clics manuels ;
- récompenses de fin de niveau : logique testée, choix non cliqué à la main ;
- conteneurs de modules : type exact incertain ;
- HUD : présent et dessiné, non comparé image par image ;
- performances et stabilité longue durée non mesurées.

## 4. Différences avec l'original

- `mainMenu`, `winroom`, `trophyRoom`, `details`, `recordsRoom` et `craft`
  absents ;
- modules premium et paquets de cristaux non achetables ;
- niveaux de modules 11–20 non proposés ;
- trophées non présentés ;
- pas de sélecteur EN/RU ;
- niveau 127 sans `winroom`/reset final ;
- déplacement de carte par pas plutôt que scroll continu ;
- terrain fBm, RNG AS3, glow et certaines frames de boss approximés.

## 5. Impossible à vérifier ici

- installation et exécution Android sur appareil/émulateur ;
- tactile, paysage, interruptions, arrière-plan, reprise et bouton Retour
  Android réels ;
- mémoire, chauffe, consommation et performances Android ;
- comparaison temporelle avec une vidéo de gameplay originale ;
- écoute intégrale des 62 MP3 ;
- comportement d'une manette Windows ;
- compatibilité Play Store d'un AAB signé avec une clé de test.

## 6. Limitations techniques

- avertissements ObjectDB de la suite `--verify-game` (161 instances) et
  parfois 2 instances à la sortie d'un lancement hangar/jeu ; aucun crash ;
- pas de profiler FPS/mémoire ;
- exe Windows non signé ;
- APK/AAB signés avec `CN=Android Debug`, sans horodatage de signature ;
- 3 textures sans sprite, 1 animation sans sprite, 261 frames de clips non
  utilisées par les écrans actuels et 402 entrées HISTORY exclues ;
- Android non exécuté malgré un paquet valide statiquement.

## 7. Correspondance avec les critères de validation

| Critère | Résultat |
| --- | --- |
| Fonctionnalités principales opérationnelles | **Oui sur Windows** ; Android non exécuté |
| 128 niveaux vérifiés individuellement | **Oui automatisé** (1 408 contrôles) ; pas 128 parties manuelles |
| Progression et sauvegarde fonctionnelles | **Oui Windows** ; Android non vérifié |
| Mécaniques conformes aux références | **Partiellement** (AS3 + tests, timings/visuels non comparés) |
| Ressources graphiques et sonores intégrées | **Oui pour les assets** ; audio partiellement exercé |
| Versions Windows et Android stables | Windows : pas de crash observé ; Android : **non testé** |
| Aucun problème bloquant connu | **Aucun P0 Windows** ; Android inconnu |
| Anomalies restantes documentées | **Oui** |
| Tests reproductibles | **Oui**, commandes documentées |
| Exports finaux disponibles | **Oui**, voir `RELEASE.md` |

## 8. Conclusion

La version `0.9.0-step9` est la **version candidate finale de la
reconstruction**, avec une validation Windows sérieuse et une validation
Android explicitement manquante. Elle ne doit pas être présentée comme une
reproduction intégralement fidèle ou comme un portage Android validé.

La suite logique, si le projet doit aller plus loin, est : appareil Android
réel, vidéo de référence originale, écrans manquants/IAP, puis une session
humaine complète. Ces éléments n'ont pas été ajoutés ou simulés dans cette
étape de validation.
