# Bilan général de la reconstruction

Version auditée : **0.10.0** (Godot 4.7.2.stable), état des vérifications
au **20 décembre 2026**. Build Windows release reconstruit le 16 décembre 2026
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
- ennemis de trois tailles, quatre rôles télégraphiés (rapide, résistant, à distance, soutien) renforcés par la fureur, la récupération exposée, le ciblage distant et la surcharge, espion, vagues et apparitions ;
- base-boss, phases AS3, trois paliers de combat (`combat_stage`), attaques de zone télégraphiées, fenêtres de vulnérabilité, tourelles, faisceaux, rayons, bras ravisseur, cœur et récompense adaptée ;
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
- 1 118 PNG et 65 MP3 CC0 intégrés aux données et aux exports ;
- build Windows release autonome sans scripts de test, presets release
  Windows/AAB excluant tests et outils de développement.

## 3. Corrections et compléments récents

1. `details` et `recordsRoom` livrés ; `mainMenu`, `trophyRoom`, `winroom`,
   `craft` et `details` routés.
2. Reset final de `winroom` appliqué et persisté, trophées permanents conservés.
3. Modules 1–20 pour les armes 10/15/30, module fabriqué 50 jusqu'à 38 ;
   autres types à 20 maximum (grappin relevé de 3 à 20), avec les plafonds de
   récompense 3 pour `57` et `55`, 1 pour `56` (NUKE niveau 3 accessible depuis le 19 décembre 2026).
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
captures et l'audit. Les **15 suites** passent (**5 099 contrôles**, 0 échec),
l'audit des niveaux est propre (**128/128**, 2 048 contrôles) et la comparaison
visuelle stricte donne **11/11** (`ok`/`rawOk`), dont 10 écarts connus bornés
(coins vifs sur hangar, carte, trophées, atelier et menu principal, panneau boutique
rétréci, VENDRE décalé et bouton restaurer masqué, bouton langue FR encadré, boutons inertes
masqués et retour encadré dans records, HUD `level1`, planètes de carte et de fiche régénérées par IA, et planètes de fond `Space_p1/p2/p3` régénérées par IA le 20 décembre 2026 dans les décors de carte, trophées, boutique, réglages, atelier et jeu ; `winroom` reste sous les seuils). `--verify-game`,
`--verify-audio` et `--verify-enemies` ne laissent plus d'instance ObjectDB,
de RID ni de ressource à la sortie.

**Passe correctifs du 19 décembre 2026.** Polyphonie audio (pool 16 voix, 3 par
identifiant), export/import de sauvegarde avec checksum et interface Réglages
(386 clés UI), tests 21:9 et exclusions d'export vérifiées par
`tools/check_export_hygiene.py`.

