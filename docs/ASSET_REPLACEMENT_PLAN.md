# Galaxy Siege: Reborn — Plan de remplacement des assets commerciaux

Date : 21 décembre 2026. Mise à jour : 22 décembre 2026. Complément de `ASSET_LICENSE_AUDIT.md`.
Objectif : remplacer les ressources héritées de `assets/` (sprites, police bitmap) et les `Data/` dérivés par des créations originales ou sous licence établie, sans casser le jeu. État au 22 décembre 2026 : sur 1 193 fichiers dans `assets/`, il reste 894 fichiers hérités de GS3 (472 PNG décompilés, 368 PNG HD, 53 PNG de boutons HD + `hd_buttons/manifest.json`) et 13 JSON `Data/` dérivés.

## 1. État actuel

### Déjà conforme (aucune action)

| Catégorie | Fichiers | Licence | Emplacement |
| --- | --- | --- | --- |
| VFX Free Pack dérivés | 6 | CC0 1.0 | `assets/sprites/vfx/` |
| Police Days One | 1 | OFL 1.1 | `assets/fonts/DaysOne-Regular.ttf` |
| Icône Reborn | 5 | Originale (IA) | `assets/icons/` |
| Planètes de carte/fiche | 7 | Originale (IA) | `assets/sprites/hd/DefineSprite_568_Pic_mapStar/` |
| Planètes de fond | 3 | Originale (IA) | `docs/art-sources/space_p1..p3.jpg` |
| Kits tourelles 60/61/62 | ~30 | Originale (IA Gemini + `tools/build_turret_kit.py`, 20 décembre 2026) | `assets/sprites/railgun_*.png`, `scatter_*.png`, `tesla_*.png` |
| Coque alien, module détruit, cabine | 3 | Originale (art fourni, hors APK) | `basealien.png`, `dead.png`, `cockpit.png` |
| Châssis de modules | 9 | Originale (`tools/build_module_bases.py`, 18 décembre 2026) | `baseniveau2.png` à `baseniveau10.png` |
| Boucliers et protoboucliers | 20 | Originale (art fourni) | `shield1..10.png`, `protoshield1..10.png` |
| Réservoirs | 10 | Originale (art fourni) | `fuellevel1..10.png` (`fuelreserve.png`, non référencé, retiré le 22 décembre 2026) |
| Pince, fil, drones et flamme GRABBER | 6 | Originale (art fourni + drones HD) | `grabberferme.png`, `grabberouvert.png`, `filgrabber.png`, `grabber2.png`, `grabber3.png`, `grabber_flamme.png` |
| Aimants 4-10 | 7 | Originale (art fourni) | `magnet4.png` à `magnet10.png` |
| Kit lance-roquettes | 41 | Originale (`tools/build_rocket_launcher_kit.py`, 21 décembre 2026) | `roquette_base.png`, `roquette_base2..20.png`, `roquette_niveau1..20.png`, `roquette_flamme.png` |
| Audio (65 MP3) | 65 | CC0 (Kenney, OpenGameArt) | `assets/audio/` (Phase 1, 21 décembre 2026) |
| Sprites Phase 2 (IA) | 3 | Originale (IA, 21 décembre 2026) | `base.png`, `backgroundhangar.png`, `fonddujeu.png` |
| Sprites Phase 2 (procédural) | 33 | Originale (`tools/build_original_sprites.py`) | 3 ennemis, 10 nébuleuses, 20 tourelles (22 décembre 2026) |
| Atlas de police bitmap (texture 16) | 1 | Originale (Days One OFL 1.1, `tools/build_original_font_atlas.py`, 22 décembre 2026) | `assets/sprites/decompiled/DefineSprite_181_Font_clip_title/1.png` |
| Sprites top-level non référencés | 0 | Retirés | 37 fichiers supprimés (+ 326 `.import`), voir `docs/UNREFERENCED_TOP_LEVEL_SPRITES.md` |
| 172_Days.ttf | 0 | Retiré | — |
| loading.ogv | 0 | Retiré | — |

### Non conforme (à remplacer)

