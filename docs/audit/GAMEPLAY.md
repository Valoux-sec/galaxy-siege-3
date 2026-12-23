# Rapport de comparaison du gameplay

Version **0.10.0-step10**, état des vérifications au **20 décembre 2026**.
Les références sont les classes AS3 décompilées et
les données extraites ; les résultats sont ceux de `--verify-game`,
`--verify-enemies`, `--verify-progress`, `--verify-screens`,
`--verify-user-path` et `--audit-levels`.

## Refonte de l'écran de fin de mission (20 décembre 2026)

L'écran « MISSION ACCOMPLIE » (et la défaite) est refondu autour de `scripts/game/win_panel_model.gd` (données réelles) et `scripts/game/game_win_skin.gd` (dessin vectoriel à coins vifs, aperçus de modules réels, aucune texture d'interface). Hiérarchie : titre, secteur + durée + record, tuiles de statistiques (durée, dégâts infligés et reçus, éliminations, tirs, précision `N/A` si 0 tir, meilleure arme et ses dégâts), objectifs, modules vivants et ressources, puis récompenses (solde avant mission, butin, récompense de mission, bonus d'objectifs, bonus de boss, solde final avec animation de comptage) et cartes d'amélioration (nom réel issu des options proposées, aperçu, niveau avant → après, statistiques avant/après, coût catalogue, condition et état). Chaque carte est entièrement tactile, sélectionnée par défaut si elle est sélectionnable ; sélection dorée distincte, états disponible / trop chère (sélectionnable, achat différé) / déjà possédée / indisponible du catalogue non sélectionnables. Une carte possédée affiche son prix réel et ses statistiques réelles ; une carte indisponible affiche « — » sans prix, niveau ni statistique inventés. Les libellés d'aide annoncent un déblocage après confirmation (EN/FR/RU) et le titre reste au singulier quand une seule carte est sélectionnable, y compris dans une liste mixte. Un clic sur une carte ne dépense rien ; le bouton primaire CONFIRMER L'AMÉLIORATION (ou CONTINUER lorsqu'aucune carte n'est sélectionnable) engage seul la récompense, verrouillé par `_claim_in_progress` et `_outcome_claimed`. Clavier/manette : flèches sur les cartes sélectionnables puis le bouton, premier A/Entrée sélectionne et déplace le focus, second confirme. La durée vient de `report.frames` (jamais de `state.time_frames`, remis à zéro à la reprise) ; une récompense migrée sans télémétrie affiche « — » au lieu de zéros ou de 00:00 et un solde avant inconnu en tiret. Le HUD de combat n'est plus dessiné ni interactif derrière le voile sombre. La ventilation est enregistrée dans `pending_reward` (`crystalsBefore`, `lootCrystals`, `baseCrystals`, `performanceBonus`, `bossBonus`, modules, butin). Validation : 38 contrôles dédiés dans `--verify-game` (les neuf cas demandés — sans dégâts, avec dégâts, sans tir, nombreuses éliminations, grosse récompense, disponible, trop chère, déjà possédée, aucune option — plus liste mixte, héritage, reprise, HUD masqué et ratios 4:3, 16:9, 16:10, 20:9, 21:9 et portrait), audit visuel EN/FR/RU dans `--verify-screens` et parcours tactile/clavier dans `--verify-reward-recovery` et `--verify-game`. Les captures `victory`, `victory-single`, `victory-boss` et `defeat` ont été relues et figées dans `baseline/` (32 captures, 0 écart). Limites : aucune session sur téléphone réel ; une carte trop chère reste sélectionnable car le déblocage de victoire est gratuit et l'achat se fait ensuite en boutique. Voir `docs/TECHNICAL.md`. Total courant : 5 064 contrôles.

## Rapport de combat et records (19 décembre 2026)

La télémétrie réelle de `GameState` (dégâts infligés et reçus, tirs, tirs touchés, dégâts par arme, ennemis par rôle) alimente le modèle du panneau de fin ; les trois objectifs secondaires facultatifs (sans perte +3, rapide +2, précision ≥ 50 % sur au moins 5 tirs +2, plafond +7 cristaux) restent crédités avec la récompense en attente. Le record personnel du niveau est enregistré dans `ShipState` (schéma 6 depuis l'historique économique) avec les totaux de carrière et l'historique consultable dans l'écran records. Les dégâts de zone (roquettes, modules 55/56/57) ne sont pas attribués par arme ; les panneaux restent validés par les tests géométriques et l'audit multilingue, pas par une session humaine sur appareil.

## 1. Mécaniques vérifiées

| Mécanique | Référence / règle contrôlée | Résultat Godot | État |
| --- | --- | --- | --- |
| Déplacement du vaisseau | `Ship.as` : accélération, friction, consommation, bords | 9 contrôles déplacement, 4 caméra/limites | Conforme (logique) |
| Carburant | consommation à la poussée et au repos | contrôles de vaisseau et HUD | Conforme (logique) |
| Six familles d'armes | `Gun.as`, données de modules | 39 contrôles de différences d'armes | Conforme (logique) |
| Ciblage et cadence | `Unit.as`, `Gun.as`, bonus cabine 1 | 7 contrôles cadence, 4 bonus | Conforme (logique) |
| Projectiles | cycle de vie, vitesse, portée, collisions | 6 contrôles cycle, 7 collisions | Conforme (logique) |
| Dégâts et boucliers | `Unit.damageIt`, `Module.onDie` | 10 contrôles boucliers/PV | Conforme (logique) |
| Modules détruits | retrait des cabines, carburant, drops | contrôles de destruction et défaite | Conforme (logique) |
| Dernière cabine | `goHome()` / défaite | 7 contrôles de défaite | Conforme (logique) |
| Aliens trois tailles | `Alien.as`, `AlienSettings.as` | 903 contrôles ennemis | Partiel (timings non comparés) |
| Rôles d'ennemis (rapide, résistant, distance, soutien) | extension hors AS3 | 55 contrôles dédiés parmi 903 (46 + 9 renforts phase 3) : assignation déterministe, télégraphes 32/42/42/48 images, ruée, coup lourd blindé, tir à distance, soin 20 % dans 170 px, fureur sous 50 % des PV, récupération exposée +25 % après ruée manquée, ciblage de la cible la plus éloignée à portée, surcharge alliée +15 % sur 90 images, déterminisme | Partiel (logique testée, pas de session manuelle ni comparaison visuelle) |
| Paliers, télégraphes, vulnérabilité et récompense du boss (phase 3) | extension hors AS3 | 31 contrôles dédiés (9 renforts, 16 paliers/télégraphes/vulnérabilité/récompense, 6 paliers 2 et 3) : paliers assaut/pression/dernier souffle (100/66/33 %), vagues de 1/2/3 zones télégraphiées 54/50/46 images, fenêtres de vulnérabilité 120/96/72 images (cœur +50/+75/+100 %, faisceaux, rayons, parties et bras réellement suspendus), récompense de base + 1 par palier (base + 2 vérifié à l'audit) créditée une fois ; audit comportemental des 128 niveaux (2 048 contrôles : paliers 2 et 3, vague de 3 zones 46 images, vulnérabilité 72 images avec armes figées, reprise, victoire projectile et récompense base + 2) | Partiel (logique et simulations testées, lisibilité non jugée en main) |
| Espion | `AlienSpy.as` | 11 contrôles | Conforme (règles) |
| Vagues et plafond | `Wave.as`, `Galaxy.generate`, `Unit.enemies` | 16 contrôles, 128 configurations ; verrou caméra et caméra qui suit le vaisseau malgré l'espion vivant (niveau 4) | Conforme (configuration) |
| Base-boss | `AlienBaseGenerator.as`, `AlienHeart.as` | contrôles boss (dans ennemis et jeu), 30 attaques | Partiel (visuel/timings non comparés) |
| Faisceaux/rayons/bras | `AlienBeamer.as`, `AlienBaseRay.as`, `AlieBaseTaker.as` | rayons (44 pas) et bras (`dragTarget`/`rSpeed`) alignés ; faisceaux : oscillation lente des émetteurs autour du cœur (période ~177–199 frames, proche des timelines), collision sur le faisceau visible (segment 290 px), premier module touché par impact avec recharge 36 frames (0,6 s) par faisceau et par cible (quatre faisceaux superposés testés) ; contrôles et captures | Partiel (faisceaux, visuel) |
| Ressources/grappin | `Module`/`Resource` | 12 contrôles | Partiel (conteneurs incertains) |
| Récompenses | `AwardRecord`, `winOkClick` | 3 contrôles récompenses, 8 victoire, supplément tardif, tirage corrigé (HEAL/CALL/NUKE tirables) | Partiel (choix non cliqué manuellement) |
| Historique économique | `ShipState` (v6, 100 entrées), écran records | 20 contrôles historique (`--verify-ship`), 26 contrôles records (`--verify-screens`), 19 contrôles économie, 20 contrôles Faille/butin, localisation EN/FR/RU (386 clés) | Partiel (consultation testée en headless, pas de clic manuel) |
| Victoire | cœur détruit et phase `WON` | audit par projectile sur 128 niveaux | Conforme (condition) / Partiel (parcours) |
| Défaite | plus de cabine vivante | 7 contrôles | Conforme |
| Environnements de niveau | astéroïdes, turbulence, gravité (ajout du 19 décembre 2026) | 39 contrôles `--verify-game` (attribution, télégraphe, impact, tir allié/ennemi, départ hors cadre 20:9, poussée, attraction dont centre du puits, budget mobile, 12 libellés EN/FR/RU bornés), HUD des trois environnements et rochers actifs audité dans `--verify-screens` | Partiel (logique testée, pas de session manuelle ni appareil réel) |

**Retours visuels (phases 7 à 9)** : le hangar anime le vaisseau avec un plafond de 30 i/s (effets figés en mode rendu) et affiche l'écart de statistiques avant installation ; la boutique et l'atelier montrent des comparaisons colorées face au meilleur module possédé du même type et demandent une confirmation YES/NO avant achat, vente ou fabrication, suivie d'éclats courts. Aucun test sur appareil réel.

Total : **15 suites**, **5 064 contrôles** (dont 1189 jeu, 903 ennemis, 689
écran, 371 progression, 310 vaisseau, 275 retour des cristaux, 192 Faille,
456 hangar, 134 parcours utilisateur, 123 carte, 130 audio, 71 reprise de
récompense, 59 modules), plus **2 048 contrôles d'audit de niveau**. Aucun
échec dans les rapports du 23 décembre 2026 (écritures atomiques UX/langue/
audio et pause audio d'application couvertes).

Phase 2 — armes et modules (19 décembre 2026) : le DPS affiché et comparé suit
la cadence réelle (recharge minimale et espacement des salves), le laser chargé
couvre les niveaux 6-20 (faisceau 18→102 images), la synergie Feu concentré
s'applique après le plancher de recharge et l'Alien Gun (35) se débloque à
partir du niveau 20. Identités, synergies et contre-avantages :
`docs/BALANCE-MATRIX.md`. Limite : aucun ressenti joué à la main.

Phase 3 — rôles renforcés et boss à paliers (19 décembre 2026) : les quatre
rôles gagnent la fureur sous 50 % des PV, le zigzag et la récupération exposée
du rapide, le ciblage de la cible la plus éloignée à portée du tireur et la
surcharge des alliés soignés par le soutien. Le boss conserve `phase` AS3 et
ajoute trois paliers de combat (`combat_stage`), des vagues d'attaques de zone
télégraphiées, des fenêtres de vulnérabilité avec armes figées et une
récompense adaptée (`rewardBonus` + paliers franchis, budget effectif cumulé
de 12 972 cristaux contre 11 385 de base), vérifiés sur les 128 niveaux par
`--audit-levels` (5 nouveaux contrôles par niveau et sonde comportementale :
paliers 2 et 3, 3 zones 46 images, vulnérabilité 72 images, reprise, victoire
projectile et récompense base + 2). Limite : lisibilité des zones et tempo
attaque → vulnérabilité non jugés en main.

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
effectif **13 468** = 11 385 de base + 496 tardif + 1 587 de bonus de boss),
paliers cosmétiques du vaisseau à **3 800** cristaux (28,2 % du budget
effectif, contre 5 250 = 40,5 %), et `ProgressRules.roll_award` corrigé :
HEAL (56), CALL (57) et NUKE (55) sont désormais tirables, avec un seul
`rng.g()` et le même biais vers les petites fortunes. Le NUKE (55) passe de
maxLevel 2 à 3 (prix 600) : son niveau 3, prévu par le catalogue mais auparavant
inatteignable, devient récompensable ; `credit_crystals()` refuse un type
inconnu avant crédit et les séquences relues sont normalisées strictement
croissantes.
Budget effectif cumulé : **13 468** cristaux (11 385 de base + 496 tardif
+ 1 587 de bonus de boss) ; 18 clés EN/FR/RU ajoutées (386 clés UI) ;
15 suites, **5 039** contrôles. Limite : consultation et équilibrage non
validés par une session humaine.

Passe du 19 décembre 2026 : la polyphonie audio (16 voix globales, 3 par
identifiant), l'export/import de sauvegarde (checksum SHA-256, import
transactionnel, `.bak`) et les tests 21:9 complètent la couverture sans
modifier les règles de combat ni la matrice d'équilibrage. Limites : aucun
appareil Android réel, aucune écoute audio complète, aucune session humaine.

## 2. Scénario de combat

Le scénario couvert par les tests est :

1. chargement d'un niveau par `LevelManager` et `GameController` ;
2. placement du vaisseau et des modules ;
3. acquisition de cible par les tourelles ;
4. tir, déplacement et collision d'un projectile ;
5. application des dégâts au module ou au cœur ;
6. destruction, phase de victoire ou de défaite ;
7. récompense conservée dans l'état.

L'audit des 128 niveaux va plus loin qu'une simple présence de scène : il
initialise les vagues et la base, vérifie le corridor, active le cœur, puis
**tire un projectile de test dans le même chemin de collision qu'un tir réel**.
Le vaisseau reste à son point de départ et aucun ennemi n'est combattu
pendant cette étape. Ce n'est donc pas une validation de difficulté ou
d'équilibrage.

## 3. Interactions entre mécaniques

Les tests vérifient notamment :

- le bonus de cadence d'une cabine 1 sur les tourelles ;
- la réduction de dégâts des boucliers et leur régénération ;
- la perte de carburant proportionnelle à la destruction d'un réservoir ;
- le largage des ressources par un grappin détruit ;
- le passage de la dernière cabine à la défaite ;
- la conservation de la récompense après la victoire ;
- les collisions entre projectiles alliés/ennemis et modules.

L'audit de niveau charge toutes les mécaniques dans le même contrôleur, mais
ne prouve pas leur équilibre sur une partie longue.

## 4. Différences et approximations connues

- **Environnements de niveau** : cycle déterministe astéroïdes → turbulence →
  gravité hors tutoriel ; l'intensité bornée 0,75–1,25 n'est pas validée par
  une session de jeu ni sur appareil réel.
- **Terrain** : le bruit fBm de Godot n'est pas le Perlin Flash exact ; les
  corridors et zones ouvertes sont vérifiés, pas l'identité pixel du relief.
- **RNG AS3** : les variantes A/B du débordement uint ne sont pas confirmées
  sur appareil ; les niveaux 2–10 (2–20 pour les armes 10/15/30) utilisent la
  variante B calculée.
- **Boss** : les rayons et le bras suivent les formules et étapes AS3 ; les
  faisceaux ont une oscillation lente autour du cœur (période ~177–199
  frames, timings approchés des timelines) avec collision sur le faisceau
  visible (premier module touché, recharge 36 frames par faisceau et par
  cible) ; les
  intérieurs, certaines frames et les timings visuels ne sont pas comparés à
  une vidéo.
- **Effets** : le `GlowFilter` original est approximé par un shader.
- **Vagues** : la composition et les compteurs sont vérifiés ; la difficulté
  réelle et les timings ne sont pas comparés à une vidéo.
- **Modules** : les armes 10/15/30 proposent les niveaux 1–20 et le module
  fabriqué 50 va jusqu'au niveau 38 ; les autres types restent à 20 maximum
  (grappin relevé de 3 à 20), avec les plafonds de récompense 3 pour `57` et `55`,
  1 pour `56` (NUKE niveau 3 rendu accessible le 19 décembre 2026). Les statistiques 11–20 sont calculées par le
  modèle AS3, pas observées sur appareil.
- **Premium/IAP** : les cartes premium sont visibles mais non achetables.
- **Écrans de fin** : `winroom` applique le reset final à l'affichage et le
  persiste ; le retour ouvre le menu au lieu de fermer les scènes.
- **Navigation carte** : défilement continu avec élan livré ; le rendu exact
  du `scrollLayer` original n'est pas comparé image par image.
- **Détails et trophées** : `details`, `recordsRoom`, les animations de
  trophées (auto-scroll, étoiles, son 1, notification) et les textes volants
  de `craft` sont livrés ; les notifications Android ne sont pas testées sur
  appareil.

## 5. Ce qui n'est pas prouvé

Une session de combat humaine complète, la fidélité visuelle exacte des
attaques du boss, l'équilibrage, les timings d'animation et la difficulté des
128 niveaux ne sont pas prouvés. Le rapport de comparaison des ennemis indique déjà
`comparableToGameplayVideo = false` : aucune vidéo originale de gameplay n'a
été fournie. Ces points sont classés **non vérifiables** ou **partiels**, pas
conformes.



