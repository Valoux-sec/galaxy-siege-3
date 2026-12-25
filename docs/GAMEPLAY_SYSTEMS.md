# Galaxy Siege: Reborn — Systèmes de gameplay

Date : 21 décembre 2026. Description des mécaniques **réellement présentes dans
le code Godot**. Les valeurs citées sont celles du code et des données ; aucune
modification d'équilibrage n'a été faite pendant cette passe.

## 1. Boucle de jeu et modes

| Mode | Déclenchement | Règles principales | Code |
| --- | --- | --- | --- |
| Campagne | Carte ou reprise d'une récompense | 128 niveaux, objectif = détruire le cœur alien, défaite si toutes les cabines sont détruites ; victoire → récompense en attente → choix/confirmation → sauvegarde | `scripts/game/game_controller.gd`, `game_state.gd`, `game_screen.gd` |
| Faille | Portail Faille / bouton dédié | Niveau ouvert vertical sans fin, objectif inactif, pas de `complete_level` ; montée, rebase de 30 rangées, vagues croissantes, banque de cristaux, extraction confirmée ou destruction (moitié du butin perdue) | `scripts/farm/*`, `game_controller.gd:setup_farm`, `_extend_farm_world` |
| Défi quotidien | Carte « Défi du jour » du portail Faille | Même moteur que la Faille, graine et date dérivées de la date locale `AAAA-MM-JJ`, une tentative par jour, récompense 5 cristaux/vague plafonnée à 25 | `scripts/progression/daily_challenge.gd`, `game_screen.gd` (`daily: true`) |

## 2. Vaisseau et construction

- **Modules** : 20 types définis dans `data/modules.json` et chargés par
  `ModuleCatalog`. Quatre modules de départ : `[5,1]` FUEL, `[10,1]` RIFFLE,
  `[15,1]` LASER, `[25,1]` GRABBER.
- **Grille du hangar** : placement des modules sur une grille pilotée par
  `scripts/hangar/hangar_geometry.gd` (`CELL = 50`, origine et rectangle de
  grille, stock séparé en 3 colonnes). Le placement et le glisser-déposer sont
  couverts par `--verify-hangar-ui` (456 contrôles).
- **Validation d'un vaisseau** (`ShipState.validate_ship`) : capacité, cabines
  et carburant. La **connexité** n'est pas bloquante : c'est un diagnostic
  visuel, conformément au choix historique de `Hangar.shipIsWrong`.
- **Statistiques** : `ShipStats` calcule les valeurs réelles par module à
  partir du catalogue et des synergies. La parité avec
  `tools/balance_matrix.py` est vérifiée sur 25 cas (`docs/ship-parity.json`).
- **Configurations** : trois emplacements (`ship_configs`) avec instantané,
  chargement transactionnel et comparaison.
- **Atelier (`craft`)** : fabrication du module 50 (`CRAFTED`) à partir de
  cristaux R/G/B et d'une formule de statistiques ; niveau maximal 38. Comparaison
  avec le meilleur module possédé et confirmation modale avant fabrication.

### Types de modules

