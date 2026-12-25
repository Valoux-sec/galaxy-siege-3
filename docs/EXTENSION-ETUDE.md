# Extension du cahier des charges — étude, décisions et limites

Date : 20 décembre 2026. Ce document complète la livraison de l'extension :
il distingue ce qui est **déjà couvert et testé**, ce qui a été **ajouté dans
cette passe**, et ce qui reste **étudié sans être implémenté**. Aucun élément
n'est annoncé comme joué sur appareil réel.

## 1. Audit du gameplay réel et équilibrage

- **Livré (phase 2, 19 décembre 2026)** : `tools/balance_matrix.py` lit l'audit
  réel des 128 niveaux (`docs/audit/levels.json`), l'économie
  (`Data/levels.json`), les statistiques réellement chargées par `ModuleCatalog`
  (`Data/ship_modules.json`, variante B, plancher de PV par niveau compris) et
  reproduit le modèle exact de `ShipStats` : dégâts de synergie arrondis à
  l'entier, recharge minimale de 10 images puis remise Feu concentré, balles
  d'une salve espacées de 10 images (9 avec Feu concentré), bonus de cadence
  `CABIN_1`, faisceau LASER chargé L11-20 prolongé à 102 images au niveau 20.
  Il marque le statut de chaque module (accessible, premium sans IAP, spécial,
  fabriqué), calcule les prix/PV réels des modules spéciaux, documente la
  formule CRAFTED et indique le niveau minimal des profils (budget cumulé et
  `minLimit`). Il écrit `docs/BALANCE-MATRIX.md`, `docs/balance-matrix.csv` et
  `docs/balance-matrix.json`.
- **Identités réelles des armes** : RIFFLE = salves guidées à cadence réelle
  plafonnée par l'espacement des balles (18 DPS au niveau 10, 126 au niveau
  20) ; LASER = balle rapide puis faisceau chargé perforant, PV très bas ;
  ROCKET = roquette lourde mono-cible qui cible le plus gros ennemi (pas de
  dégâts de zone, doc corrigée) ; ALIENGUN (35) = canon à balles multiples
  désormais déblocable à partir du niveau 20 (il était absent de toutes les
  récompenses) ; PLASMA (36) et CABIN_1/2/3 restent premium sans achat IAP ;
  RAILGUN = trait perforant aligné ; SCATTER = éventail non guidé à courte
  portée ; TESLA = chaîne sans temps de vol ; CRAFTED = formule R/G/B à
  recharge fixe de 90 images.
