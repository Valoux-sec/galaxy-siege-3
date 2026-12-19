# Extension du cahier des charges — étude, décisions et limites

Date : 19 décembre 2026. Ce document complète la livraison de l'extension :
il distingue ce qui est **déjà couvert et testé**, ce qui a été **ajouté dans
cette passe**, et ce qui reste **étudié sans être implémenté**. Aucun élément
n'est annoncé comme joué sur appareil réel.

## 1. Audit du gameplay réel et équilibrage

- **Livré** : `tools/balance_matrix.py` lit l'audit réel des 128 niveaux
  (`docs/audit/levels.json`), l'économie (`Data/levels.json`), les statistiques
  des modules (`docs/module_stats.json`, variante A) et reproduit les formules
  exactes de `ShipStats` (DPS, laser chargé, synergies de placement). Il écrit
  `docs/BALANCE-MATRIX.md`, `docs/balance-matrix.csv` et
  `docs/balance-matrix.json`.
- **Constats mesurés** : 126 niveaux avec boss central (les niveaux 1 et 2 n'en
  ont pas, mais ont des pièces latérales), 43 niveaux sous la charge d'alerte
  basse, 31 au-dessus de la charge haute, 0 récompense hors plage attendue.
  `Data/levels.json` documente l'ancienne formule de récompense tandis que
  `ProgressRules.level_reward` applique le boost ×~1,6 : la matrice le signale.
- **Profils simulés** : défensif équilibré, offensif verre-canon et feu
  concentré avec réseau de boucliers. Le rendement théorique est chiffré, mais
  la viabilité en combat réel n'est **pas** prouvée par ces calculs.
- **Limites assumées** : le score de charge est un indice de contenu, pas une
  simulation image par image ; aucune donnée de niveau n'a été modifiée sans
  validation en jeu.

## 2. Rejouabilité (étude)

Existant hors ligne : 128 niveaux, mode Faille, 5 trophées permanents,
objectifs de carrière dans les records, records locaux et suivi des essais.

Décisions proposées, non implémentées dans cette passe (elles demandent un
nouveau schéma de sauvegarde et des écrans dédiés) :

- **Défis quotidiens facultatifs hors ligne** : graine dérivée de la date
  locale, une tentative enregistrée localement, sans connexion obligatoire ni
  série punitive ; récompense cosmétique ou plafonnée.
- **Défis hebdomadaires** : trois contrats (ex. vaincre un boss sans bouclier,
  finir un niveau avec une seule arme), réinitialisés le lundi local.
- **Défis de boss et objectifs de campagne** : réutiliser les niveaux existants
  avec contraintes optionnelles plutôt que créer des niveaux artificiels.
- **Records personnels et collection** : étendre le panneau Records existant
  (temps, dégâts encaissés, modules possédés) sans récompense répétitive.
- **Refusé** : connexion obligatoire, énergie limitée, récompenses à répétition
  automatique.

## 3. Personnalisation (étude)

Existant : 20 types de modules (17 d'origine + 3 armes ajoutées), variantes
visuelles par niveau (art HD des modules), analyse du vaisseau et conseils de
construction, profil unique sauvegardé automatiquement.

Propositions non implémentées :

- **Configurations multiples** : 3 emplacements de construction dans le profil
  (nom, modules, cases), validation par `ShipStats.entries_for_ship` ; le
  schéma v3 actuel ne stocke qu'un vaisseau.
- **Comparaison de deux constructions** : réutiliser `ShipStats.evaluate` sur
  deux instantanés et afficher les écarts dans le hangar.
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

Étude de rôles complémentaires (non implémentée ici) : rapide (petit ennemi à
trajectoire infléchie), résistant (grand ennemi lent), distance (moyen ennemi
qui tire à portée), soutien (soigneur ou bouclier de groupe), défensif (groupe
qui se referme), spécialiste (rafale ou attaque de zone). Les attaques
dangereuses doivent toutes avoir un télégraphe visuel, comme les faisceaux
actuels ; les boss doivent changer de phase selon leurs PV restants. Une
validation en jeu est obligatoire avant d'activer ces rôles, car les vagues
actuelles sont déjà auditées et équilibrées.

## 5. Événements et variétés des environnements

Existant : terrain procédural par niveau (graphe, couloir, lair), ressources
et décors de fond ; 128 graines auditées avec empreinte de terrain.

Étude (non implémentée ici) : champs d'astéroïdes, turbulences, zones de
gravité, structures et zones de récompense. Les conséquences de gameplay
doivent rester lisibles sur smartphone (pas de particules coûteuses ni de
voile masquant les projectiles) ; les événements doivent être annoncés avant
la vague. Les profils graphiques faible/moyen/élevé coupent uniquement les
couches d'ambiance (aurore, poussière, météores), jamais les projectiles, les
boucliers ou les télégraphes.

## 6. Localisation intégrale

- 271 clés UI EN/FR/RU dans `Data/ui_texts.json` (LF) contrôlées par
  `--verify-screens` (543 contrôles, aucune troncature EN/FR/RU), 101 clés UX
  dans `Data/ux_texts.json` et textes de données dans `Data/`.
- Les nouveaux libellés de l'extension (profils graphiques, 30/60 FPS,
  conseils de construction) sont dans les trois langues et référencés par les
  sources auditées.
- Architecture extensible : `Localizer` choisit la langue, `Data/ui_texts.json`
  porte les traductions ; ajouter une langue demande une entrée par clé et un
  test de mise en page dans `--verify-screens`.

## 7. Cadrage mobile et zones sûres

Existant : viewport de référence 820×480, `StageLayout` pour les écrans
16:9, 20:9 et 21:9, `--verify-screens` (543 contrôles), `--verify-ui-geometry`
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

- `SAVE_VERSION = 3` : les profils v1 et v2 sont migrés automatiquement
  (`effectsQuality` par défaut `low` si effets réduits, `fpsCap` à 60).
- Écriture atomique, fichiers `.bak`/`.prev`/`.tmp`, marqueur de reset,
  récupération de récompense en attente : vérifiés par `--verify-ship` (224),
  `--verify-progress` (320) et `--verify-user-path` (133).
- La limite 30/60 FPS est désormais appliquée dès le démarrage normal (menu,
  carte, hangar, tutoriel) à partir du profil sauvegardé, en plus de la pause
  en partie ; les modes test/rendu gardent leur cadence déterministe.
