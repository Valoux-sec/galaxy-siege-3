# Anomalies, corrections et reports

Version **0.10.0-step10**. Priorités : **P0** bloquant, **P1** important,
**P2** moyen, **P3** mineur ou limite de validation.

## 1. Corrections historiques conservées

### ANO-01 — Impact sur un bouclier

- **Priorité initiale** : P1.
- **Symptôme** : `Nonexistent function 'stat' in base 'RefCounted
  (GameShipModule)'` lors d'un impact de projectile sur un bouclier.
- **Cause** : `GameController.damage_ship_module()` appelait `module.stat()`,
  méthode de `ShipModule` absente du module runtime.
- **Correction** : `float(module.weapon_range)`.
- **Validation actuelle** : `--verify-game` 572/572 ; l'erreur n'apparaît plus.

### ANO-02 — Principal corrompu après restauration `.bak`

- **Priorité initiale** : P1.
- **Symptôme** : le profil était rechargé depuis `.bak`, mais le fichier
  principal restait corrompu et la récupération se répétait.
- **Correction** : `_rewrite_recovered_save()` réécrit le principal via `.tmp`
  sans supprimer le `.bak`.
- **Validation actuelle** : `--verify-progress` 298/298, corruption réelle et
  secours conservé.

### ANO-03 — Cycles de références dans l'audit des niveaux

- **Priorité initiale** : P3 (outil).
- **Symptôme** : 1 289 instances ObjectDB à la sortie de l'audit.
- **Correction** : `GameController.cleanup()` et `GameShipModule.release()`
  coupent les cycles ; l'audit les appelle.
- **Validation actuelle** : audit 128/128 ; 128 RID `CanvasItem` et 130
  ObjectDB restent toutefois signalés à la sortie.

## 2. Corrections de l'étape 10

| ID | Priorité | Anomalie | Correction | Preuve |
| --- | :---: | --- | --- | --- |
| STEP10-01 | P1 | `SAVE20` validé au premier sauvetage | compteur et seuil 10 | 298 contrôles de progression, 0/10 à 9, 10/10 au dixième |
| STEP10-02 | P1 | Profil partiellement chargé si un module invalide suit des modules valides | `from_dict` construit et valide un candidat avant adoption | module inconnu et cellule invalide refusés, état conservé |
| STEP10-03 | P2 | `KILL3BOSS` et `WINNER` non raccordés | victoire de niveau et ouverture de `winroom` | seuils 3/3 et `WINNER` testés |
| STEP10-04 | P2 | `mainMenu`, `trophyRoom`, `winroom` absents | trois scènes et trois routes | 62 contrôles d'écran, captures |
| STEP10-05 | P3 | Retour hangar fermait l'application | `handle_back` vers `main_menu` | route exécutée |
| STEP10-06 | P3 | Réglages toujours retour hangar | `returnRoute` | routes menu/hangar |
| STEP10-07 | P3 | `_container_down` restait vrai après annulation | remise à faux | 26 contrôles hangar |
| STEP10-08 | P3 | Historique de routes non borné | `MAX_HISTORY=32` | 62 contrôles écrans |
| STEP10-09 | P3 | Masquage ambigu du nœud `container` | `set_hidden_paths` | capture trophées avec description |

## 3. Anomalies et différences restantes

| ID | Problème / différence | Priorité | État | Justification ou prochaine action |
| --- | --- | :---: | --- | --- |
| ANO-R01 | `details` n'a qu'un bouton retour ; `records` affiche des records locaux partiels | P2 | partiel | la fiche de planète et les records Google Play restent à reconstruire |
| ANO-R02 | Modules premium et paquets de cristaux absents | P2 | ouvert | IAP Google/Apple non reproductible localement |
| ANO-R03 | Niveaux 11–20 des armes calculés, non validés sur appareil | P2 (validation) | résolu côté code | catalogue étendu à 20 pour 10/15/30 ; `UPGRADE20` couvert par les tests ; valeurs à confirmer sur appareil |
| ANO-R04 | Animations de trophées/notifications absentes | P3 | partiel | écran et compteurs fonctionnels ; auto-scroll, étoiles et son non rejoués |
| ANO-R05 | Couverture EN/FR/RU partielle | P3 | partiel | le sélecteur propose EN/FR/RU et persiste ; de nombreux libellés restent codés en dur |
| ANO-R06 | Terrain, RNG, trajectoires de boss et glow approximés | P2 | ouvert | preuves AS3 insuffisantes pour une identité exacte |
| ANO-R07 | Aucun test Android physique/émulateur | P1 (validation) | bloqué | pas d'appareil, pas d'émulateur, hyperviseur absent |
| ANO-R08 | 2 sons incomplets (1, 41), 1 incertain (39), 1 inutilisé (62) | P3 | documenté | conservation des ressources ; 26/38/56 et 58/60/61 joués |
| ANO-R09 | Fuites ObjectDB/RID des suites de test | P3 | documenté | game 56 RID/362 ObjectDB/9 ressources, audit 128 RID/130 ObjectDB, screens et map-nav 4 ObjectDB ; aucune fuite longue durée mesurée |
| ANO-R10 | Session humaine complète non jouée | P2 (validation) | non fait | aucune automatisation ne remplace un parcours |
| ANO-R11 | Pas de vidéo originale de gameplay | P2 (validation) | bloqué | comparaison temporelle impossible |
| ANO-R12 | FPS/mémoire/chauffe non instrumentés | P3 | non fait | nécessite profiler/appareil |
| ANO-R13 | Exe non signé, APK release/debug et AAB courant avec clé de test | P3 | documenté | pas de certificat de production fourni |
| ANO-R14 | `GameplayScene.reset()` final absent de `winroom` | P2 | ouvert | l'AS3 efface la progression de partie ; décision destructive à expliciter |
| ANO-R15 | Scripts de test compilés dans les exports | P3 | documenté | `main.gd` les précharge ; build release séparé recommandé |

## 4. Priorisation finale

Aucune anomalie **P0** de code n'est connue sur Windows. Les P1 restantes
concernent la validation Android (ANO-R07) et des systèmes/écrans non
reproduits (ANO-R01, ANO-R02). Le projet est consolidé au sens d'une version
Windows stable et documentée, pas au sens d'une parité totale avec l'APK.