| Catégorie | Fichiers | Source | Priorité |
| --- | --- | --- | --- |
| Audio (MP3) | 0 | Remplacés (65 CC0) | — |
| Sprites top-level restants | 0 | Tous originaux ou art fourni (141 PNG) | — |
| Sprites décompilés | 472 PNG hérités (+ 1 atlas Days One original) | GS3 (FFDec) | Moyenne (rendu de scènes) |
| Sprites HD | 368 PNG hérités (+ 7 planètes IA, 2 fonds WebP IA) | GS3 (FFDec upscaled) | Moyenne (rendu HD) |
| Boutons HD | 53 PNG hérités (+ `hd_buttons/manifest.json`) | GS3 (FFDec upscaled) | Moyenne (UI) |
| Nébuleuses | 0 | Remplacées (10) | — |
| Police bitmap Walibi | 0 (remplacée par l'atlas Days One) | — | Fait le 22 décembre 2026 |
| Données `Data/` dérivées | 13 JSON | GS3 | Moyenne (reformulation) |

Total non conforme : **893 PNG hérités + 13 JSON `Data/` dérivés = 906 fichiers** (sur 1 193 fichiers dans `assets/`, 187,7 Mio : 226 originaux, 73 sous licence établie, 894 hérités). L'art fourni et les kits projet, déjà conformes, restent comptés dans le volume total mais ne demandent aucune action.

## 2. Stratégie de remplacement par catégorie

### 2.1 Audio (65 fichiers) — CC0 packs + AI

**Approche** : Remplacer tous les 65 MP3 par des sons sous licence CC0 ou CC-BY.

| Type de son | Quantité | Source recommandée | Stratégie |
| --- | --- | --- | --- |
| Musique (menu, hangar, carte, boutique, réglages, détails, niveaux, boss, victoire) | 18 | CC0 music packs (OpenGameArt, Kenney) | Télécharger des pistes CC0, renommer selon le catalogue `audio_catalog.gd` |
| Effets sonores (clics, tirs, explosions, impacts, pickups, modules) | 47 | CC0 SFX packs (Kenney, Freesound CC0) | Télécharger des SFX CC0, mapper selon les identifiants 1-65 |

**Étapes** :
1. Télécharger un pack CC0 de musique (ex. Kenney "Music" pack ou OpenGameArt "Space" music)
2. Télécharger un pack CC0 de SFX (ex. Kenney "Sci-Fi Sounds" ou Freesound CC0)
3. Mapper chaque son selon `AudioCatalog.USAGE` (65 entrées documentées)
4. Remplacer les fichiers dans `assets/audio/`
5. Mettre à jour `Data/sounds.json` si les noms de fichiers changent
6. Exécuter les tests audio (`--verify-audio`)

**Effort** : Moyen (1-2 jours). Les sons ne changent pas l'équilibrage.

### 2.2 Sprites top-level (~178 fichiers) — AI generation

**Approche** : Générer des sprites originaux avec l'IA (Freebuff/Gemini) dans le style spatial du jeu. Quand l'IA est indisponible (quota, service saturé) ou inadaptée (tuile sans raccord), `tools/build_original_sprites.py` produit des sprites originaux par calcul (champs de bruit périodiques pour les nébuleuses, formes polaires pour les ennemis, dessin vectoriel supersample pour les tourelles). Le script garde les noms, tailles et empreintes opaques d'origine ; il est reproductible avec ses graines fixes.

| Sprite | Quantité | Stratégie IA |
| --- | --- | --- |
| Vaisseau (base, niveaux 2-10) | 10 | Générer 10 variantes de châssis spatial, fond transparent |
| Coque alien | 1 | Générer une coque alien originale |
| Module détruit | 1 | Générer une animation de destruction |
| Cabine/cockpit | 1 | Générer un cockpit spatial |
| Roquettes (niveaux 1-20) | 20 | Générer 20 variantes de roquettes |
| Réservoirs (niveaux 1-10) | 10 | Générer 10 variantes de réservoirs |
| Boucliers (niveaux 1-10) | 10 | Générer 10 variantes de boucliers |
| Protoboucliers (niveaux 1-10) | 10 | Générer 10 variantes de protoboucliers |
| Pince grabber | 2 | Générer 2 variantes (ouverte/fermée) |
| Aimants (niveaux 4-10) | 7 | Générer 7 variantes d'aimants |
| Tourelles HD (riffle, laser, aliengun) | ~15 | Générer des tourelles spatiales |
| Nébuleuses | 10 | Générer 10 nébuleuses spatiales |
| Fonds (hangar, menu) | 2 | Générer des fonds spatiaux |
| Ennemis (small, medium, big) | 3 | Générer 3 types d'aliens |
| Effets (explosions, impacts) | ~8 | Générer des effets visuels |
| Neutrons/décor | ~50 | Générer des éléments de décor |

**Déjà conformes, hors périmètre (vérifié le 22 décembre 2026)** : la coque alien, le module détruit, la cabine, les roquettes et boîtiers (`roquette_*`), la flamme de roquette, les réservoirs, les boucliers et protoboucliers, la pince, le fil, les drones et la flamme GRABBER, les aimants 4-10 et les châssis `baseniveau2..10` sont des créations du projet (art fourni au projet ou outils `build_module_bases.py`, `build_rocket_launcher_kit.py`, `build_turret_kit.py`). Ils ne viennent pas de l'APK. Le lot « aimants 4-10, pince, drones, boîtiers et flamme de roquette » n'a donc pas été régénéré : l'écraser par des sprites procéduraux ferait perdre l'art HD existant sans gain juridique.

**Étapes** :
1. Identifier les sprites les plus visibles (vaisseau, ennemis, fonds)
2. Générer des sprites avec fond transparent (chroma key vert)
3. Remplacer les fichiers dans `assets/sprites/`
4. Vérifier que les tests de rendu (`--render-screens`, `--render-hangar`) passent
5. Ajuster les paramètres de dessin si nécessaire (tailles, pivots)

**Effort** : Élevé (3-5 jours). Nécessite de nombreux appels IA et des ajustements manuels.

#### 2.2.1 Déjà remplacés (22 décembre 2026)

- **IA (3)** : `base.png`, `backgroundhangar.png`, `fonddujeu.png`.
- **Procédural (33)** : `enemy_s.png`, `enemy_m.png`, `enemy_b.png` ; `nebula2.png`, `nebula3.png`, `nebula5.png` à `nebula9.png` ; `Nebula Blue.png`, `Nebula Red.png`, `Nebula Aqua-Pink.png` ; `riffle1.png` à `riffle5.png`, `newmodelelaserniveau1hd.png`, `laserniveau2.png` à `laserniveau5.png`, `laser6.png` à `laser10.png`, `aliengun1.png` à `aliengun5.png`.
- **Vérifié le 22 décembre 2026 (aucun nouveau tirage)** : les aimants 4-10, la pince (`grabberferme`, `grabberouvert`), le fil (`filgrabber`), les drones (`grabber2`, `grabber3`), leur flamme (`grabber_flamme`), les boîtiers et roquettes (`roquette_base*`, `roquette_niveau*`) et la flamme de roquette (`roquette_flamme`) sont déjà des créations originales du projet. Tous les sprites référencés par le hangar sont donc soit remplacés par la Phase 2, soit d'origine projet.
- **Contrôles** : gabarit des tourelles conservé (largeur visible 60 px, bouche ≈ 46 px, arrière ≈ -14 px, pivot centré ; `--verify-game` : 1 189 contrôles, 0 échec), tailles des ennemis et des nébuleuses inchangées, nébuleuses sans raccord visible (écart de bordure égal à l'écart interne), rapport de poids régénéré.

### 2.3 Sprites décompilés/HD (~1 700 fichiers) — Deux options

**Option A : Permission écrite** (recommandé, le plus rapide)

Obtenir une autorisation écrite de MyPlayYard pour utiliser les sprites extraits de Galaxy Siege 3 dans un projet non commercial. C'est la voie la plus rapide et la moins risquée.

**Option B : Reconstruction des scènes** (long, coûteux)

Reconstruire les scènes de jeu pour ne pas dépendre des sprites FFDec originaux. Cela implique :
- Réécrire le moteur de rendu de scènes (`scripts/viewer/scene_view.gd`)
- Remplacer les sprites décompilés par des sprites générés par IA
- Mettre à jour les données de scènes (`Data/scenes.json`)
- Mettre à jour les tests de rendu

**Recommandation** : Commencer par l'Option A (permission). Si refusée, passer à l'Option B.

### 2.4 Nébuleuses (10 fichiers) — AI generation

**Approche** : Générer 10 nébuleuses spatiales originales avec l'IA.

Les nébuleuses sont utilisées comme fond de jeu (tuilées en 3x3). Elles doivent être :
- Seamless (sans raccord visible)
- Colorées (bleu, rouge, violet, vert, etc.)
- Haute résolution (1024x1024 minimum)

**Effort** : Faible (1 jour). 10 appels IA.

### 2.5 Police bitmap (texture 16) — remplacée par Days One (fait)

**Fait le 22 décembre 2026.** L'ancien atlas `Font_clip_title` (police Walibi,
texte bitmap extrait de GS3) est remplacé par un atlas original de 153 glyphes
Days One (OFL 1.1), 1025 × 456, généré par `tools/build_original_font_atlas.py`.
`Data/fonts.json` déclare `DaysOne-Regular.ttf` (« Days One ») et
`Data/manifest.json` porte la nouvelle empreinte. `DefineSprite_16` (ancien
atlas non utilisé) est supprimé. Aucun pixel Walibi ne reste dans `assets/`.

Pour régénérer : `python tools/build_original_font_atlas.py`, puis
`--headless --import`.

## 3. Données JSON dérivées de Galaxy Siege 3

Les fichiers sous `Data/` (scenes.json, objects.json, sounds.json, fonts.json, manifest.json, etc.) sont dérivés de l'analyse de Galaxy Siege 3. Ils contiennent de l'expression protégée du jeu original : noms de symboles, structure de données, métadonnées extraites, paramètres de gameplay et références à des assets commerciaux. Ces fichiers doivent être revus ou reformulés, pas seulement les assets binaires.

### 3.1 Fichiers concernés

| Fichier | Contenu protégé | Risque |
| --- | --- | --- |
| `Data/scenes.json` | Structure de scènes, noms de symboles FFDec, positions et animations | Élevé |
| `Data/objects.json` | Catalogue d'objets, statistiques, références d'assets | Élevé |
| `Data/sounds.json` | Mapping des 65 sons, noms originaux, tailles | Moyen |
| `Data/fonts.json` | **Réécrit le 22 décembre 2026** : ne référence plus que la police Days One (OFL) et son atlas original ; ne figure plus dans `LEGACY_DATA` (13 fichiers restants) | Faible |
| `Data/manifest.json` | Liste des assets, chemins, métadonnées | Élevé |
| `Data/modules.json` | Données de modules, statistiques, équilibrage | Moyen |
| `Data/enemies.json` | Données d'ennemis, statistiques, comportements | Moyen |
| `Data/levels.json` | Données de niveaux, paramètres | Moyen |

### 3.2 Actions requises

1. **Audit de chaque fichier JSON** : identifier les données qui reproduisent l'expression protégée du jeu original (noms de symboles, structure, paramètres)
2. **Reformulation** : réécrire les données avec des noms génériques et une structure originale, sans copier les métadonnées extraites
3. **Vérification** : s'assurer que les tests de comptage (`check_counters.py`) et de rendu passent après reformulation
4. **Documentation** : mettre à jour `ASSET_LICENSE_AUDIT.md` pour noter le statut des fichiers Data/

### 3.3 Effort et risques

- **Effort** : 2-4 jours (audit + reformulation de tous les fichiers Data/)
- **Risque** : Élevé — les fichiers Data/ sont référencés par le code du jeu ; toute modification incorrecte peut casser le rendu ou l'équilibrage
- **Mitigation** : reformuler un fichier à la fois, tester après chaque modification, garder des sauvegardes

### 3.4 Ordre recommandé

1. Commencer par `Data/sounds.json` (déjà partiellement traité en Phase 1)
2. Puis `Data/fonts.json` (Phase 4)
3. Puis `Data/scenes.json` et `Data/objects.json` (Phase 5)
4. Enfin `Data/manifest.json`, `Data/modules.json`, `Data/enemies.json`, `Data/levels.json`

## 4. Plan par phases

### Phase 1 : Audio (priorité haute)
- **Effort** : 1-2 jours
- **Fichiers** : 65 MP3
- **Stratégie** : CC0 packs
- **Test** : `--verify-audio`, tests de scène
- **Risque** : Faible (les sons ne changent pas l'équilibrage)

### Phase 2 : Sprites top-level visibles (priorité haute)
- **Terminée pour le top-level** : 36 remplacés (3 IA + 33 procéduraux), 37 non référencés supprimés ; les 141 PNG top-level sont tous originaux ou d'art fourni
- **Effort** : 3-5 jours
- **Fichiers** : ~178 PNG
- **Stratégie** : AI generation
- **Test** : `--render-screens`, `--render-hangar`, `--render-game`
- **Risque** : Moyen (les tailles/pivots peuvent changer)

### Phase 3 : Nébuleuses et fonds (priorité moyenne)
- **Effort** : 1 jour
- **Fichiers** : ~12 PNG
- **Stratégie** : AI generation
- **Test** : `--render-game`, `--render-screens`
- **Risque** : Faible

### Phase 4 : Police bitmap (priorité basse) — terminée le 22 décembre 2026
- **Effort** : 0,5 jour
- **Fichiers** : 1 texture
- **Stratégie** : Days One (OFL 1.1), atlas généré par `tools/build_original_font_atlas.py`
- **Test** : `--verify-screens`, `--render-screens`
- **Risque** : Faible

### Phase 5 : Sprites décompilés/HD (priorité moyenne)
- **Effort** : 5-10 jours (si reconstruction) ou 1 jour (si permission)
- **Fichiers** : ~1 700 PNG
- **Stratégie** : Permission écrite (prioritaire) ou reconstruction
- **Test** : `--verify-screens`, `--render-screens`, `--render-all`
- **Risque** : Élevé (si reconstruction)

### Phase 6 : Nettoyage Git (priorité haute, après tout)
- **Effort** : 1 jour
- **Action** : Réécrire l'historique Git ou créer un dépôt propre
- **Test** : `check_export_hygiene.py`, `check_docs.py`
- **Risque** : Moyen (perte d'historique)

### Phase 7 : Reformulation des fichiers Data/ JSON (priorité haute)
- **Effort** : 2-4 jours
- **Fichiers** : 8 fichiers JSON (scenes, objects, sounds, fonts, manifest, modules, enemies, levels)
- **Stratégie** : Audit + reformulation avec noms génériques et structure originale
- **Test** : `check_counters.py`, `--verify-screens`, `--render-screens`, `--render-hangar`
- **Risque** : Élevé (les fichiers sont référencés par le code du jeu)

## 5. Ce qui peut être fait par IA

| Asset | Outil | Notes |
| --- | --- | --- |
| Vaisseau (base, niveaux) | generate_image | Fond transparent, style spatial |
| Ennemis (aliens) | generate_image | 3 types, fond transparent |
| Armes (tourelles) | generate_image | Vue de dessus, fond transparent |
| Effets (explosions, impacts) | generate_image | Fond transparent, style arcade |
| Fonds (hangar, menu) | generate_image | Plein écran, style spatial |
| Nébuleuses | generate_image | Seamless, colorées |
| Boutons (HD) | generate_image | Style spatial, fond transparent |
| Icônes (déjà fait) | generate_image | Déjà fait, conserver |

**Limitations de l'IA** :
- Difficile de générer des sprites avec des tailles exactes (ex. 52x50 px)
- Difficile de générer des sprites transparents (fond vert puis détourage)
- Difficile de générer des sprites cohérents entre eux (style uniforme)
- Nécessite des ajustements manuels (recadrage, redimensionnement)

## 6. Ce qui nécessite des packs CC0

| Asset | Pack recommandé | Licence |
| --- | --- | --- |
| Musique (18 pistes) | Kenney "Music" pack ou OpenGameArt | CC0 |
| SFX (47 sons) | Kenney "Sci-Fi Sounds" ou Freesound CC0 | CC0 |
| VFX (déjà fait) | VFX Free Pack (CodeManu) | CC0 |
| Police bitmap | Days One (déjà dans le projet) | OFL 1.1 |

## 7. Ce qui nécessite une permission écrite

| Asset | Ayant droit | Action |
| --- | --- | --- |
| Sprites décompilés (472 PNG) | MyPlayYard | Remplacer, ou demander autorisation écrite |
| Sprites HD (368 PNG) | MyPlayYard | Inclus dans la demande ci-dessus |
| Boutons HD (53 PNG + manifeste) | MyPlayYard | Inclus dans la demande ci-dessus |
| Données `Data/` dérivées (13 JSON) | MyPlayYard | Reformuler (étape 6) |
| Police Walibi | MyPlayYard | **Retirée le 22 décembre 2026** (atlas Days One OFL) |

**Modèle de demande** :
> Objet : Autorisation d'utilisation de ressources extraites de Galaxy Siege 3
>
> Je développe "Galaxy Siege: Reborn", un projet non commercial basé sur l'analyse de Galaxy Siege 3. Je souhaite utiliser les sprites et sons extraits de l'APK dans mon projet non commercial. Ce projet ne sera pas monétisé et ne sera pas distribué sur les stores sans votre autorisation.
>
> Pourriez-vous m'accorder une autorisation écrite pour utiliser ces ressources dans un contexte non commercial ?

## 8. Comment garder le jeu fonctionnel pendant la transition

### Principe : remplacement incrémental

1. **Ne jamais supprimer un asset avant d'avoir son remplaçant**
2. **Tester après chaque remplacement** (`--verify-screens`, `--render-hangar`)
3. **Garder les chemins identiques** (même nom de fichier) pour éviter de modifier le code
4. **Utiliser des placeholders** si un asset n'est pas encore remplacé

### Placeholders

Pour les assets non encore remplacés, utiliser des placeholders :
- **Sprites** : carré coloré avec le nom de l'asset
- **Audio** : silence (fichier MP3 vide)
- **Polices** : fallback sur Days One

### Tests de non-régression

Après chaque phase :
1. `python tools/check_docs.py` — vérification des documents
2. `python tools/check_counters.py` — vérification des compteurs
3. `python tools/check_export_hygiene.py` — vérification de l'hygiène d'export
4. `python tools/asset_weight_report.py` — régénération du rapport de poids
5. Tests de rendu : `--render-screens`, `--render-hangar`, `--render-game`
6. Tests audio : `--verify-audio`

## 9. Ordre d'exécution recommandé

1. **Phase 1 (Audio)** : Remplacer les 65 MP3 par des sons CC0
2. **Phase 2 (Sprites top-level)** : Générer les sprites les plus visibles
3. **Phase 3 (Nébuleuses)** : Générer les nébuleuses
4. **Phase 4 (Police bitmap)** : Terminée le 22 décembre 2026 (atlas Days One OFL, `tools/build_original_font_atlas.py`)
5. **Phase 5 (Sprites décompilés)** : Demander permission ou reconstruire
6. **Phase 6 (Nettoyage Git)** : Réécrire l'historique

## 10. Estimation totale

| Phase | Effort | Fichiers | Stratégie |
| --- | --- | --- | --- |
| 1. Audio | 1-2 jours | 65 | CC0 |
| 2. Sprites top-level | 3-5 jours | ~178 | IA |
| 3. Nébuleuses | 1 jour | ~12 | IA |
| 4. Police bitmap | fait | 1 | Atlas Days One OFL |
| 5. Sprites décompilés / HD / boutons | 1 jour (permission) ou 5-10 jours (reconstruction) | 893 PNG | Permission ou IA |
| 6. Nettoyage Git | 1 jour | — | — |
| 7. Fichiers Data/ JSON | 2-4 jours | 13 | Reformulation |
| **Total restant** | **4-11 jours (hors permission)** | **906 fichiers** | — |

Progression au 22 décembre 2026 : Phase 1 terminée (65 MP3 CC0) ; Phase 2 : 36 sprites remplacés (3 IA + 33 procéduraux), 10 nébuleuses et 20 tourelles référencées couvertes ; 37 sprites top-level non référencés supprimés et 210 dossiers décompilés jamais chargés (293 PNG) retirés ; Phase 4 terminée (atlas de police bitmap régénéré depuis Days One, OFL 1.1). **Il ne reste aucun sprite top-level hérité** : les 141 PNG top-level sont tous originaux ou d'art fourni au projet. Blocages restants : 472 PNG décompilés, 368 PNG HD, 53 PNG de boutons HD (+ `hd_buttons/manifest.json`) et les 13 JSON `Data/` dérivés ; l'historique Git contient encore les assets et dossiers d'étude. Voir `docs/COMMERCIAL_READINESS.md`.

## 11. Risques et mitigations

| Risque | Impact | Mitigation |
| --- | --- | --- |
| L'IA génère des sprites de mauvaise qualité | Moyen | Itérer, utiliser des prompts détaillés, ajuster manuellement |
| Les tailles/pivots changent | Élevé | Garder les chemins identiques, tester le rendu |
| La permission est refusée | Élevé | Passer à la reconstruction des scènes |
| Le jeu casse pendant la transition | Élevé | Remplacement incrémental, tests après chaque phase |
| L'historique Git expose les anciens assets | Moyen | Réécrire l'historique ou créer un dépôt propre |
| Les tests de rendu échouent | Moyen | Ajuster les paramètres de dessin, vérifier les tailles |