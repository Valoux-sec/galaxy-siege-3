# Galaxy Siege: Reborn — Vision du projet

Date : 21 décembre 2026
Version du dépôt : `0.10.0` (`project.godot`), branche `refonte-mobile-2026-12-19`
Portée : état réel du code Godot 4.7.2 au 21 décembre 2026. Les documents
`docs/audit/*.md`, `docs/STEP*.md` et `docs/TECHNICAL.md` restent les archives
détaillées ; ce document fixe la vision et distingue le livré, l'en cours, le
bug et l'absent.

## 1. Nature du projet

**Galaxy Siege: Reborn** est un nouvel épisode de la franchise Galaxy Siege,
développé sous Godot 4 (GDScript). Ce n'est ni un remake à l'identique, ni une
copie de Galaxy Siege 3.

Les épisodes précédents et les dépouillements conservés dans le dépôt servent
de fondations et de références :

- **Galaxy Siege 3** (`galaxy-siege-3.apk`, `apk-work/`, `data/*.json`,
  `docs/audit/*` et `docs/COMPARAISON-ORIGINAL-RECONSTRUCTION.md`) fournit la
  boucle de combat, la grille de modules, les 128 niveaux, les formules de
  statistiques et de nombreux repères de progression.
- **Galaxy Siege 2** (`apk2-work/`, `docs/GALAXY-SIEGE-2.md`) documente
  l'évolution antérieure de la franchise.
- **Space Arena** (`space-arena-assets/`, `docs/ART-INSPIRATION-APK.md`) a
  servi de référence d'inspiration visuelle, sans reprise de pixels dans les
  planètes originales générées pour Reborn.

La maquette HTML5 historique (`game.js`, `index.html`, `styles.css`) est un
prototype de la première reconstruction web. **Ce n'est pas l'implémentation
du jeu courant** : le jeu est `project.godot` → `scenes/main.tscn` → Godot.
Les deux implémentations ne doivent pas évoluer en parallèle.

## 2. Vision actuelle

Reborn conserve l'ADN de la franchise — un vaisseau assemblé module par module,
un capitaine qui survit avec ses cabines, du carburant, des cristaux à
collecter, une carte de 128 planètes à conquérir et des combats spatiaux
automatiques — et l'enrichit dans six directions :

1. **Construction lisible et stratégique** : un hangar tactile, une grille de
   modules, des statistiques calculées par `ShipStats`, des fiches d'écart avant
   installation, des synergies explicites et trois emplacements de
   configurations de vaisseau.
2. **Combat plus lisible** : rôles d'ennemis télégraphiés, boss à trois paliers
   avec fenêtres de vulnérabilité, faisceaux lents, tourelles 60/61/62 et
   lance-roquettes au kit graphique dédié, environnements de niveau
   (astéroïdes, turbulence, gravité).
3. **Rejouabilité hors ligne** : la **Faille**, montée verticale sans fin avec
   banque de butin, bonus de risque et extraction confirmée ; le **défi
   quotidien**, déterministe à partir de la date locale, sans serveur.
4. **Progression plus complète** : carte à défilement continu, 128 niveaux,
   récompenses tirées par `ProgressRules`, supplément tardif, atelier de
   fabrication (`craft`, module 50), historique économique de 100 entrées,
   records locaux, 5 trophées permanents et salle des vainqueurs.
5. **Expérience mobile et accessible** : zones sûres Android, cadrages 4:3 à
   21:9, commandes tactiles configurables, plafond d'images par seconde,
   réduction des effets, tutoriel guidé, trois langues (EN/FR/RU).
6. **Identité propre** : nom « Galaxy Siege: Reborn », logo du menu
   (`scripts/menu/main_menu_geometry.gd`), icône et planètes originales,
   métadonnées de projet et d'export alignées.

## 3. Systèmes fondamentaux (livrés)

