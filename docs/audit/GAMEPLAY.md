# Rapport de comparaison du gameplay

Version **0.10.0-step10**, état des vérifications au **15 décembre 2026**.
Les références sont les classes AS3 décompilées et
les données extraites ; les résultats sont ceux de `--verify-game`,
`--verify-enemies`, `--verify-progress`, `--verify-screens`,
`--verify-user-path` et `--audit-levels`.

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
| Aliens trois tailles | `Alien.as`, `AlienSettings.as` | 801 contrôles ennemis | Partiel (timings non comparés) |
| Espion | `AlienSpy.as` | 11 contrôles | Conforme (règles) |
| Vagues et plafond | `Wave.as`, `Galaxy.generate`, `Unit.enemies` | 16 contrôles, 128 configurations ; verrou caméra et caméra qui suit le vaisseau malgré l'espion vivant (niveau 4) | Conforme (configuration) |
| Base-boss | `AlienBaseGenerator.as`, `AlienHeart.as` | contrôles boss (dans ennemis et jeu), 30 attaques | Partiel (visuel/timings non comparés) |
| Faisceaux/rayons/bras | `AlienBeamer.as`, `AlienBaseRay.as`, `AlieBaseTaker.as` | rayons (44 pas) et bras (`dragTarget`/`rSpeed`) alignés ; faisceaux : oscillation lente des émetteurs autour du cœur (période ~177–199 frames, proche des timelines), collision sur le faisceau visible (segment 290 px), premier module touché par impact avec recharge 36 frames (0,6 s) par faisceau et par cible (quatre faisceaux superposés testés) ; contrôles et captures | Partiel (faisceaux, visuel) |
| Ressources/grappin | `Module`/`Resource` | 12 contrôles | Partiel (conteneurs incertains) |
| Récompenses | `AwardRecord`, `winOkClick` | 3 contrôles récompenses, 8 victoire | Partiel (choix non cliqué manuellement) |
| Victoire | cœur détruit et phase `WON` | audit par projectile sur 128 niveaux | Conforme (condition) / Partiel (parcours) |
| Défaite | plus de cabine vivante | 7 contrôles | Conforme |

Total : **15 suites**, **4 422 contrôles** (dont 1036 jeu, 801 ennemis, 541
écran, 320 progression, 271 retour des cristaux, 133 parcours utilisateur,
123 carte, 114 audio, 64 reprise de récompense, 51 modules), plus **1 408
contrôles d'audit de niveau**. Aucun échec dans les rapports du
18 décembre 2026.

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
  (grappin relevé de 3 à 20), avec les plafonds de récompense 3 pour `57`,
  2 pour `55`, 1 pour `56`. Les statistiques 11–20 sont calculées par le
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
