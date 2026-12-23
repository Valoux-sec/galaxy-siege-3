# Galaxy Siege 2 — décompilation complète et inventaire des fonctionnalités

> **Jeu** : Galaxy Siege 2 (MyPlayYard), APK Android AIR/AS3, version 1.2.25
> **Package** : `air.air.galaxysiege2.myplayyard.com`
> **APK source** : `apk2-work/source/galaxy-siege-2-1.2.25.apk` — 19 346 798 octets
> **SHA-256** : `c173f1d1b35841821b5dc1fbb2c7ed4c40c2ae12fe8b146084b82010535c64e0`
> **Décompilation** : `apk2-work/` (FFDec + apktool + jadx)
>
> Un autre APK Android avait été ajouté puis retiré du dépôt sous le nom `galaxy-siege-2.apk` ; l'APK AIR utilisé ici est bien celui archivé ci-dessus.

Ce document décrit uniquement Galaxy Siege 2. Le remake Godot Galaxy Siege 3 vit dans le reste du dépôt et n'est pas concerné.

---

## 1. Ce qui a été décompilé

| Sortie | Contenu | Taille |
|---|---|---|
| `apk2-work/apk/` | APK dézippé ; `assets/Executorandroid.swf` (7 558 040 octets) | — |
| `apk2-work/extract/data/` | Données AIR : textes, classes, objets, scènes, sons, polices, `symbolClass` | — |
| `apk2-work/decompiled/` | 489 scripts ActionScript 3 + images, shapes, sprites, sons | 20 Mo |
| `apk2-work/apktool/` | Manifeste Android, ressources, smali | 101 Mo |
| `apk2-work/jadx/` | 3 633 fichiers `.java` (code Java de l'enveloppe AIR et des extensions) | 56 Mo |

**Assets extraits** : 617 PNG, 503 SVG, 58 MP3, 1 JPG.
**Données de jeu** : 11 scènes, 132 objets, 83 classes, 860 clés de texte (anglais + russe), 58 sons.

Les données sont réparties dans les fichiers `binaryData` du SWF :

- `1073_text_txt.bin` — tous les libellés
- `1074_classes_xml…bin` — registre des classes
- `1076_objects_xml…bin` — module/vaisseau/ennemis/boss (stats, prix, animations)
- `1078_scenes_xml…bin` — écrans, boutons, planètes, achievements
- `1080_sounds_xml.bin` — noms des musiques et effets

---

## 2. Architecture technique

- **Runtime** : Adobe AIR (Android), contenu initial `Executorandroid.swf`, orientation paysage, plein écran, rotation automatique.
- **Langage** : ActionScript 3, moteur maison : `MStage`, `MScene`, `MSprite`, `MMovieClip`, `MButton`, `MTextField`, `MSlice9`, `MJoystick`, `SoftwareR`, `TextureCreator`.
- **Rendu** : les formes vectorielles du SWF sont converties en textures (`SoftwareR` / `TextureCreator`) puis affichées par un moteur de scène interne — approche classique pour tenir 60 fps sur les Android de 2014.
- **Jeu piloté par les données** : scènes, objets, prix, stats et niveaux sont décrits en XML dans le SWF ; le code ne fait que les instancier (`Lib.loadScene`, `Lib.loadObject`).
- **Extensions natives** (smali/jadx uniquement) : AdMob, Google Play Billing (`AndroidIAB`), Google Play Games, Google Analytics.
- **Écran de jeu** : coordonnées conçues autour d'environ 1280 × 800 (paysage 16:10), avec mise à l'échelle selon l'appareil.

---

## 3. Écrans et navigation

| Scène | Classe | Rôle |
|---|---|---|
| `mainMenu` | `MainMenu` | Menu principal, compteurs, achats, réglages |
| `hangar` | `Hangar` | Construction du vaisseau, stockage, lancement |
| `upgrades` | `Hangar` | **Scène héritée inutilisée** : copie ancienne du hangar, plus référencée |
| `mapScreen` | `MapScene` | Carte des planètes, description, bouton de vol |
| `level1` | `GameplayScene` | Scène de vol (template réutilisé pour les 10 planètes) |
| `shop` | `Shop` | Magasin à 3 onglets + zone de vente |
| `premiumShop` | `MScene` | Boutique de ressources (4 packs IAP) |
| `trophyRoom` | `TrophyRoom` | Vitrine des 10 achievements |
| `winroom` | `MScene` | Écran de fin après le boss final |
| `credits` | `MScene` | Générique |
| `mobilepage` | `MScene` | Page « autres jeux » / lien externe |

### Menu principal

- **Continuer / Nouvelle partie** (le bouton Continuer n'apparaît que si une partie existe).
- **Reset** de la progression (avec confirmation).
- **Classements** (Google Play Games), **Achievements** (trophy room).
- **Crédits**, **Plus de jeux**, **Facebook**, **Quitter**.
- **Boutons son** et **musique**.
- **Bannière Galaxy Siege 3** (`gs3btn`) affichée après certains succès (elle renvoie vers le jeu suivant).
- Boutons morts dans cette version : **walkthrough** (callback vide), **Facebook** (simple `trace`), **More games** supprimé à l'exécution. Le bouton d'achat Google Play est présent mais l'achat est géré par l'activité native.

### Hangar

- Grille de construction, module cabine, modules posés, stockage, compteurs fer/étoiles.
- Boutons **Shop**, **Map**, **vol**, son/musique, fermeture.
- Aides contextuelles : `PORTHELP1/2`, `LOCKHELP1/2`, `DRAGMODULES`, `DRAGSELL`, `CONTROLSHIP`, `FUELSYSTEM`.
- Les modules achetés arrivent dans le stockage puis se glissent sur le vaisseau.

### Carte

- Dix nœuds `level1`…`level10` reliés, verrouillés par `tag <= currentLevel`.
- Panneau de description : nom, longueur, fer, étoiles, boss, record de distance.
- Voyage animé du marqueur, bouton **Fly** ; `level10` est le **mode sans fin**.
- Une planète terminée change d'apparence et ne peut plus être rejouée ; la suivante se déverrouille.

### Magasin

Trois onglets, avec pastille d'alerte quand un achat est abordable :

| Onglet | Contenu |
|---|---|
| 1 — Armes | `mod_gun1..4`, `mod_laser1..3`, `mod_rocket1..4` |
| 2 — Équipement | `mod_fuel1..3`, `mod_taker1..3`, `mod_shield1..3` |
| 3 — Coque & spécial | `mod_cabin2..4`, `mod_repair`, `mod_dutycall`, `mod_nuke`, `mod_powerup`, `mod_resup`, et les trois modules premium |

- Achat en fer, déverrouillage en étoiles.
- **Vente** : glisser un module dans la zone « Drag module here » rembourse **50 %** du prix. Les modules premium ne sont pas vendables.
- Le magasin ne propose que le module de meilleure génération non encore débloqué ; les doublons sont autorisés pour les armes.
- Bouton **PREMIUM** vers `premiumShop`.

### Boutique premium

Quatre packs de ressources, achetés via Google Play Billing (`respack1..4`) :

| Produit | Fer | Étoiles |
|---|---|---|
| `respack1` | 500 | 50 |
| `respack2` | 1 000 | 100 |
| `respack3` | 2 500 | 250 |
| `respack4` | 5 000 | 500 |

Les prix monétaires sont définis dans la console Google Play, pas dans l'APK. Les modules `mod_magnet`, `mod_fuelReactor` et `mod_plasma1` sont également des achats intégrés.

---

## 4. Boucle de jeu

1. **Hangar** : construire/améliorer le vaisseau avec le fer, débloquer les modules avec les étoiles.
2. **Carte** : choisir la prochaine planète accessible.
3. **Vol** : survie verticale, tir automatique, collecte de fer et d'étoiles, boss en fin de niveau.
4. **Résultats** : butin, distance, capture de la planète ; retour au hangar ou à la carte.
5. **Progression** : la planète suivante se déverrouille ; les records et le butin restant sont sauvegardés par planète.

Aucune énergie, aucun temps de recharge, aucune limite de parties : la seule ressource consommée est le carburant pendant le vol.

---

## 5. Construction du vaisseau

- **Grille 5 × 9** cellules de 50 px, centrée sur l'écran du hangar.
- **Cabine obligatoire** : une seule cabine, elle définit le port (taille 1 à 4). Les cabines 2/3/4 s'achètent/débloquent (20/40/80 étoiles) et agrandissent l'empreinte constructible.
- Un module ne peut être posé que dans le port, sur une cellule libre.
- **Glisser-déposer** depuis le stockage vers la grille ; glisser vers la zone de vente pour revendre.
- **Décors** (ailes, antennes, réacteurs) générés automatiquement autour de la coque selon la forme.
- **Stockage** illimité en apparence, listé dans le hangar et le magasin.
- **Conteneurs** : un conteneur ramassé en vol s'ajoute au hangar ; l'ouvrir donne un module inconnu (`mod_unk1/2/3`, stats de canon améliorées, revendable 50/100/200 fer).
- **Départ** : la cabine et au moins un module de carburant sont nécessaires ; le vaisseau est ensuite assemblé en jeu (`ship.load()`), les modules deviennent des unités physiques avec points de vie.
- **Perte en vol** : un module détruit disparaît et **le carburant qu'il fournissait est perdu** ; la destruction de la cabine met fin au vol (évacuation).

---

## 6. Modules et statistiques

### Armes (achat en fer, déverrouillage en étoiles)

| Module | Fer | Étoiles | PV | Dégâts | Cadence | Portée | Comportement |
|---|---|---|---|---|---|---|---|
| `mod_gun1` | 8 | — | 6 | 1 | 1 | 140 | cible la plus proche |
| `mod_gun2` | 16 | 8 | 12 | 1 | 2 | 160 | cible la plus proche |
| `mod_gun3` | 35 | 17 | 24 | 1 | 3 | 180 | cible la plus proche |
| `mod_gun4` | 70 | 35 | 42 | 2 | 4 | 200 | cible la plus proche |
| `mod_laser1` | 15 | 7 | 6 | 1 | 1 | 240 | cible la plus faible |
| `mod_laser2` | 30 | 15 | 12 | 1 | 2 | 270 | cible la plus faible |
| `mod_laser3` | 48 | 24 | 34 | 1 | 3 | 300 | cible la plus faible |
| `mod_rocket1` | 24 | 12 | 6 | 6 | 1 | 195 | cible la plus grosse, roquette lente |
| `mod_rocket2` | 36 | 18 | 12 | 6 | 2 | 215 | cible la plus grosse |
| `mod_rocket3` | 60 | 30 | 20 | 16 | 1 | 235 | cible la plus grosse |
| `mod_rocket4` | 120 | 60 | 25 | 16 | 2 | 255 | cible la plus grosse |

### Équipement

| Module | Fer | Étoiles | PV | Effet |
|---|---|---|---|---|
| `mod_fuel1` | 10 | — | 4 | +10 carburant max |
| `mod_fuel2` | 20 | 10 | 8 | +20 carburant max |
| `mod_fuel3` | 40 | 20 | 16 | +40 carburant max |
| `mod_shield1` | 12 | 6 | 30 | bouclier qui encaisse les tirs (rayon 40) |
| `mod_shield2` | 30 | 15 | 70 | bouclier renforcé (rayon 60) |
| `mod_shield3` | 80 | 40 | 120 | grand bouclier (rayon 100) |
| `mod_taker1` | 12 | — | 4 | drone de collecte, capacité 10, portée 120 |
| `mod_taker2` | 28 | 14 | 8 | capacité 15, portée 180 |
| `mod_taker3` | 48 | 24 | 14 | capacité 25, portée 220 |

### Coque et modules spéciaux

| Module | Fer | Étoiles | PV | Effet |
|---|---|---|---|---|
| `mod_cabin1` | — | — | 12 | cabine de départ, port 1 |
| `mod_cabin2` | — | 20 | 22 | port 2 |
| `mod_cabin3` | — | 40 | 38 | port 3 |
| `mod_cabin4` | — | 80 | 60 | port 4 (plus grand vaisseau) |
| `mod_resup` | 40 | 20 | 12 | +10 % de chances de drop de ressources |
| `mod_repair` | 80 | 40 | 15 | bouton unique : vague de réparation de tous les modules |
| `mod_dutycall` | 60 | — | 15 | bouton unique : 4 chasseurs alliés en renfort |
| `mod_nuke` | 150 | 75 | 15 | bouton unique : dégâts 16 à tous les ennemis + forte projection |
| `mod_powerup` | 90 | 45 | 10 | réduit de 25 % le délai de tir de toutes les armes tant qu'il vit |

### Modules premium / conteneurs

| Module | Origine | PV | Effet |
|---|---|---|---|
| `mod_plasma1` | IAP | 140 | plasma, dégâts 10, cadence 10, portée 360 |
| `mod_fuelReactor` | IAP | 90 | +240 carburant, carburant infini |
| `mod_magnet` | IAP | 1 000 | aspire toutes les ressources, capacité 400, portée 177 |
| `mod_unk1` | conteneur | 15 | canon, dégâts 1, portée 250, revendu 50 |
| `mod_unk2` | conteneur | 30 | canon, dégâts 1, portée 280, revendu 100 |
| `mod_unk3` | conteneur | 45 | canon, dégâts 1, portée 310, revendu 200 |

### Amélioration par publicité

Chaque module peut afficher une icône vidéo dans le hangar. Regarder une **pub récompensée** améliore le module pour la session (`Module.upgradedByVide`, `Module.applyUpgrade`) : dégâts portés à 2 et icône masquée. Les modules premium sont exclus de la revente.

---

## 7. Combat et ressources

- **Vol vertical automatique** : le vaisseau avance, le joueur le déplace horizontalement (glisser) ; les armes tirent seules.
- **Ciblage** : canon → ennemi le plus proche ; laser → ennemi avec le moins de PV ; roquette → ennemi avec le plus de PV/la plus grosse bounding box.
- **Carburant** : jauge = somme des réservoirs ; consommation continue ; à zéro, popup d'évacuation et fin du vol. Les bidons `res_fuel` (+5) parsèment les niveaux. Le réacteur premium maintient la jauge.
- **Dégâts** : chaque module a ses PV ; les projectiles ennemis touchent le premier module rencontré. Un module détruit libère son carburant et peut emporter des armes.
- **Boucliers** : les modules `Shield` absorbent les tirs, avec animation d'impact orientée ; ils ont leurs propres PV et ne tirent pas.
- **Ressources** : fer et étoiles flottent en vol. Les `Taker` envoient des drones les récupérer (capacité limitée, retour au vaisseau) ; le `MagnetTaket` premium attire tout dans un grand rayon. Les ressources perdues à la destruction d'un drone sont perdues.
- **Drops** : `ResourcesUp` augmente la fréquence des ressources ; les conteneurs (`res_cont`) donnent un module inconnu.
- **Armes à munitions infinies**, aucune surchauffe ; le seul limiteur est la cadence et la portée.
- **Effets** : explosions, ondes électro (transition de niveau, réparation), téléportation, textes flottants, screen shake, sang/étincelles.

---

## 8. Ennemis

13 variantes, réparties en trois familles et quatre types lourds :

| Objet | Classe | PV | Dégâts | Danger | Taille |
|---|---|---|---|---|---|
| `enmr_1_1` | `Enemy` | 1 | 1 | 1 | 11 |
| `enmr_1_2` | `Enemy` | 2 | 2 | 4 | 14 |
| `enmr_1_3` | `Enemy` | 4 | 4 | 7 | 16 |
| `enmr_2_1` | `EnemyBeam` | 2 | 1 | 3 | 14 |
| `enmr_2_2` | `EnemyBeam` | 4 | 1 | 5 | 17 |
| `enmr_2_3` | `EnemyBeam` | 6 | 2 | 6 | 19 |
| `enmr_3_1` | `EnemyShoot` | 1 | 1 | 3 | 22 |
| `enmr_3_2` | `EnemyShoot` | 2 | 1 | 4 | 22 |
| `enmr_3_3` | `EnemyShoot` | 4 | 1 | 6 | 29 |
| `enmr_b1` | `EnemyShoot` | 26 | — | 18 | 48 |
| `enmr_b2` | `EnemyShoot` | 36 | — | 22 | 63 |
| `enmr_b3` | `EnemyShoot` | 29 | — | 40 | 48 |
| `enmr_b4` | `EnemyShoot` | 29 | — | 30 | 48 |

- Famille 1 : petits chasseurs qui foncent.
- Famille 2 : tireuses de rayons continus.
- Famille 3 : tireuses de projectiles.
- `b1`…`b4` : gros tireurs, très dangereux, réservés aux planètes avancées.

**Génération des vagues** (`MapGeneretor`) : le budget `g_enemyHPCount` de la planète est réparti en trois paquets (30 %, 25 %, 60 % du budget), placés respectivement vers 30 %, 60 % et sur toute la longueur ; les ennemis sont tirés au sort avec un biais vers les petites unités, en évitant de dépasser le budget local. Les grappes de fer/étoiles sont placées à des distances garanties (au moins une grappe accessible avant la fin), un conteneur par planète à boss, un bidon de carburant tous les ~700 unités.

---

## 9. Boss

Neuf boss, un par planète (la planète 10 réutilise `boss_9` en mode sans fin).

| Boss | PV | Taille | Planète |
|---|---|---|---|
| `boss_1` | 50 | 58 | 1 |
| `boss_2` | 140 | 104 | 2 |
| `boss_3` | 220 | 38 | 3 |
| `boss_4` | 380 | 22 | 4 |
| `boss_5` | 510 | 49 | 5 |
| `boss_6` | 500 | 40 | 6 |
| `boss_7` | 1 000 | 54 | 7 |
| `boss_8` | 1 000 | 49 | 8 |
| `boss_9` | 1 400 | 55 | 9 et 10 |

**Comportements** (composants réutilisables) :

- `BossGun` : canons à balles, roquettes ou invocations d'ennemis.
- `BossMele` : contact/corps à corps, dégâts de collision.
- `BossRay` : rayons balayant l'écran.
- `BossDetail`, `Eye` : parties destructibles/animées (l'œil clignote et réagit aux dégâts).
- `PassiveFlyOut` : morceaux qui se détachent et s'envolent à la mort du boss.
- `SubBoss` : boss secondaire invoqué, repoussé par le vaisseau.

**Barre de vie dédiée** (`BossHPBar`) : sprite `boss_hpbar` en haut de l'écran, mise à l'échelle selon les PV, teinte qui évolue, masquée à la mort. Musique de boss dédiée (`Mus_boss`, intros `Mus_boss_i1/i2`).

**Récompenses** : butin de fer/étoiles de la planète divisé par deux (toutes les planètes ont un boss) plus ce qui a été ramassé en vol ; achievements `KILLBOSS1/3/5`, accès au niveau suivant.

---

## 10. Planètes et progression

| Niveau | Longueur | Budget PV ennemis | Fer | Étoiles | Boss | Ennemis |
|---|---|---|---|---|---|---|
| `level1` | 1 300 | 30 | 50 | 15 | `boss_1` | 1_1 |
| `level2` | 1 550 | 200 | 80 | 20 | `boss_2` | 1_1, 2_1 |
| `level3` | 2 200 | 450 | 120 | 25 | `boss_3` | 1_1, 1_2, 3_1, 2_1 |
| `level4` | 3 000 | 650 | 190 | 40 | `boss_4` | 1_1, 2_1, b1 |
| `level5` | 2 700 | 720 | 260 | 30 | `boss_5` | 1_1, 2_1, b2 |
| `level6` | 3 000 | 1 300 | 350 | 30 | `boss_6` | 1_1, 2_1, b3 |
| `level7` | 3 100 | 2 000 | 520 | 40 | `boss_7` | b1, b3, 1_1, 3_3, 2_2 |
| `level8` | 3 500 | 3 000 | 450 | 30 | `boss_8` | toutes les variantes légères |
| `level9` | 4 000 | 6 000 | 550 | 40 | `boss_9` | toutes + b1…b4 |
| `level10` | 4 000 | 6 000 | 1 100 | 40 | `boss_9` | toutes + b1…b4 |

- **Déverrouillage** : terminer la planète précédente (`MapScene.win` écrit `true` et incrémente `currentLevel`).
- **Fin de partie** : après `boss_9` (planète 9), transition vers `winroom`, achievement `WINNER`, bannière GS3.
- **Mode sans fin** : `level10` (`tag 9`, `Hangar.unlimMode`) — pas de fin, distance affichée en continu, score envoyé au classement Google Play ; la difficulté et les spawns continuent indéfiniment.
- **Records par planète** : `lsmd` (distance de la dernière grappe d'étoiles), `limd` (fer), `li` (fer restant), `ls` (étoiles), `lmaxd` (distance max), `conttaked` (conteneur pris).
- **Résultats** (`ResultsPanel`) : récompense = `g_iron / 2` et `g_stars / 2` (les planètes ont toutes un boss) **plus** le fer et les étoiles ramassés en vol ; la planète est capturée, puis les compteurs s'animent. En mode sans fin, l'écran affiche uniquement la distance en mètres et envoie le score au classement.

---

## 11. Économie et monétisation

### Devises

- **Fer** : monnaie d'achat des modules, gagnée en vol (et via les packs IAP).
- **Étoiles** (appelées « cristaux » dans les achievements) : déverrouillent les modules et les cabines, gagnées en vol et via les packs.

### Prix

- Armes : 8 à 120 fer, déverrouillage 6 à 60 étoiles.
- Équipement : 10 à 80 fer, déverrouillage 6 à 40 étoiles.
- Cabines : 20/40/80 étoiles, sans fer.
- Modules spéciaux : 40 à 150 fer, déverrouillage 20 à 75 étoiles.
- Revente : **50 %** du prix d'achat.

### Achats intégrés

- `respack1..4` : 500/1 000/2 500/5 000 fer + 50/100/250/500 étoiles.
- `mod_plasma1`, `mod_fuelReactor`, `mod_magnet` : modules premium.
- Restauration des achats (`restorePurchases`) au cas où le joueur change d'appareil.
- Chaque achat réussi désactive définitivement les publicités (`AdMobManager.disableAdsPermanently`).

### Publicité

- **Interstitiel AdMob** au lancement (unité `ca-app-pub-5021573984633461/7764381713`).
- **Vidéo récompensée** : amélioration d'un module (dégâts doublés).
- **RateBox** : demande de notation après plusieurs sessions.

### Autres

- Google Analytics : `UA-53660373-1` / `UA-53660373-2`, événements `GameLaunched`, `purchase`, `Exit`.
- Suivi des tentatives par niveau (`TRYNUM<n>`) pour l'achievement `RAM`.

---

## 12. Achievements et classements

10 achievements, avec identifiants Google Play Games :

| Achievement | Condition | Récompense/titre |
|---|---|---|
| `IRON500` | collecter 500 cristaux | BEE |
| `IRON1000` | collecter 1 000 cristaux | BOWL OF ABUNDANCE |
| `KILL200` | tuer 200 ennemis | FRIED SPIDERS |
| `KILLBOSS1` | tuer le premier boss | CANDY |
| `KILLBOSS3` | tuer le troisième boss | NECKLACE FANG |
| `KILLBOSS5` | tuer le cinquième boss | GOLDENEYE |
| `MAXSHIP` | construire le plus grand vaisseau | FLYING COW |
| `RAM` | terminer un niveau en plus de 10 tentatives | PERSISTENT |
| `TEAPOT` | faire trois sorties | KETTLE |
| `WINNER` | terminer le jeu | LORD OF THE GALAXY |

- Les achievements sont stockés en `A_<nom>` (validé) et `AC_<nom>` (compteur) dans les préférences permanentes, affichés dans `trophyRoom` avec animation d'étoiles et notification.
- **Classement** : distance en mode sans fin, envoyée à Google Play Games (`HiscoreManager`, leaderboard `CgkIg8X2wqsaEAIQAA`).
- App ID Google Play Games : `7558661203`.

---

## 13. Audio

58 entrées : 13 musiques et 45 effets.

**Musiques** : menu principal (+ intro), hangar, carte, magasin, gameplay (3 variantes), boss (2 intros + boucle), victoire, fin.

**Effets principaux** : clic, survol, alerte, achèvement, pièces, décollage, téléportation, pose de module, erreur de pose, déverrouillage, tirs (3 canons, lasers 1/2, roquettes 1/2), explosions (petites/moyennes/grosses), boss (rire, apparition, dégâts, mort), vague de soin, bouclier (3 impacts), ramassage, bombe nucléaire, appel de renforts, rayons.

- Volume musique/effets réglable et persisté (`SoundVols`), boutons dédiés dans chaque scène.
- La musique s'arrête/reprend lors du passage en arrière-plan (`Music.deactivate/activate`).

---

## 14. Sauvegarde

- **SharedObject AIR** nommé `galaxysiege2` (`Settings.init`), stocké dans les données de l'application Android.
- Clés principales :

| Clé | Contenu |
|---|---|
| `currentLevel`, `currentPlanet` | progression |
| `iron`, `stars` | devises |
| `portSize` | taille du port débloquée |
| `shipModules`, `storedModules` | modules du vaisseau et du stockage |
| `containers` | conteneurs en attente |
| `SEED` | graine de génération des niveaux |
| `TRYNUM<n>` | tentatives par niveau |
| `LAUNCHHELPNEED`, `CTRLHELPNEED` | aides déjà affichées |
| `<planète>lsmd/limd/li/ls/lmaxd/conttaked` | progression et records par planète |
| `<planète>` | planète terminée (booléen) |
| `A_<achievement>`, `AC_<achievement>` | achievements |
| `BUYED_<produit>` | achats intégrés |

- Pas de sauvegarde cloud : la progression reste locale à l'appareil.
- `Settings.clearAll()` remet tout à zéro (nouvelle partie).

---

## 15. Contrôles, interface et réglages

- **Tactile uniquement** : glisser le vaisseau horizontalement, les armes tirent automatiquement.
- Boutons d'action pour les modules spéciaux (bombe, réparation, renforts), affichés à côté du module.
- Interface plein écran, orientation paysage, rotation automatique, thème sombre spatial.
- Compteurs fer/étoiles visibles dans le hangar, le magasin et en vol.
- Aides visuelles : main/curseur de glissement, flèches de port, messages contextuels, popup d'évacuation quand le carburant est vide.
- Réglages : musique on/off, effets on/off, reset de la progression, crédits, liens externes.

---

## 16. Points morts et finitions

- `upgrades` : scène copiée du hangar, jamais utilisée.
- `walkg` / walkthrough : callback vide, ne fait rien.
- `moregamesBtn` : supprimé au chargement du menu.
- `facebookBtn` : simple `trace`, aucun appel réseau.
- Localisation : anglais et russe complets ; les deux autres emplacements de langue sont des `!!` (non traduits).
- Beaucoup de classes d'objets portent des noms générés (`symbol752`, `Enm_red_3_3`) — les assets ont été aplatis à l'export.
- Le code AS3 est lisible (non obfusqué), seules les données et les animations sont sérialisées.

---

## 17. Reproduire la décompilation

```bash
# 1. Dézipper l'APK
unzip -o apk2-work/source/galaxy-siege-2-1.2.25.apk -d apk2-work/apk

# 2. Décompiler le SWF (scripts + assets)
JAVA_HOME=/tmp/jre /tmp/jre/bin/java -jar tools/ffdec/ffdec.jar \
  -export script,image,shape,sprite,sound \
  apk2-work/decompiled apk2-work/apk/assets/Executorandroid.swf

# 3. Extraire les données AIR (textes, scènes, objets, sons)
JAVA_HOME=/tmp/jre /tmp/jre/bin/java -jar tools/ffdec/ffdec.jar \
  -export binaryData,symbolClass,font \
  apk2-work/extract/data apk2-work/apk/assets/Executorandroid.swf

# 4. Décompiler l'enveloppe Android
JAVA_HOME=/tmp/jre /tmp/jre/bin/java -jar tools/apktool.jar d \
  -f apk2-work/source/galaxy-siege-2-1.2.25.apk -o apk2-work/apktool

# 5. Décompiler le Java (jadx)
JAVA_HOME=/tmp/jre bash tools/jadx/bin/jadx \
  -d apk2-work/jadx apk2-work/source/galaxy-siege-2-1.2.25.apk
```

Le JRE 17 utilisé était installé dans `/tmp/jre` (Temurin) ; il n'est pas versionné. L'APK source, `apk2-work/` et `tools/apktool.jar` sont des copies locales non suivies par Git (depuis le 22 décembre 2026, apktool depuis le 23 décembre 2026) ; `build/` reste ignoré.

---

## 18. Limites de la décompilation

- Les extensions natives (AdMob, Google Play Billing, Google Play Games, Analytics) ne sont disponibles qu'en **smali/Java** ; leur code source d'origine n'est pas dans l'APK.
- Les ressources vectorielles ont été exportées en PNG/SVG ; certaines animations sont des suites d'images dans des `MMovieClip` et ne se relisent pas comme un fichier source unique.
- Les prix des achats intégrés et les identifiants de produits sont côté Google Play : l'APK ne contient que les identifiants (`respack1..4`, `mod_plasma1`, etc.).
- Aucune logique serveur : le jeu est entièrement hors ligne, la sauvegarde est locale.
- Les données XML des scènes contiennent des `&` non échappés ; il faut les neutraliser avant de les parser avec un parseur XML strict.

---

## 19. Synthèse

Galaxy Siege 2 est un **shoot'em up vertical mobile** centré sur la construction d'un vaisseau modulaire :

- **Construction libre** sur grille avec cabine et port évolutif (4 tailles).
- **35 modules** : 11 armes, 9 modules d'équipement, 4 cabines, 5 modules spéciaux, 3 modules premium et 3 modules de conteneur.
- **10 planètes**, 9 boss, un mode sans fin avec classement.
- **Boucle économique** fer/étoiles, magasin à 3 onglets, revente à 50 %, conteneurs.
- **Monétisation** : packs de ressources, modules premium, pub interstitielle et récompensée.
- **10 achievements**, sauvegarde locale, audio complet (13 musiques, 45 effets).
- **Durée de vie** : environ 2 à 4 heures pour finir la campagne, prolongée par le mode sans fin et la construction du vaisseau maximal.