| ID | Clé | Rôle | Notes de gameplay |
| ---: | --- | --- | --- |
| 0 | `CABIN` | Cabine de base | Contrôle le vaisseau ; la dernière cabine détruite = défaite |
| 1 | `CABIN_1` | Cabine 1 | Bonus de cadence des tourelles |
| 2 | `CABIN_2` | Cabine 2 | 25 % d'ignorer un dégât de 1 ; sinon −25 % par cabine (plafonné à 75 %) |
| 3 | `CABIN_3` | Cabine 3 | Module premium, non acheté en cristaux |
| 5 | `FUEL` | Réservoir | Carburant consommé à la poussée et au repos |
| 10 | `RIFFLE` | Tourelle à balles | Salves guidées, cadence plafonnée par l'espacement des balles |
| 15 | `LASER` | Laser | Balle rapide puis faisceau chargé perforant aux niveaux 6–20 (18→102 images) |
| 20 | `SHIELD` | Bouclier | Champ de force circulaire, régénération, absorption/renvoi des tirs ennemis |
| 25 | `GRABBER` | Grappin | Collecte les ressources ; largue son butin s'il est détruit |
| 30 | `ROCKET` | Lance-roquettes | Roquette lourde mono-cible, cible le plus gros ennemi, 4 redirections, pas de dégâts de zone |
| 35 | `ALIENGUN` | Canon alien | Multi-balles ; déblocable à partir du niveau 20 |
| 36 | `PLASMA` | Plasma | Module premium hors économie locale |
| 40 | `SHIELD2` | Bouclier lourd | Second palier de bouclier |
| 50 | `CRAFTED` | Module fabriqué | Statistiques R/G/B, recharge fixe de 90 images, niveau max 38 |
| 55 | `NUKE` | Arme spéciale | Déclenchement par bouton, dégâts de zone ; max 3 (prix 600), niveau 3 récompensable |
| 56 | `HEAL` | Réparation | Soin ; niveau 1 uniquement |
| 57 | `CALL` | Appel de soutien | Vaisseau support ; max 3 |
| 60 | `RAILGUN` | Railgun | Trait perforant rapide limité à la portée du module |
| 61 | `SCATTER` | Canon à plomb | Éventail non guidé de plombs à courte portée |
| 62 | `TESLA` | Bobine Tesla | Éclair instantané en chaîne (rayon 140 px), visible 8 images |

Plafonds (`ModuleCatalog.MAX_LEVELS`) : 20 par défaut, 50 → 38, 55 → 3,
56 → 1, 57 → 3. Les modules premium (36, 1/2/3, etc.) restent sans IAP.

### Synergies et règles de dégâts

- **Feu concentré** : +10 % de dégâts (arrondis), −10 % de recharge appliquée
  après le plancher de 10 images, espacement des balles d'une salve à 9 images
  au lieu de 10.
- **Liaison réacteur** : +15 % de portée des armes.
- **Bouclier en réseau** : +15 % de PV des deux boucliers, recalculés par
  `ShipController.recalc_stats` (un bouclier adjacent à deux boucliers n'est
  plus compté deux fois).
- **CABIN_2** : 25 % d'ignorer un tir à 1 dégât ; réduction de 25 % par cabine
  pour les autres tirs, plafonnée à 75 %.
- Un projectile qui touche une cible est **toujours consommé**, que les dégâts
  soient appliqués ou ignorés (corrigé le 21 décembre 2026).

## 3. Combat

- **Boucle** : `GameController.step()` à pas fixe 1/60 s ; entrées clavier,
  souris, tactile et manette unifiées dans `GameController.input`.
- **Ciblage** : acquisition automatique par tourelle ; le ROCKET privilégie la
  cible au plus grand rayon ; les ennemis « distance » visent la cible la plus
  éloignée à portée.
- **Projectiles** (`GameProjectile`, `ProjectileSystem`) : balles guidées,
  balles non guidées à portée limitée, laser, faisceau chargé, roquettes,
  railgun perforant, éclair Tesla en chaîne, champ de force qui réfléchit les
  tirs ennemis. Plafond dur de 512 projectiles actifs ; télémétrie par tir
  (`shot_id`, `last_hit_target`, `last_hit_damage`).
- **Collisions** (`CollisionSystem`) : distances au carré, test de segment pour
  faisceaux/rail, entrée dans un champ de bouclier, application centralisée des
  dégâts.
- **Santé et destruction** (`HealthSystem`) : PV par module, pas de PV global ;
  mort d'une cabine → retrait de son contrôle ; dernière cabine → `lose` ;
  réservoir détruit → perte de carburant au prorata ; grappin détruit → largage
  du butin ; boucliers régénérés de `min(5, PV/20)` toutes les 60 frames à la
  frame 30.
- **Modules à bouton** 55/56/57 : déclenchement manuel via l'interface, effets
  de zone, soin ou vague de soutien.

## 4. Ennemis, rôles et boss

