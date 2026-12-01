# Anomalies, corrections et reports

Version 0.9.0-step9. Priorités : **P0** bloquant, **P1** important,
**P2** moyen, **P3** mineur ou limite de validation.

## 1. Anomalies corrigées

### ANO-01 — Erreur d'exécution à l'impact sur un bouclier

- **Priorité initiale** : P1 (chemin de combat normal).
- **Symptôme** : un projectile qui touchait un module de bouclier sans le
  détruire produisait :
  `Invalid call. Nonexistent function 'stat' in base 'RefCounted (GameShipModule)'`.
  L'effet de bouclier n'était pas créé.
- **Cause** : `GameController.damage_ship_module()` utilisait
  `module.stat("range", 32)` sur un `GameShipModule` runtime. `stat()` existe
  sur `ShipModule` (source de données), pas sur l'instance runtime ; la portée
  y est exposée par `weapon_range`.
- **Correction** : utilisation de `float(module.weapon_range)`.
- **Non-régression ajoutée** :
  - « impact bouclier via contrôleur » ;
  - « effet de bouclier créé ».
- **Validation** : `--verify-game` passe de 214 à **216 contrôles**, 0 échec ;
  les erreurs de script ont disparu des logs. Aucun gameplay n'a été modifié.

### ANO-02 — Le fichier principal restait corrompu après restauration `.bak`

- **Priorité initiale** : P1 (sauvegarde).
- **Symptôme** : après un JSON principal tronqué et un `.bak` valide, le jeu
  rechargeait bien les données du secours, mais le fichier principal restait
  le texte corrompu. La récupération se répétait à chaque lancement.
- **Cause** : `ShipState.load_from_file()` restaurait l'état en mémoire sans
  réécrire le fichier principal ; `save_to_file()` n'était appelé que plus
  tard et pouvait remplacer le `.bak` par le fichier corrompu.
- **Correction** : `_rewrite_recovered_save()` écrit le JSON valide dans
  `.tmp`, retire le principal corrompu puis renomme le temporaire, **sans
  supprimer le `.bak`**. Une coupure entre les étapes laisse le `.bak` intact.
- **Non-régression ajoutée** : « principal réparé après .bak » et « secours
  conservé après réparation ».
- **Validation** : `--verify-progress` passe de 132 à **134 contrôles**, 0
  échec ; test Windows réel : code 0, principal réécrit en JSON valide,
  `.bak` conservé. Le profil de test a été restauré ensuite.

### ANO-03 — Cycles de références dans l'outil des 128 niveaux

- **Priorité initiale** : P3 (outil d'audit, pas de gameplay).
- **Symptôme** : `1289 ObjectDB instances were leaked at exit` après l'audit.
- **Cause** : 128 contrôleurs conservaient leurs modules et le cycle
  `GameShipModule.gun` ↔ `GameGun.module` ; le signal d'état gardait aussi une
  référence.
- **Correction** : `GameController.cleanup()` coupe le signal et les cycles ;
  `GameScreen._exit_tree()` et l'audit l'appellent. `GameShipModule.release()`
  détache la source, la tourelle et les objets chargés.
- **Validation** : audit final sans avertissement ObjectDB. Les lancements de
  jeu peuvent encore signaler 2 instances à la sortie (non bloquant, voir
  `WINDOWS.md`) ; les 161 instances de `--verify-game` viennent des
  contrôleurs de la suite de test, pas du chemin de production.

### Constat non corrigé : niveaux 64 et 68 sans ennemi de vague

Ce n'est **pas une anomalie** : `Galaxy.generate` autorise les trois tailles
d'aliens à être désactivées. Ces deux niveaux gardent deux espions, une base
et 28 parties de boss. Les marquer en échec aurait inventé une règle absente
de l'AS3. Ils sont signalés `OK*` dans la grille.

## 2. Anomalies et différences restantes

| ID | Problème / différence | Priorité | État | Justification ou prochaine action |
| --- | --- | --- | --- | --- |
| ANO-R01 | `mainMenu`, `winroom`, `trophyRoom`, `details`, `recordsRoom`, `craft` absents | P2 | ouvert | aucun ajout de fonctionnalité à cette étape ; symboles statiques seulement |
| ANO-R02 | Modules premium non achetables, paquets de cristaux absents | P2 | ouvert | IAP Google/Apple non reproductible localement |
| ANO-R03 | Niveaux de modules 11–20 non proposés | P2 | ouvert | plafond 10 documenté ; pas de niveaux inventés |
| ANO-R04 | Trophées enregistrés mais écran/raccordements incomplets | P2 | ouvert | écran absent, `KILL3BOSS`/`WINNER` non raccordés |
| ANO-R05 | Langue EN/RU non sélectionnable | P3 | ouvert | textes présents, sélecteur absent |
| ANO-R06 | Terrain, RNG, trajectoires de boss et glow approximés | P2 | ouvert | preuves AS3 insuffisantes pour une identité exacte |
| ANO-R07 | Aucun test Android physique/émulateur | P1 (validation) | bloqué | pas d'appareil, pas d'émulateur, hyperviseur absent |
| ANO-R08 | 9 sons non exercés (3 inatteignables, 2 incertains, 4 inutilisés) | P3 | documenté | conservation des ressources, fonctionnalités absentes |
| ANO-R09 | Avertissements ObjectDB de la suite `--verify-game` | P3 | documenté | contrôleurs de test ; audit de production nettoyé |
| ANO-R10 | Session humaine complète non jouée | P2 (validation) | non fait | aucune automatisation d'entrées ne remplace un parcours |
| ANO-R11 | Pas de vidéo originale de gameplay | P2 (validation) | bloqué | comparaison temporelle impossible |
| ANO-R12 | FPS/mémoire/chauffe non instrumentés | P3 | non fait | nécessite profiler/appareil |
| ANO-R13 | Exe Windows non signé, APK/AAB avec clé de test | P3 | documenté | pas de certificat de production fourni |
| ANO-R14 | Écran `winroom`/reset final absent ; niveau 127 revient à la carte | P2 | ouvert | comportement volontairement documenté |

## 3. Priorisation finale

Aucune anomalie **P0** de code n'est connue sur Windows. Les P1 restantes
concernent la validation Android (ANO-R07) et des écrans/différences
originales (ANO-R01, ANO-R02) qui ne peuvent pas être déclarées conformes.
Le projet n'est donc pas « entièrement terminé » au sens de la conformité
Android et de la parité complète avec l'APK.