| Domaine | Système livré | Point d'entrée principal |
| --- | --- | --- |
| Construction | Grille de modules, validation capacité/cabines/carburant, configurations ×3, atelier | `scripts/ship/ship_state.gd`, `scripts/hangar/*`, `scripts/craft/*` |
| Vaisseau | 20 types de modules, niveaux 1–20 (50 jusqu'à 38 ; 55/57 plafonnés à 3, 56 à 1), synergies | `scripts/ship/module_catalog.gd`, `scripts/ship/ship_stats.gd` |
| Combat | Pas fixe 60 Hz, ciblage automatique, 6 familles d'armes, projectiles, boucliers, dégâts par module | `scripts/game/game_controller.gd`, `weapon_system.gd`, `projectile_system.gd`, `collision_system.gd`, `health_system.gd` |
| Ennemis | Petits/moyens/grands, rôles rapide/résistant/distance/soutien, espion, vagues plafonnées | `scripts/game/enemy_system.gd`, `enemy_alien.gd`, `enemy_level_config.gd` |
| Boss | Cœur alien, parties, faisceaux/rayons/bras, 3 paliers, vulnérabilité, récompense adaptée | `scripts/game/enemy_boss.gd`, `boss_part.gd`, `alien_heart.gd` |
| Progression | Carte 128 niveaux, déblocages, récompenses, étoiles, trophées, reset final | `scripts/progression/map_model.gd`, `progress_rules.gd`, `ship_state.gd` |
| Économie | Cristaux et R/G/B, achat/vente/amélioration/fabrication, historique | `scripts/shop/*`, `scripts/craft/*`, `ship_state.gd` |
| Faille | Montée sans fin, rebase du monde, banque, extraction, défi quotidien | `scripts/farm/*`, `game_controller.gd`, `daily_challenge.gd` |
| Interface | Écrans natifs vectoriels, HUD, overlays, menu, cartes, fin de mission | `scripts/menu/*`, `scripts/ui/*`, `scripts/ux/*` |
| Données | 12 JSON validés par `DataStore`, sauvegarde `ShipState` v6, export/import SHA-256 | `scripts/autoload/data_store.gd`, `ship_state.gd` |
| Audio | Catalogue 65 sons, musiques par niveau (`niveau % 3`), polyphonie 16 voix | `scripts/autoload/audio.gd`, `audio_catalog.gd` |
| Langues | EN/FR/RU : 146 textes de données par langue, 386 libellés UI, 101 libellés UX | `scripts/autoload/localizer.gd`, `data/texts*.json`, `ui_texts.json`, `ux_texts.json` |

## 4. Caractéristiques propres à Reborn (nouveautés et évolutions)

Éléments qui n'existent pas tels quels dans Galaxy Siege 3 et relèvent de la
conception Reborn :

- **Rôles d'ennemis télégraphiés** : télégraphes de 32/42/42/48 images, fureur
  sous 50 % des PV, récupération exposée après une ruée manquée, ciblage de la
  cible la plus éloignée pour le tireur, surcharge alliée du soutien.
- **Boss à trois paliers** (assaut/pression/dernier souffle à 100/66/33 %),
  vagues de zones télégraphiées, fenêtres de vulnérabilité de 120/96/72 images
  avec armes figées, récompense de base + 1 par palier.
- **Environnements de niveau** : astéroïdes, turbulence, gravité, attribués en
  cycle hors tutoriel, avec HUD dédié.
- **Faille** : monde vertical étendu par rebase (30 rangées), banque de
  cristaux, butin conservé à l'extraction, moitié perdue à la destruction,
  bonus de risque, confirmation d'extraction de 2,5 s.
- **Défi quotidien** hors ligne : graine et récompense dérivées de la date
  locale (5 cristaux par vague, plafond 25), une seule tentative par jour.
- **Configurations de vaisseau** : trois emplacements, chargement transactionnel,
  comparaison de statistiques.
- **Historique économique** : schéma `ShipState` v6, 100 entrées glissantes,
  9 types d'opérations, 4 monnaies, panneau paginé dans les records.
- **Écran de fin de mission enrichi** : modèle de données réel
  (`win_panel_model.gd`), ventilation des récompenses, cartes d'amélioration
  tactiles, validation unique.
- **Records personnels et carrière**, **winroom**, **tutoriel du hangar**
  (7 étapes, EN/FR/RU, navigation clavier/manette/tactile), **écran de choix
  de langue au premier lancement**.
- **Armes et kits graphiques** : RAILGUN 60, SCATTER 61, TESLA 62 et kit
  lance-roquettes 30 ; laser chargé niveaux 6–20 ; refonte graphique des
  tourelles 60/61/62 et du lance-roquettes.
- **Équilibrage Reborn** : supplément tardif de récompense
  `+max(0, (niveau - 63) // 4)` (+496 cristaux), paliers cosmétiques à 3 800
  cristaux, tirage des récompenses HEAL/CALL/NUKE corrigé, 60 overrides de
  niveaux reproductibles (matrice `docs/BALANCE-MATRIX.md`).

## 5. Décisions de conception identifiées (à préserver)

Le détail et les preuves sont dans `DESIGN_DECISIONS.md`.

- Les modules premium (PLASMA 36, CABIN_1/2/3, etc.) restent **non achetables** :
  aucun IAP, aucune publicité, aucun classement Google Play n'est réintroduit.
- La connexité du vaisseau est un **diagnostic visuel non bloquant**, pas une
  condition de lancement (comportement de `Hangar.shipIsWrong`).
- Les formules, prix, récompenses et overrides actuels ne sont pas modifiés
  sans validation ; une correction non destructive ne doit pas déplacer
  l'équilibre.
- La Faille ne déclenche jamais `complete_level`, ne donne ni étoile ni
  récompense de campagne ; le défi quotidien réutilise son moteur.
- La sauvegarde ne doit jamais être cassée : toute lecture reste tolérante,
  l'export/import utilise `.bak` et un import transactionnel.
- Les ajouts récents (rôles, paliers, environnements, Faille, historique,
  tutoriel) ne sont pas des bugs à « corriger » vers l'AS3.
- La maquette HTML5 n'est pas la cible fonctionnelle.

## 6. Éléments à préserver en priorité

1. Boucle combat → victoire/défaite → récompense → sauvegarde → reprise.
2. Sauvegardes existantes (`saveVersion` 6, migrations v4/v5 → v6).
3. Courbe de récompense et économie validées (budget effectif 13 468 cristaux).
4. Lisibilité mobile : safe area, cadrages 20:9 et 21:9, HUD adaptatif.
5. Déterminisme : `AS3Random`, graines de niveau, carte, défi quotidien.
6. Trois langues complètes et bascule sans redémarrage.
7. Identité Reborn (nom, logo, icônes, planètes originales).
8. Tests et garde-fous documentaires (`tools/check_docs.py`,
   `check_counters.py`, `check_export_hygiene.py`, `asset_weight_report.py`).

## 7. Classification de l'existant (A/B/C/D)

| Classe | Définition | Exemples au 21 décembre 2026 |
| --- | --- | --- |
| **A — volontaire et fonctionnel** | Conçu pour Reborn, testé | Rôles télégraphiés, boss à paliers, Faille, défi quotidien, historique économique, configurations, tutoriel, écran de fin, environnements, langues EN/FR/RU |
| **B — volontaire, en cours** | Amorcé, perfectible | Personnalisation avancée du vaisseau (3 configs seulement), récompense cosmétique du défi quotidien, instrumentation des performances, remplacement des ressources tierces |
| **C — incomplet par bug** | Intention claire, défaut corrigé le 21 décembre 2026 | Projectile guidé/roquette collé après un tir ignoré par CABIN_2 ; musique de victoire absente à la reprise d'une récompense ; minuterie d'extraction dépendante des FPS/pause ; arc de bouclier et éclair Tesla non décalés au rebase Faille ; touches du tutoriel hors arbre ; noms de planètes figés sur la première langue ; métadonnées d'identité restées « Galaxy Siege 3 » |
| **D — réellement absent** | Hors périmètre ou non commencé | IAP, publicités, Google Play Games/classement en ligne, cloud, partage communautaire, portage navigateur de la version Godot, distribution légale des assets tiers |

Points restant à trancher (classe B ou questions de conception) : auto-soin du
soutien, salves de l'ALIENGUN porté par le soutien, comptage des surtirs dans
`damage_dealt`, arbitrage sur l'import de `maxCompleted`, accès au stockage
chez un artisan, validation sur appareil Android réel, stratégie de licence
des ressources.

## 8. Limites de cette vision

- Aucun test sur appareil ou émulateur Android n'a été exécuté.
- Aucune session humaine complète de jeu n'a été jouée ; les tests couvrent
  des règles, des états et des géométries, pas le ressenti ni la difficulté.
- Le dépôt public contient encore des ressources commerciales extraites
  (Galaxy Siege 3, Galaxy Siege 2, Space Arena) : **Reborn n'est pas prêt pour
  une distribution publique** tant que `ASSET_LICENSE_AUDIT.md` n'est pas soldé.
- Les performances (FPS, mémoire) ne sont pas instrumentées ; les plafonds
  (512 projectiles, 130 ennemis, 30 i/s de redessin du hangar) sont des
  garde-fous de conception, pas des mesures de terrain.