- **Aliens trois tailles** (petit, moyen, grand) avec vagues et plafond
  `ENEMY_CAP = 130` par vague ; espion alien ; configuration déterministe par
  niveau (`EnemyLevelConfig`).
- **Rôles Reborn** (assignation déterministe, niveau 0 neutre) :
  - rapide : ruée télégraphiée 32 images, zigzag, récupération exposée (+25 %
    de dégâts subis) après une ruée manquée, fureur sous 50 % des PV ;
  - résistant : coup lourd blindé, télégraphe 42 images, fureur ;
  - distance : tir à distance, télégraphe 42 images, ciblage de la cible la
    plus éloignée à portée, fureur ;
  - soutien : soin de 20 % dans un rayon de 170 px, télégraphe 48 images,
    surcharge des alliés soignés (+15 % pendant 90 images), fureur.
- **Boss** : base alien avec cœur, parties latérales, tourelles, faisceaux
  lents (oscillation période ~177–199 images, segment de collision 290 px,
  recharges 36 images par faisceau et par cible), rayons et bras alignés AS3.
  Trois paliers `combat_stage` à 100/66/33 % des PV : vagues de 1/2/3 zones
  télégraphiées 54/50/46 images, fenêtres de vulnérabilité 120/96/72 images
  (cœur +50/+75/+100 %, armes/parties figées), récompense de base + 1 par palier
  (base + 2 vérifié), créditée une fois. Présent sur les 128 niveaux (cœur,
  parties latérales, trois paliers) ; les niveaux 1 et 2 n'ont pas de partie
  centrale en plus (`bossParts = 0`) et gardent le bonus de base complet
  (2 + 1 par palier = 4 cristaux, comptés dans la récompense effective : 25 et 21).
- **Environnements** (`LevelEnvironment`) : astéroïdes (plafond 8, télégraphe,
  impact module, tirs alliés/ennemis), turbulence (calme, annonce, poussée le
  long du vent), gravité (puits attractif). Cycle strict hors tutoriel, neutre
  en Faille et dans les tests de boss.

## 5. Progression, économie et récompenses

- **Carte** : 128 colonnes × 5 lignes (y −2..+2), une étoile centrale par
  colonne, liens et positions déterministes (`MapModel`). Noms de planètes
  générés par `AS3Random` à partir des tables de la langue active (corrigé le
  21 décembre 2026).
- **Déblocage des niveaux** : `ProgressRules` ; niveaux terminés suivis dans
  `completed_levels` (clé `x:y`) et `max_completed_level`.
- **Récompenses** : `ProgressRules.level_reward` (base + écart aléatoire +
  niveau + supplément tardif `+max(0, (niveau − 63) // 4)`) ; récompense de boss
  adaptée (`rewardBonus`, paliers atteints) ; objectifs secondaires facultatifs
  (sans perte +3, rapide +2, précision ≥ 50 % sur au moins 5 tirs +2, plafond
  +7). Budget effectif cumulé : 13 473 cristaux (11 387 base + 496 tardif +
  1 590 bonus de boss).
- **Tirages de récompense** : `ProgressRules.award_choices`, un seul
  `rng.g()`, tirage corrigé pour HEAL/CALL/NUKE ; cartes possédées ou hors
  catalogue non sélectionnables ; achat différé possible.
- **Récompense en attente** : sauvegardée avant tout choix
  (`pending_reward`), reprise après fermeture brutale, musique de victoire et
  panneau rejoués à la reprise (corrigé le 21 décembre 2026), validation unique
  verrouillée (`_claim_in_progress`, `_outcome_claimed`).
- **Économie** : cristaux blancs et R/G/B, ingénieurs, taille du port ; achat,
  vente, amélioration, fabrication ; historique glissant de 100 entrées
  (`ship_state.gd`, schéma 6), 9 types d'opérations (`buy`, `sell`, `upgrade`,
  `craft`, `reward`, `farm`, `daily`, `gather`, `loot`) et 4 monnaies
  (`crystal`, `R`, `G`, `B`).