**Phase 2 — équilibrage des armes et modules (19 décembre 2026).** Le modèle
`ShipStats.evaluate` et `tools/balance_matrix.py` comptent désormais la cadence
réelle : recharge minimale 10 images, balles d'une salve espacées de 10 images,
dégâts de synergie arrondis à l'entier, bonus de cadence `CABIN_1` ; le LASER
chargé passe à un faisceau de 42 à 102 images du niveau 10 au niveau 20 ; la
matrice lit la variante B réelle (`Data/ship_modules.json`) avec le plancher de
PV du catalogue. La synergie Feu concentré applique sa remise de 10 % après le
plancher de 10 images et espace les salves de 9 images (gain effectif au lieu
d'être annulé sur les armes rapides). L'Alien Gun (35) devient accessible à
partir du niveau 20 (récompenses et caisses) ; PLASMA (36) et les cabines
`CABIN_1/2/3` restent premium sans IAP ; ROCKET est documenté comme roquette
lourde mono-cible sans dégâts de zone (pas d'AoE ajoutée). La matrice marque le
statut réel de chaque module (accessible, premium sans IAP, spécial, fabriqué),
calcule les prix et PV réels des modules spéciaux, indique le niveau minimal des
profils (budget cumulé et `minLimit` de `progress_rules.gd`) et compare trois
profils à budget voisin sans qu'aucun ne domine les deux autres. Identités,
synergies et contre-avantages sont détaillés dans `docs/BALANCE-MATRIX.md` ;
34 contrôles ajoutés (`--verify-ship` 284, `--verify-game` 1124 dont laser
niveau 20 en boucle intégrée, `--verify-progress` 341).
Total : 15 suites, **4 829 contrôles**, 0 échec. Limites : aucune session de
jeu réelle pour juger l'équilibre ressenti ; capacités au-delà de 100 du grappin et
progression PV d'origine conservées ; PLASMA et CABIN_1/2/3 restent inaccessibles
sans achat IAP.

**Rôles d'ennemis et matrice (19 décembre 2026).** L'audit `docs/audit/levels.json`
publie les compteurs `roleCounts` par niveau ; `tools/balance_matrix.py` ajoute
les poids de rôle au score de charge (rapide 0,15 ; résistant 0,70 ; distance
0,25 ; soutien 0,35), soit 13 677 rapides, 1 547 résistants, 3 321 distances et
3 289 soutiens prévus sur les 128 niveaux (127 niveaux avec au moins un rôle,
75 avec les quatre, niveau 1 sans rôle). Repères régénérés le 23 décembre 2026
après chargement des niveaux à leur rangée réelle (`level_y`) : charge médiane
240,35, 43 niveaux sous la charge basse, 32 au-dessus de la charge haute,
aucune récompense hors plage ; aucune donnée de niveau n'a été modifiée.
La lisibilité des télégraphes et l'équilibre ressenti restent à valider en jeu.

**Phase 3 — rôles renforcés et boss à paliers (19 décembre 2026).** Les rôles
ont des comportements distincts supplémentaires : fureur sous 50 % des PV
(vitesse ×1,25, cadence ×1,15) pour le rapide, le résistant et le tireur ;
zigzag et récupération exposée (24 images, +25 % de dégâts subis) après une
ruée manquée du rapide ; ciblage de la cible la plus éloignée à portée pour le
tireur ; surcharge des alliés soignés (+15 % de vitesse et de cadence pendant
90 images). Le boss garde `BossController.phase` (0/2/3) et ajoute trois paliers
dans `EnemyLevelConfig.BOSS_STAGES` : assaut (> 66 %), pression (≤ 66 %),
dernier souffle (≤ 33 %), avec 1/2/3 zones télégraphiées (rayon 64/68/72 px,
télégraphe 54/50/46 images) puis vulnérabilité de 120/96/72 images (cœur
+50/+75/+100 %, faisceaux, rayons, parties et bras réellement suspendus par
`_pause_hazards()`). La récompense de boss vaut `rewardBonus = 4 + niveau/8 +
1 si ≥ 4 faisceaux + 1 si rayons`, plus 1 cristal par palier franchi (0 à 2),
créditée une seule fois avant `win()`. L'audit comportemental des 128 niveaux
ajoute 5 contrôles par niveau (`rolesAssigned`, `bossPhases`, `bossTelegraphs`,
`bossVulnerability`, `bossRewards`) et passe à **2 048** contrôles : chaque
niveau franchit réellement les paliers 2 et 3, lance les 3 zones télégraphiées
46 images, subit l'impact, entre en vulnérabilité 72 images avec armes figées,
reprend puis gagne par projectile avec une récompense de base + 2 paliers.
`--verify-enemies` passe à **890** (dont 31 contrôles dédiés aux renforts et
aux paliers) et `--verify-game` à **1124**, soit **4 865** contrôles sur
15 suites. La matrice régénérée publie les paliers lus dans `levels.json`
(`bossStageSpecs`), le bonus de base cumulé (1 590 cristaux, maximum 21 par
niveau) et les budgets effectifs (`effectiveReward` = récompense + bonus de
boss : **12 977** cristaux cumulés contre **11 387** de base). Limites :
lisibilité des télégraphes et équilibre ressenti non validés en main.

**Historique économique et rééquilibrage (19 décembre 2026).** `ShipState`
passe au schéma `saveVersion` 6 avec `economyHistory` (100 entrées glissantes
`{seq, kind, currency, amount, balance, detail}` pour `buy`, `sell`,
`upgrade`, `craft`, `reward`, `farm`, `daily`, `gather`, `loot` et les
monnaies `crystal`, `R`, `G`, `B`, crédits via `credit_crystals()`), migration
v5 → v6 et panneau HISTORIQUE paginé de 7 entrées dans l'écran records
(bouton masqué si l'historique est vide, navigation souris/tactile/clavier/
manette, Échap/B pour fermer), avec 18 libellés EN/FR/RU (386 clés UI).
Équilibrage : supplément tardif `+max(0, (niveau - 63) // 4)` dans
`ProgressRules.level_reward` (+496 cristaux, niveaux 64 à 128 ; budget
effectif **13 473** = 11 387 de base + 496 tardif + 1 590 de bonus de boss),
paliers cosmétiques du vaisseau à **3 800** cristaux (28,2 % du budget
effectif, contre 5 250 = 40,5 %), et `ProgressRules.roll_award` corrigé :
HEAL (56), CALL (57) et NUKE (55) sont désormais tirables, avec un seul
`rng.g()` et le même biais vers les petites fortunes. Le NUKE (55) passe de
maxLevel 2 à 3 (prix 600) : son niveau 3, prévu par le catalogue mais auparavant
inatteignable, devient récompensable ; `credit_crystals()` refuse un type
inconnu avant crédit et les séquences relues sont normalisées strictement
croissantes.
Total : 15 suites, **5 039 contrôles**, 0 échec ; matrice régénérée avec
budget effectif **13 473** cristaux (11 387 de base + 496 tardif + 1 590 de
bonus de boss), paliers cosmétiques **3 800** cristaux (28,2 % du budget
contre 5 250 = 40,5 %), aucune récompense hors plage. Limites : pas de
session jouée à la main ni d'appareil réel ; les montants premium/IAP
restent hors périmètre.

**Phase 4 — simulation multi-stratégies et corrections ciblées (19 décembre
2026, rejouée le 23 décembre 2026 avec la rangée réelle `level_y` de chaque
niveau et correction de « RÉSIST. »).**
`scripts/audit/balance_simulation.gd` (`--balance-sim`) simule les 128 niveaux
avec les données réelles et quatre archétypes (`defensive`, `offensive`,
`balanced`, `long_range`) ; il publie `docs/balance-simulations.json`
(baseline/courant par stratégie). Hypothèses explicites du modèle : 25 crédits
d'amorçage (budget réel de départ 0), plafond de module `1 + niveau/3`
(déblocages réels par récompenses), coût cumulé des récompenses, arrondi
`ceil()` par ennemi (PV et dégâts avant rôle) et par partie du boss appliqué
comme au runtime (espions et cœur non mis à l'échelle). Plafond de population :
`ENEMY_CAP = 130` unités par vague ; au-delà, les scores de menace `threat` et
`baseThreat` sont multipliés par `130 / effectif` (les PV ne sont pas plafonnés),
plafond exporté sous `enemyCap`. La matrice (`docs/BALANCE-MATRIX.md` §8–9)
calcule `D = P50(pression) × sqrt(P50(temps de destruction) / 120 s)` et
repère : avant corrections, D min/médiane/max 0,06/3,01/41,34, 45 niveaux
au-dessus de 5,5 (surtout 6–70, pic 36 à 41,34), 3 niveaux faciles tardifs sous
0,20 (109, 122, 127), 8 groupes d'archétypes répétés au moins 3 fois (18
répétitions) et 14 paires résiduelles documentées. `tools/balance_overrides.py`
recalcule de façon reproductible 62 overrides dans `Data/levels.json >
balance.overrides` : 45 niveaux difficiles (échelles PV/dégâts/boss réduites,
plancher 0,30, exposant 0,87 pour compenser l'arrondi `ceil()`, niveau 17 à
×0,30), 3 niveaux faciles tardifs (PV ×1,15, boss ×1,15, dégâts ×1,91 à ×3,07)
et 18 variations de répétitions (PV ×0,94, dégâts ×1,08), cumulés et bornés
[0,25 ; 4,0]. Après corrections : D min/médiane/max 0,06/1,77/5,09, aucun
niveau au-dessus de 5,5, aucun niveau tardif sous 0,20, aucune répétition
triple non variée (14 paires résiduelles comptées à part). Les échelles sont appliquées au runtime (spawn
`EnemyAlien.setup_alien` avant `_apply_role`, parties du boss dans
`BossController.setup`) sans changer les formules de base ni les récompenses ;
la Faille reste neutre. Passe du 23 décembre 2026 : `scripts/audit/level_audit.gd`
et `scripts/audit/balance_simulation.gd` chargent désormais chaque niveau à sa
rangée `y` réelle (`MapModel.level_center_y`, `Data/levels.json > yBand`) ;
audit 128/128 (2 048 contrôles), `Data/levels.json`, `docs/audit/levels.json`,
`docs/audit/LEVELS.md`, `docs/balance-simulations.json` et
`docs/BALANCE-MATRIX.md` régénérés. Tests ciblés : +14 `--verify-progress`
(371) et +13 `--verify-enemies` (903), soit 15 suites, **5 039 contrôles** à
cette passe historique, 0 échec. Limites : modèle analytique déterministe (pas image par image), plafond
`ENEMY_CAP = 130` par vague sur les échelles de menace, pas de partie jouée en
main ; les niveaux corrigés restent à valider manuellement.

**Parité ShipStats / balance_matrix (20 décembre 2026).** `tools/ship_parity.py` génère `docs/ship-parity.json` (25 cas : cadence réelle, CRAFTED avec statistiques R/G/B ou importées, CABIN_1, Feu concentré, Liaison réacteur, Bouclier en réseau, laser chargé niveaux 5/6/10/20 et interactions) depuis `tools/balance_matrix.evaluate_ship`. `scripts/ship/ship_tests.gd` confronte ces mêmes cas à `ShipStats.evaluate` via 3 contrôles `--verify-ship` (310 au total) et `tools/check_docs.py` vérifie que la référence JSON correspond toujours à la copie Python. Cette parité a révélé que `balance_matrix.py` appliquait deux fois le bonus Bouclier en réseau à un bouclier adjacent à deux boucliers ; le calcul est corrigé et la matrice régénérée. La formule `ShipStats.resistance` et son miroir `tools/balance_matrix.py` ne comptent plus les PV des boucliers (coque seule, `round(hull)`), ce qui a conduit à abaisser le plancher difficile à ×0,30 et à régénérer `Data/levels.json`, `docs/balance-simulations.json` et `docs/BALANCE-MATRIX.md` (60 overrides, D max 35,21 → 5,33). Total : 15 suites, **5 039 contrôles**, 0 échec.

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
| 128 niveaux revérifiés | **Oui automatisé** (2 048 contrôles), pas manuellement |
| Suites logiques | **15 suites, 5 099 contrôles, 0 échec** (`--verify-game` 1189 après le durcissement Reborn) |
| Comparaison visuelle | **11/11**, `ok` et `rawOk`, 10 écarts connus bornés (hangar, carte, trophées, atelier, menu principal, boutique, réglages, records, `level1`, planètes de carte et de fiche régénérées par IA, planètes de fond régénérées par IA), garde-fou automatique |
| Versions Windows/Android retestées | Windows **oui** (release 16 déc.) ; Android **statique seulement** |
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
6. Économie : jouer les niveaux 64 à 128 pour vérifier que le supplément
   tardif (+496 cristaux) et les paliers cosmétiques à 3 800 cristaux ne rendent
   pas les achats trop généreux, et confirmer que HEAL, CALL et NUKE restent
   des récompenses rares malgré leur tirabilité corrigée.
7. Phase 4 : valider en main les niveaux corrigés (surtout 36, 23 et 22 au
   plancher ×0,30 pour les réductions, 109, 122 et 127 pour les renforts) et
   vérifier que les quatre styles de construction restent jouables.

## 9. Conclusion

La version `0.10.0` est la **référence stable de la reconstruction**.
Elle est prête à être conservée, distribuée comme version Windows de test ou
reprise pour une étape ultérieure. Elle ne doit pas être présentée comme un
portage Android validé ni comme une reproduction intégrée aux services Google
Play.