- **Synergies effectives** : Feu concentré (+10 % dégâts arrondis, −10 % de
  recharge appliquée après le plancher de 10 images, espacement de salve à
  9 images), Liaison réacteur (+15 % portée de l'arme), Bouclier en réseau
  (+15 % PV des deux boucliers, recalculé par `ShipController.recalc_stats`).
  Le gain du Feu concentré varie selon la cadence et l'arrondi, au lieu d'être
  annulé pour les armes rapides.
- **Constats mesurés (matrice régénérée le 19 décembre 2026)** : 126 niveaux
  avec boss central (les niveaux 1 et 2 n'en ont pas, mais ont des pièces
  latérales), charge médiane 240,35 (régénérée le 23 décembre 2026 avec la
  rangée réelle `level_y`), 43 niveaux sous la charge d'alerte basse,
  32 au-dessus de la charge haute, 0 récompense hors plage attendue.
  `Data/levels.json` documente l'ancienne formule de récompense tandis que
  `ProgressRules.level_reward` applique le boost ×~1,6 : la matrice le signale.
  Les rôles d'ennemis ajoutent une charge spécifique (poids 0,15/0,70/0,25/0,35)
  et sont détaillés au §4.
- **Profils simulés** (budget voisin, 138 à 161 cristaux) : défensif équilibré
  (1 SHIELD2 et 2 SHIELD en réseau, 2 RIFFLE, 1 FUEL), offensif verre-canon
  (3 RIFFLE, 1 SCATTER, 1 FUEL, sans bouclier) et feu concentré avec réseau de
  boucliers (3 RIFFLE, 2 SHIELD, 1 FUEL). Aucun ne domine les deux autres : le
  défensif maximise les PV et boucliers totaux, le verre-canon les dégâts, le
  feu concentré l'autonomie. Le rendement théorique est chiffré, mais la
  viabilité en combat réel n'est **pas** prouvée par ces calculs.
- **Limites assumées** : le score de charge est un indice de contenu, pas une
  simulation image par image ; aucune donnée de niveau n'a été modifiée sans
  validation en jeu ; le grappin garde sa capacité maximale de 101 par niveau
  et sa croissance PV/capacité d'origine.

## 2. Rejouabilité

Existant hors ligne : 128 niveaux, mode Faille, 5 trophées permanents,
objectifs de carrière dans les records, records locaux et suivi des essais.

**Livré le 19 décembre 2026 : défi quotidien facultatif hors ligne (première
tranche).** `scripts/progression/daily_challenge.gd` dérive de la seule date
locale (`AAAA-MM-JJ`) une graine déterministe et une récompense de 5 cristaux
par vague atteinte, plafonnée à 25. Le défi réutilise le moteur de la Faille
via `GameScreen` (`daily: true`), sans connexion et sans toucher au flux
campagne. `ShipState` enregistre une seule tentative par date locale dans
`dailyChallenge` (schéma v4), refuse la seconde tentative le même jour et
repart à zéro le jour suivant, sans série punitive. Le portail Faille affiche
une carte « Défi du jour » (date, graine, état prêt/terminé, récompense) avec
le bouton `LANCER LE DÉFI` ; le résultat de Faille reçoit `daily`, `dailyDate`
et `dailyReward`. La récompense en cristaux est versée une seule fois et le
journal local garde `dailyRuns` et `dailyBestWave`. Limites : aucune validation
sur appareil réel, aucun classement en ligne (volontairement absent) et la
récompense cosmétique n'est pas livrée (seule la récompense plafonnée en
cristaux l'est).

Décisions encore étudiées, non implémentées dans cette passe :

- **Défis hebdomadaires** : trois contrats (ex. vaincre un boss sans bouclier,
  finir un niveau avec une seule arme), réinitialisés le lundi local.
- **Défis de boss et objectifs de campagne** : réutiliser les niveaux existants
  avec contraintes optionnelles plutôt que créer des niveaux artificiels.
- **Records personnels et collection** : étendre le panneau Records existant
  (temps, dégâts encaissés, modules possédés) sans récompense répétitive.
- **Refusé** : connexion obligatoire, énergie limitée, récompenses à répétition
  automatique.

## 3. Personnalisation

Existant : 20 types de modules (17 d'origine + 3 armes ajoutées), variantes
visuelles par niveau (art HD des modules), analyse du vaisseau et conseils de
construction, profil unique sauvegardé automatiquement.

**Livré le 19 décembre 2026 : trois configurations de vaisseau sauvegardées et
comparaison (première tranche).** `scripts/ship/ship_configs.gd` gère trois
emplacements dans `ShipState.ship_configs` (schéma v4) : nom, modules et cases.
La sauvegarde capture la construction courante après validation par
`validate_ship()` et `ShipStats.entries_for_ship` ; le chargement est
transactionnel sur une copie `ShipState` et refuse sans mutation un module
manquant, une case verrouillée ou un vaisseau invalide. Le hangar ouvre un
panneau modal `CONFIGS` depuis un bouton discret : nom d'emplacement par
défaut localisé, sauvegarder, charger, sélection A/B et comparaison de deux
constructions par `ShipStats.evaluate` avec écarts signés (DPS, résistance,
bouclier, vitesse, puissance, portée). Le profil reste unique
(`user://galaxy_siege_ship.json`). Limite : les noms restent les noms par
défaut localisés (pas de saisie clavier dédiée) et seul ce premier volet
« configurations » et « comparaison » est livré.

Propositions encore étudiées :

- **Arbre technologique et progression permanente** : écartés pour l'instant,
  car ils réduiraient la liberté de construction ; préférer des déblocages de
  variantes visuelles sans statistique.
- **Équipements spécialisés** : les modules 55/56/57 (NUKE, HEAL, CALL) sont
  déjà à usage unique avec un coût ; toute nouvelle arme devrait rester
  distincte par sa portée, sa cadence ou sa zone, pas par une puissance brute
  supérieure. La matrice vérifie ce rendement (DPS/prix, PV/prix).

## 4. Intelligence artificielle et ennemis

Existant : petits, moyens et grands ennemis, espions, vagues configurées par
niveau, boss à pièces multiples avec faisceaux et rayons télégraphiés
(`docs/audit/levels.json` : 126 boss complets, 128 niveaux avec pièces
latérales).

**Livré le 19 décembre 2026 : quatre rôles complémentaires télégraphiés.**
Les rôles remplacent une partie des aliens de leur taille dans les vagues,
sans aucun tirage RNG supplémentaire (`EnemyLevelConfig.role_for_spawn`
choisit par taille et ordinal de spawn ; le niveau 0 reste neutre) :

- **Rapide** (`alien_fast`, petit, dès le niveau 2) : plus rapide et plus
  fragile, télégraphe de ruée de 32 images puis impact kamikaze ;
- **Résistant** (`alien_tank`, grand, dès le niveau 5) : PV ×1,6, blindage
  20 %, vitesse ×0,65, télégraphe de coup lourd de 42 images ;
- **À distance** (`alien_ranged`, moyen, dès le niveau 3) : portée 150–280 px,
  visée télégraphiée de 42 images avant le tir verrouillé ;
- **Soutien** (`alien_support`, moyen, dès le niveau 6) : inoffensif, télégraphe
  de soin de 48 images puis +20 % des PV maximaux dans un rayon de 170 px.

`GameView` dessine les marqueurs de rôle, les télégraphes et les pulsations en
primitives vectorielles, sans nouvel asset ; les événements `enemy_telegraph`,
`enemy_heal` et `enemy_spawned.role` exposent le comportement aux tests.
`--verify-enemies` ajoute 46 contrôles dédiés à cette passe (890 après la phase 3
et ses correctifs) et `LevelAudit` publie `roleCounts` par niveau : 13 677 rapides,
1 547 résistants, 3 321 tirs à distance et 3 289 soutiens prévus (passe du
23 décembre 2026, rangée `level_y` réelle) ; 127 niveaux
ont au moins un rôle et 75 ont les quatre. La matrice (`docs/BALANCE-MATRIX.md`
§6) intègre ces rôles au score de charge et aux recommandations.

**Livré le 19 décembre 2026 (phase 3) : rôles renforcés et boss à paliers.**
Chaque rôle gagne un comportement distinct : fureur sous 50 % des PV (vitesse
×1,25, cadence ×1,15) pour le rapide, le résistant et le tireur ; zigzag et
récupération exposée (24 images, +25 % de dégâts subis) après une ruée manquée
du rapide ; ciblage de la cible la plus éloignée à portée et changement de côté
après tir du tireur ; surcharge des alliés soignés (+15 % de vitesse et de
cadence pendant 90 images) par le soutien. Le boss conserve `phase` (0/2/3) et
reçoit trois paliers `combat_stage` (assaut > 66 %, pression ≤ 66 %, dernier
souffle ≤ 33 %) avec 1/2/3 zones télégraphiées (54/50/46 images, rayon
64/68/72 px), puis une vulnérabilité de 120/96/72 images (cœur +50/+75/+100 %,
faisceaux, rayons, parties et bras réellement figés). La récompense de boss
est la base `4 + niveau/8 + 1 si ≥ 4 faisceaux + 1 si rayons`, plus 1 cristal
par palier franchi, créditée une seule fois. L'audit comportemental des
128 niveaux passe à 2 048 contrôles (`128 × 16` : paliers 2 et 3, 3 zones
télégraphiées 46 images, vulnérabilité 72 images avec armes figées, reprise,
victoire projectile et récompense base + 2), `--verify-enemies` à 890 et
`--verify-game` à 1124 (4 865 contrôles à cette passe) ; la matrice intègre
les paliers lus dans `levels.json` et le budget effectif (12 977 cristaux
à cette passe, 13 473 depuis le supplément tardif). Limites : lisibilité et
ressenti à valider en main, aucun test sur appareil réel.

**Livré le 19 décembre 2026 — historique économique et rééquilibrage.**
`ShipState.SAVE_VERSION = 6` ajoute `economyHistory` (100 entrées glissantes
`{seq, kind, currency, amount, balance, detail}`, 9 types d'opération, 4
monnaies, crédits via `credit_crystals()`, migration v5 → v6 et rollback
transactionnel). L'écran records expose un panneau HISTORIQUE paginé de 7
entrées (bouton masqué tant que l'historique est vide, donc rendu par défaut
inchangé), avec totaux des gains par couleur et 18 libellés EN/FR/RU (347
clés UI). Équilibrage : supplément tardif `+max(0, (niveau - 63) // 4)`
(+496 cristaux, budget effectif 13 473 = 11 387 de base + 496 tardif + 1 590
de bonus de boss), paliers cosmétiques du vaisseau à 3 800 cristaux (28,2 %
du budget effectif contre 5 250 = 40,5 %), et `ProgressRules.roll_award`
corrigé pour rendre HEAL (56), CALL (57) et NUKE (55) tirables sans changer
le biais vers les petites fortunes ; le NUKE (55) passe de maxLevel 2 à 3
(prix 600), rendant son niveau 3 récompensable. 15 suites, **5 021 contrôles**, 0 échec
(`--verify-ship` 310, `--verify-progress` 370, `--verify-screens` 681,
`--verify-farm` 189, `--verify-crystal-return` 275,
`--verify-reward-recovery` 70). Limites : aucune session jouée à la main ni
appareil Android réel ; PLASMA et cabines 1 à 3 restent premium sans IAP.

**Livré le 19 décembre 2026 (phase 4, simulation rejouée le 23 décembre 2026 avec la rangée réelle `level_y` de chaque niveau et correction de « RÉSIST. ») : matrice d'équilibrage et simulation multi-stratégies.** `scripts/audit/balance_simulation.gd` rejoue les 128 niveaux avec les vagues, PV, dégâts, rôles, boss et environnements réels (`LevelManager`, `EnemyLevelConfig`, `LevelEnvironment`, catalogue `ShipStats.evaluate`) et quatre archétypes (`defensive`, `offensive`, `balanced`, `long_range`). Chaque niveau X est chargé à sa rangée centrale de carte (`MapModel.level_center_y`, `Data/levels.json > yBand`, graine `X × 17 + y × 1825 + 266226`) ; `y` est publié dans `docs/audit/levels.json` et `docs/balance-simulations.json`. Hypothèses explicites du modèle : 25 crédits d'amorçage (le budget réel de départ est 0), plafond de module `1 + niveau/3` (les déblocages réels passent par les récompenses), coût cumulé des récompenses, arrondi `ceil()` par ennemi (PV/dégâts avant rôle) et par partie du boss appliqué comme au runtime ; espions et cœur non mis à l'échelle. Plafond de population : `ENEMY_CAP = 130` par vague, menace `threat`/`baseThreat` multipliée par `130 / effectif` au-delà, PV non plafonnés, `enemyCap` exporté. Le flag `--balance-sim` écrit `docs/balance-simulations.json` ; `tools/balance_matrix.py` en dérive l'indice `D = P50(pression) × sqrt(P50(temps de destruction) / 120 s)` (avant/après corrections). Avant : D min 0,06, D médian 3,01, max 41,34 ; 45 niveaux au-dessus de 5,5 (surtout 6–70, pic 36 à 41,34), 3 niveaux faciles tardifs sous 0,20 (109, 122, 127), 8 groupes d'archétypes triples ou quadruples (18 répétitions : 53/65/101, 70/106, 38/80, 112/124, 41/71, 108/120/126, 67/97, 75/93) et 14 paires résiduelles documentées. `tools/balance_overrides.py` recalcule de façon reproductible 62 overrides ciblés dans `Data/levels.json` (`balance.overrides`) : 45 niveaux difficiles (PV ennemis, dégâts et PV boss réduits, plancher 0,30, niveau 17 à ×0,30), 3 niveaux faciles tardifs (dégâts ×1,91 à ×3,07, PV et boss ×1,15) et 18 variations de répétitions (PV ×0,94, dégâts ×1,08), cumulés et bornés [0,25 ; 4,0], appliqués au spawn (`EnemyAlien.setup_alien` avant `_apply_role`) et aux parties du boss (`BossController.setup`). Après : D min/médiane/max 0,06/1,77/5,09, aucun niveau au-dessus de 5,5, plus aucun niveau tardif sous 0,20, répétitions triples toutes variées (14 paires résiduelles comptées à part) ; 27 contrôles ciblés ajoutés (14 `--verify-progress`, 13 `--verify-enemies`), soit 15 suites, **5 021 contrôles** à cette passe historique, 0 échec ; audit 128/128 (2 048 contrôles). Limites : modèle analytique déterministe, pas une simulation image par image ; validation en main des niveaux corrigés requise.

Restent étudiés sans être implémentés : défensif (groupe qui se referme) et
spécialiste (rafale ou attaque de zone). Une validation visuelle et une
session de jeu réelles restent nécessaires pour juger la lisibilité des
télégraphes, le ressenti du soutien et l'équilibre fin ; les timings ne sont
pas comparés à une vidéo originale absente.

## 5. Événements et variétés des environnements

Existant : terrain procédural par niveau (graphe, couloir, lair), ressources
et décors de fond ; 128 graines auditées avec empreinte de terrain.

**Livré le 19 décembre 2026** : environnements de niveau distincts portés par
`LevelEnvironment` (`scripts/game/level_environment.gd`) et dessinés par
`GameView` et `GameHudSkin`.

- **Attribution** : niveaux 0–2 (tutoriel) neutres, puis cycle strict
  astéroïdes → turbulence → gravité sur les 125 niveaux suivants (42/42/41),
  trois niveaux consécutifs toujours distincts. Faille et tests de boss isolés
  restent neutres. Intensité bornée de 0,75 à 1,25 selon le niveau.
- **Astéroïdes** : première annonce à 360 frames, puis 90 frames de
  télégraphe (couloir pointillé, balise et chevrons sur le bord d'entrée,
  couloir dans la caméra) suivies de 480 frames d'attente avant l'annonce
  suivante (cycle de 570 frames, première entrée à 450 frames) ; 1–2 rochers
  de rayon 12–20 px à 1 ou 2 PV, plafond 8, qui naissent hors du cadre 820 et
  de ses marges 20:9 (`view_margin`) avant de traverser en 2,2–2,9 px/frame. Un impact retire
  `round(5 × intensité)` PV au module touché ; un tir allié non laser/arc/rail
  détruit le rocher (effet de touche), les tirs ennemis le traversent.
- **Turbulence** : calme initial 240 frames puis 300, annonce de 90 frames avec
  quatre flèches dans le sens de la rafale (8 directions), rafale de 180 frames
  qui pousse le vaisseau de `direction × 0,0045 × intensité` par frame.
- **Gravité** : deux puits alignés sur le centre du monde (rayon 230 px,
  centres à 34 % et 68 % de la hauteur) attirent le vaisseau de
  `0,005 × intensité` par frame dans leur rayon ; anneaux et cœur en losange,
  flèches d'attraction quand le vaisseau est dans le champ.
- **Lisibilité mobile** : aucun nouvel asset, aucun voile plein écran ; dessin
  vectoriel léger (polygones, arcs, lignes). Les repères et télégraphes restent
  visibles dans les profils faible, moyen et élevé ; seules les traînées de
  rafale varient (5/8/12) et les détails des rochers/anneaux s'ajoutent au-dessus
  du profil faible. HUD : badge coin haut gauche (icône, nom, état, alerte
  pulsée, y compris pendant une vague active) et annonce centrée 240 frames,
  12 libellés EN/FR/RU mesurés sur canevas strict ; le pointeur d'objectif
  glisse sous le badge.
- **Contrôles** : `--verify-game` (39 contrôles dédiés : attribution, timings
  exacts, plafond, impact, tir allié/ennemi, départ hors cadre 20:9, poussée,
  attraction (centre du puits compris), budget mobile, libellés EN/FR/RU
  bornés) et `--verify-screens` (HUD des trois environnements et états
  calme/rafale/rochers actifs audités dans les trois langues, 346 clés
  couvertes).
- **Limites** : aucun test sur appareil réel, aucune capture visuelle regardée
  dans cette passe ; l'intensité et le ressenti ne sont pas validés par une
  session humaine. Les zones de récompense et structures restent étudiées sans
  être implémentées.

## 6. Localisation intégrale

- 346 clés UI EN/FR/RU dans `Data/ui_texts.json` (LF) contrôlées par
  `--verify-screens` (681 contrôles, aucune troncature EN/FR/RU), 101 clés UX
  dans `Data/ux_texts.json` et textes de données dans `Data/`.
- Les nouveaux libellés de l'extension (profils graphiques, 30/60 FPS,
  conseils de construction, environnements de niveau, défi quotidien et
  configurations) sont dans les trois langues et référencés par les sources
  auditées.
- Architecture extensible : `Localizer` choisit la langue, `Data/ui_texts.json`
  porte les traductions ; ajouter une langue demande une entrée par clé et un
  test de mise en page dans `--verify-screens`.

## 7. Cadrage mobile et zones sûres

Existant : viewport de référence 820×480, `StageLayout` pour les écrans
16:9, 20:9 et 21:9, `--verify-screens` (681 contrôles), `--verify-ui-geometry`
(69 contrôles) et comparaison visuelle 11/11. Les boutons de pause (9 boutons)
tiennent dans le panneau 600×400 testé en EN/FR/RU. Aucun nouvel écran n'a été
ajouté dans cette passe ; une vérification sur appareil réel avec encoche reste
à faire.

## 8. Poids de l'application

- **Livré** : `tools/asset_weight_report.py` produit
  `docs/APP-WEIGHT-REPORT.md` et `docs/asset-weight-report.json` : tailles par
  format, 15 plus gros fichiers, doublons SHA-256, 67 références dynamiques
  résolues, candidats non référencés (38 fichiers, 6,8 Mio, indicatifs),
  dossiers de développement exclus, tailles des APK/AAB et répartition par
  architecture.
- **Aucune ressource supprimée ou recompressée** dans cette passe : les
  candidats non référencés doivent être vérifiés manuellement avant retrait.
- **Téléchargement réel par architecture** : non mesuré faute de
  `bundletool`/appareil ; les tailles AAB/APK publiées sont celles des archives
  présentes dans le dépôt, pas celles de Google Play.

## 9. Sauvegardes et continuité

- `SAVE_VERSION = 6` : les profils v1 à v5 sont migrés automatiquement
  (`dailyChallenge`, `shipConfigs`, rapports de combat et records ajoutés
  avec leurs valeurs par défaut ; `economyHistory` vide et `economySeq` à 0
  depuis v6 ; `effectsQuality` par défaut `low` si effets réduits, `fpsCap`
  à 60 ; historique tolérant aux entrées invalides, plafonné à 100).
- Écriture atomique, fichiers `.bak`/`.prev`/`.tmp`, marqueur de reset,
  récupération de récompense en attente et historique économique : vérifiés
  par `--verify-ship` (310), `--verify-progress` (370), `--verify-user-path`
  (134) et les 12 contrôles UI d'export/import des réglages dans
  `--verify-screens` (681).
- La limite 30/60 FPS est désormais appliquée dès le démarrage normal (menu,
  carte, hangar, tutoriel) à partir du profil sauvegardé, en plus de la pause
  en partie ; les modes test/rendu gardent leur cadence déterministe.

## 10. Passe correctifs et perfectionnement du 19 décembre 2026

- **Audio** : pool global de 16 `AudioStreamPlayer` et 3 voix maximum par
  identifiant d'effet ; la voix la plus ancienne du même effet est réutilisée
  en priorité, sinon la plus ancienne du pool ; `stop_sfx` libère toutes les
  voix de l'identifiant ; `stop_all_sfx` annule aussi les `schedule_sfx`
  différés. Vibrations facultatives déjà persistées dans la pause. 120
  contrôles audio, aucune écoute réelle sur téléphone.
- **Sauvegardes** : export texte `GS3-SAVE-1:<sha256>:<base64 déflaté>`,
  import transactionnel avec validation `ShipState.from_dict`, écriture
  atomique et `.bak` conservé ; boutons Exporter/Importer dans les réglages
  avec statut localisé (346 clés UI × 3 langues) et historique économique
  consultable dans records (panneau paginé, 18 clés EN/FR/RU). La synchronisation cloud
  reste volontairement non implémentée (aucun service tiers, hors ligne).
- **Mobile** : tests 21:9 (2520 × 1080, largeur logique 1120, échelle 2,25)
  ajoutés aux écrans, à la partie, au portail Faille, au hangar et aux zones
  sûres simulées ; les tests 16:9, 20:9 et 21:9 restent headless.
- **Licences et exports** : les 5 presets excluent `apk2-work/*`,
  `space-arena-assets/*`, `apk-work/*`, `docs/*`, `tools/*`, `android/*`,
  `build/*`, les APK/EXE sources et les fichiers web ; `tools/check_export_hygiene.py`
  (option `--strict` pour la publication) vérifie inclusions, cibles, icônes et identité Android. Le dépôt distant est
  public ; depuis le 22 décembre 2026, les dossiers d'étude et les outils ne
  sont plus suivis par Git (copies locales), 37 sprites top-level non
  référencés et 293 PNG décompilés jamais chargés sont supprimés, l'atlas de
  police bitmap est régénéré depuis Days One (OFL) et `check_export_hygiene.py`
  classe la provenance (477 originaux, 73 sous licence, 521 hérités GS3 au
  25 décembre 2026 après les lots tuiles/décors, boutons HD, modules HD et le
  nettoyage de 301 PNG) ; il reste 521 fichiers hérités dans `assets/` ; les 13 JSON `Data/` sont
  reformulés dans le schéma projet
  (0 dérivé listé) : aucune version distribuable 100 % propre n'est prête, et l'historique Git
  conserve les ressources (réécriture ou nouveau dépôt nécessaires). Voir
  `docs/COMMERCIAL_READINESS.md`.
- **Non implémenté dans cette passe** : refonte graphique complète des
  vaisseaux et décors, défis hebdomadaires, arbre technologique, objectifs
  secondaires, synchronisation cloud ; ces points restent étudiés sans être
  annoncés comme livrés.