- **Records et carrière** : record personnel par niveau, totaux de carrière
  (batailles, victoires, défaites, dégâts, éliminations, tirs, cristaux bonus),
  historique paginé dans l'écran records.
- **Trophées** : 5 trophées permanents (`KILL3BOSS`, `BUILD45`, `UPGRADE20`,
  `SAVE20`, `WINNER`) conservés au reset final ; `winroom` ouverte après la
  dernière planète.
- **Sauvegarde** : `ShipState` v6, écriture temporaire + `.bak`, migrations
  v4/v5 → v6, validation des valeurs, export/import texte avec empreinte
  SHA-256 tronquée non authentifiée, import transactionnel.

## 6. Faille : règles détaillées

- Niveau ouvert dédié généré par `LevelManager.load_farm(seed)` ; `level_x`
  reste −1, aucun déblocage de niveau ni récompense de campagne.
- Montée verticale : quand le vaisseau franchit `FARM_REBASE_Y`, le niveau
  ajoute `FARM_REBASE_ROWS = 30` rangées, décale le vaisseau, la caméra, le
  fond, les ennemis, projectiles, effets, ressources, explosions nucléaires,
  vagues de réparation et ailiers de soutien. Les ancres d'arcs de bouclier et
  les points Tesla sont désormais décalés aussi (corrigé le 21 décembre 2026).
- **Butin** : cristaux collectés et butin stocké (`bank`), bonus de risque
  (`risk_bonus`), compteurs de vagues et combo. À l'extraction, le bonus de
  risque est sécurisé ; en cas de destruction, la moitié du butin est perdue
  (`_halve_items`).
- **Confirmation d'extraction** : premier appui (bouton retour, flèche ou
  Échap) arme la confirmation pendant 150 pas de 1/60 s = 2,5 s ; cette
  minuterie avance au temps simulé et est gelée par la pause (corrigé le
  21 décembre 2026). Un second appui confirme l'extraction.
- **Défi quotidien** : branche `daily` de la Faille, récompense créditée une
  seule fois, journal `dailyRuns`/`dailyBestWave`.

## 7. Interface, accessibilité et langues

- **Écrans routés** : `language_select`, `loading`, `main_menu`, `hangar`,
  `map`, `game`, `farm`, `shop`, `craft`, `trophies`, `winroom`, `details`,
  `records`, `settings` (+`viewer` outil de développement).
- **Cadrages** : stage logique 820 × 480 étendu en largeur sur mobile 20:9 et
  21:9, helpers de zone sûre (`scripts/ui/android_safe_area.gd`,
  `stage_layout.gd`), HUD adaptatif.
- **Commandes** : clavier (ZQSD/WASD/flèches), souris, tactile (joystick
  flottant/fixe, gaucher, ancre, échelle, opacité, sensibilité), manette.
  Pause avec Échap/B.
- **Options** : volumes musique/effets, activation, plafond FPS (60 par
  défaut à terme), réduction des effets, qualité des effets, vibrations.
- **Langues** : EN/FR/RU ; détection de la locale au premier lancement, écran
  de choix dédié, sélecteur dans les réglages, bouton langue dans le tutoriel ;
  146 clés de textes de données par langue, 386 clés UI, 101 clés UX.
- **Effets et finitions** : écran de fin de mission complet, notifications de
  trophées, transitions, effets courts d'achat/vente/fabrication, tutoriel du
  hangar en 7 étapes.

## 8. Choix de conception à ne pas « corriger »

- Absence d'IAP, de publicité et de classement en ligne.
- Modules premium non achetables en cristaux.
- Connexité non bloquante.
- ROCKET sans dégâts de zone (contrairement à une hypothèse antérieure).
- Faille sans progression de campagne.
- Bonus et rôles Reborn conservés tels quels.
- L'AAB 1010 réexporté le 23 décembre 2026 utilise le libellé Android
  « Galaxy Siege: Reborn » ; l'export 1009 du 21 décembre 2026 est remplacé ;
  les artefacts antérieurs (APK universel code 1005, anciens packages) gardent
  leurs métadonnées d'origine.
