# Rapport de comparaison du gameplay

Version **0.10.0-step10**. Les références sont les classes AS3 décompilées et
les données extraites ; les résultats sont ceux de `--verify-game`,
`--verify-enemies`, `--verify-progress`, `--verify-screens` et
`--audit-levels`.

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
| Aliens trois tailles | `Alien.as`, `AlienSettings.as` | 894 contrôles ennemis | Partiel (timings non comparés) |
| Espion | `AlienSpy.as` | 11 contrôles | Conforme (règles) |
| Vagues et plafond | `Wave.as`, `Galaxy.generate` | 16 contrôles, 128 configurations | Conforme (configuration) |
| Base-boss | `AlienBaseGenerator.as`, `AlienHeart.as` | 36 contrôles boss, 30 attaques | Partiel (visuel/trajectoires) |
| Faisceaux/rayons/bras | classes AS3 de la base | contrôles et captures | Partiel (trajectoires approximées) |
| Ressources/grappin | `Module`/`Resource` | 12 contrôles | Partiel (conteneurs incertains) |
| Récompenses | `AwardRecord`, `winOkClick` | 3 contrôles récompenses, 8 victoire | Partiel (choix non cliqué manuellement) |
| Victoire | cœur détruit et phase `WON` | audit par projectile sur 128 niveaux | Conforme (condition) / Partiel (parcours) |
| Défaite | plus de cabine vivante | 7 contrôles | Conforme |

Total : **480 contrôles jeu**, **894 contrôles ennemis**, **267 contrôles
progression**, **32 contrôles écran**, **1 408 contrôles d'audit de niveau**.
Aucun échec dans les suites finales (2 639 vérifications logiques au total,
instantané de la version auditée).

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
Le vaisseau est toutefois téléporté par l'outil et aucun ennemi n'est combattu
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
- **Boss** : les intérieurs, certaines frames et les trajectoires de faisceaux
  sont approximés ; les phases et dégâts sont testés.
- **Effets** : le `GlowFilter` original est approximé par un shader.
- **Vagues** : la composition et les compteurs sont vérifiés ; la difficulté
  réelle et les timings ne sont pas comparés à une vidéo.
- **Modules** : les armes 10/15/30 proposent les niveaux 1–20 ; les
  statistiques 11–20 sont calculées, pas observées. Les autres types restent
  aux niveaux 1–10 (ou à leur plafond de récompense).
- **Premium/IAP** : les cartes premium sont visibles mais non achetables.
- **Écrans de fin** : `winroom` applique désormais le reset final à l'affichage
  et le persiste ; le retour ouvre le hangar au lieu de fermer les scènes.
- **Navigation carte** : déplacement par pas d'une colonne, pas le scroll
  continu du `scrollLayer` original.

## 5. Ce qui n'est pas prouvé

Une session de combat humaine complète, les trajectoires exactes des boss,
l'équilibrage, les timings d'animation et la difficulté des 128 niveaux ne
sont pas prouvés. Le rapport de comparaison des ennemis indique déjà
`comparableToGameplayVideo = false` : aucune vidéo originale de gameplay n'a
été fournie. Ces points sont classés **non vérifiables** ou **partiels**, pas
conformes.
