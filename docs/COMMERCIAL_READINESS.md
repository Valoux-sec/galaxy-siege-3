# Galaxy Siege: Reborn — État de préparation commerciale

Date : 22 décembre 2026. Mise à jour : 23 décembre 2026 (lot boutons HD),
24 décembre 2026 (modules HD), 25 décembre 2026 (nettoyage de 301 PNG hérités inutilisés).
Document de synthèse après la passe « propriété ».
Il complète `ASSET_LICENSE_AUDIT.md`, `THIRD_PARTY_NOTICES.md`, `LICENSE` et
`docs/ASSET_REPLACEMENT_PLAN.md`. Il ne constitue pas un avis juridique.

## 1. Verdict

**Le jeu n'est pas encore distributable commercialement en l'état.** Le jeu
fonctionne et une grande partie des ressources appartient désormais au projet
ou est sous licence compatible avec la vente, mais **521 fichiers graphiques
(521 PNG)** restent hérités de Galaxy Siege 3 (MyPlayYard),
l'historique Git public les contient, et le nom « Galaxy Siege: Reborn » reprend la marque
« Galaxy Siege » de MyPlayYard (conservé à la demande du propriétaire).
Tant que les points du § 3 ne sont pas réglés, limiter les builds à un usage
privé et ne rien publier sur un store.

## 2. Ce qui est acquis (propriété du projet ou licence commerciale)

Chiffres du 25 décembre 2026 (`python tools/check_export_hygiene.py`,
`docs/APP-WEIGHT-REPORT.md`) : `assets/` = **1 071 fichiers**, **163,4 Mio**
(171 328 595 octets après optimisation PNG sans perte), hors `.import`.

| Ensemble | Fichiers | Statut |
| --- | ---: | --- |
| Code, scènes, scripts, outils, documentation | — | **Propriété du projet**, tous droits réservés (`LICENSE`) |
| Sprites top-level (`assets/sprites/*.png`) | 214 | **Originaux** ou art fourni au projet (36 remplacés en Phase 2, kits, châssis, boucliers, réservoirs, pince, aimants, coque alien, module détruit, cabine) |
| Kit de tourelles 60/61/62 | 68 fichiers dans `assets/sprites/turrets/` (67 PNG + `manifest.json`) | **Original** (`tools/build_turret_kit.py` + sources IA) |
| Planètes de carte et de fiche | 7 | **Originales** (IA, `docs/art-sources/p1..p7.jpg`) |
| Planètes de fond | 6 (3 HD + 3 replis 1x) | **Originales** (IA `docs/art-sources/space_p1..p3.jpg` ; replis Lanczos) |
| Boutons HD | 53 PNG + `manifest.json` | **Originaux** (`tools/build_original_buttons.py`, 23 décembre 2026, coins vifs) |
| Tuiles de terrain `Tiles_s1..s4` et décors d'étoiles | 12 (6 HD + 6 décompilés) | **Originaux** (`tools/build_original_world_art.py`, 22 décembre 2026) |
| Fonds HD WebP | 2 | **Originaux** (IA, `fonddujeu_hd.webp`, `backgroundhangar_hd.webp`) |
| Icône de l'application | 5 fichiers (`icon.ico`, `icon_192.png`, `icon_200.png`, 2 adaptatifs) | **Originale** (IA, `docs/art-sources/icon_reborn_1024.png`) |
| Police Days One + atlas bitmap (texture 16) | 1 + 1 + notices | **OFL 1.1** : `assets/fonts/DaysOne-Regular.ttf`, atlas 153 glyphes généré par `tools/build_original_font_atlas.py` |
| Audio | 65 MP3 | **CC0 1.0** : 47 effets Kenney *Sci-Fi Sounds*, 18 musiques de 7 pages OpenGameArt ; mapping dans `docs/art-sources/README.md` |
| VFX Free Pack et 5 feuilles dérivées | 6 | **CC0 1.0** (CodeManu) |
| Total sans héritage | 477 originaux + 73 sous licence | **550 fichiers sur 1 071** |

Nettoyage du 22 décembre 2026 : 37 sprites top-level non référencés et 210 dossiers
`decompiled/` jamais chargés (293 PNG) supprimés, soit **656 fichiers**
(8 828 653 octets) ; ancien atlas de police Walibi et `DefineSprite_16`
retirés ; dossiers d'étude `apk-work/`, `apk2-work/`, `space-arena-assets/`,
APK et outils `tools/ffdec/`, `tools/jadx/` et `tools/apktool.jar` retirés du
suivi Git (copies locales intactes, `.gitignore` ; `tools/apktool.jar` depuis
le 23 décembre 2026). Métadonnées `project.godot` et
`export_presets.cfg` mises à jour : description sans revendication de
franchise, copyright propriétaire, `company_name` vide.

Nettoyage du 25 décembre 2026 : 301 PNG hérités inutilisés de
`assets/sprites/decompiled/` supprimés (161 dossiers vidés ;
`DefineSprite_392_Lair_shield` et `_394_Lair_shoot` remis pour
`--verify-enemies`), soit 822 → 521 PNG hérités. Le lot du 24 décembre 2026 a
ajouté 80 PNG HD de modules originaux et retiré 39 PNG hérités inutilisés.
Les PNG de `assets/` et `docs/` sont réencodés sans perte (−71,1 Mo et
−7,0 Mo), le contenu source de `VFX Free Pack/` est retiré (−96,6 Mo) et
17 outils obsolètes sont supprimés.

## 3. Blocages avant toute vente

### 3.1 Ressources graphiques héritées — 521 fichiers (bloquant juridique)

| Dossier | Fichiers hérités | Dont | Usage |
| --- | ---: | --- | --- |
| `assets/sprites/decompiled/` | 162 PNG | + 10 originaux (atlas Days One, 4 tuiles, 2 étoiles, 3 replis 1x des planètes) ; dossiers conservés et pièces de générateur | Tuiles, aliens, boss, effets, panneaux, modules, étoiles |
| `assets/sprites/hd/` | 359 PNG | + 96 PNG originaux (80 modules, 4 tuiles, 2 étoiles, 3 planètes de fond, 7 `Pic_mapStar`), 2 fonds WebP IA et 2 manifestes | Scènes, menus, terrain, objets HD |
| `assets/sprites/hd_buttons/` | 0 | 53 PNG + `manifest.json` originaux (`tools/build_original_buttons.py`, 23 décembre 2026) | Boutons d'interface |
| **Total** | **521 fichiers** (521 PNG) | | |

Le lot du 22 décembre 2026 remplace les 4 atlas de terrain `Tiles_s1..s4`
(HD et décompilés), les décors `Space_StarB_pic`/`Space_StarF_pic` (HD et
décompilés) et les 3 replis 1x des planètes `Space_p1..p3` (15 PNG), et
reclasse les 3 planètes HD déjà IA : 18 fichiers sortent de l'héritage
au 22 décembre 2026. Les originaux HD ajoutés par ce lot sont 16 PNG (4 tuiles,
2 étoiles, 3 planètes de fond, 7 `Pic_mapStar`), hors 2 WebP et 2 manifestes.
Captures avant/après : `docs/renders/replacement/`.

Le lot du 23 décembre 2026 remplace les 53 PNG de boutons HD et leur
manifeste par des créations originales à coins vifs
(`tools/build_original_buttons.py`, mêmes chemins, frames et dimensions,
708 669 octets contre 4 746 218).
`tools/build_hd_buttons.py` est supprimé et
`tools/square_ui_corners.py` ne traite plus les boutons. Captures avant/après
et ordre de remplacement : `docs/renders/replacement-boutons-hd/`.

Le lot du 24 décembre 2026 ajoute 80 PNG HD de modules originaux et retire
39 PNG hérités inutilisés. Le nettoyage du 25 décembre 2026 retire 301 PNG
hérités inutilisés de `assets/sprites/decompiled/` (161 dossiers vidés ;
`DefineSprite_392_Lair_shield` et `_394_Lair_shoot` remis pour
`--verify-enemies`) : le compteur hérité passe de 822 à 521 PNG
(162 décompilés, 359 HD, 0 bouton).

Toutes ces images sont dans `assets/` et embarquées dans chaque build. Elles
ne sont pas couvertes par `LICENSE`. Solutions possibles : (a) les remplacer
par des créations originales (procédural, IA ou commande d'art), (b) obtenir
une autorisation écrite de MyPlayYard (brouillon dans
`docs/PERMISSION_REQUEST_MYPLAYYARD.md`), (c) retirer les scènes/objets qui
les utilisent (non retenu : régression visuelle et fonctionnelle).

### 3.2 Données `Data/` — 13 fichiers reformulés (fait le 22 décembre 2026)

`Data/manifest.json`, `class_registry.json`, `scenes.json`, `objects.json`,
`textures.json`, `symbols.json`, `sounds.json`, `texts.json`, `modules.json`,
`enemies.json`, `levels.json`, `generator_parts.json`, `ship_modules.json`
ont été reformulés dans un schéma propre au projet (`reborn.*`) par
`tools/reformulate_data.py`, script déterministe et idempotent : classes et
objets renommés dans un espace de noms neutre, identifiants de symboles,
de sons, de textures et de pièces remplacés par des noms projet, métadonnées
d'extraction retirées (`classId`, scripts de timeline, gestionnaires d'origine,
clés de sauvegarde d'origine, noms de classes AS3, anciens noms d'objets dans
`attrs.name`/`effectName`). Les valeurs de jeu, les 146 chaînes EN/RU de
`Data/texts.json`, les types de ressources (`res_R`, `res_G`, `res_B`, etc.) et
les chemins d'assets existants (`DefineSprite_*`) sont conservés pour la
stabilité du rendu et du code. `LEGACY_DATA` dans
`tools/check_export_hygiene.py` est désormais vide : **0 fichier `Data/` dérivé**.
`Data/fonts.json` (Days One, OFL 1.1) et les 4 ajouts Reborn (`texts_fr.json`,
`ui_texts.json`, `ux_texts.json`, `render_screens.json`) restent hors liste ;
`Data/` compte toujours 18 JSON. L'ancien convertisseur `tools/convert_apk.py`
a été retiré le 25 décembre 2026. Aucun test sur appareil réel n'a été fait.

### 3.3 Dépôt public et historique Git (bloquant)

Le dépôt distant `Valoux-sec/galaxy-siege-3` est public. L'index a été
allégé le 22 décembre 2026 (`git rm --cached` sur `apk-work/`, `apk2-work/`,
`space-arena-assets/`, `galaxy-siege-3.apk`, `tools/ffdec/`, `tools/jadx/`,
~32 182 entrées) et le 23 décembre 2026 pour `tools/apktool.jar` ; `.gitignore`
les exclut, **mais l'historique antérieur contient encore tous ces fichiers**. Un commit ne les efface pas. Il faut
réécrire l'historique (`git filter-repo`) ou créer un nouveau dépôt propre à
partir d'un instantané sans restes hérités, puis vérifier
`python tools/check_export_hygiene.py --strict` (exit 0 exigé).

Le script `tools/prepare_clean_repo.py` prépare cet instantané dans
`build/clean-repo` par défaut (dossier ignoré et exclu des exports) :

```bash
python tools/prepare_clean_repo.py            # ou --output <dossier> --force
cd build/clean-repo
python tools/check_export_hygiene.py --strict  # exit 0
```

Il crée un dépôt neuf avec un seul commit sur `main`, sans dépôt distant ni
push. Il reprend l'arbre de travail courant (modifications non commitées
comprises) mais retire les 521 fichiers graphiques hérités et leurs `.import`,
les dossiers d'étude et outils locaux (`tools/apktool.jar` compris), l'ancien
prototype web extrait (`game.js`, `index.html`, `styles.css`), les captures du
jeu original (`docs/renders/`, `docs/audit/captures/`), les archives, secrets,
caches, les compétences d'agent (`.agents/`, `skills-lock.json`) et le pack
notice `VFX Free Pack/README.md` (contenu source retiré le 25 décembre 2026 ;
les feuilles VFX CC0 dérivées, licences et notices restent). Il conserve les sources, les 13 JSON reformulés, les 550 ressources
originales ou sous licence (477 originales, 73 sous licence), les licences, les
notices, la documentation hors captures et `docs/art-sources/` (sources des
créations originales). Il ajoute
`CLEAN-SNAPSHOT.md` (état vérifié et limite « non jouable »), régénère
`docs/APP-WEIGHT-REPORT.md` pour les 550 fichiers présents et active un mode
instantané dans `tools/check_docs.py`. Le dépôt d'origine et son historique ne
sont pas modifiés.

### 3.4 Marque « Galaxy Siege: Reborn » (risque commercial)

Le nom est conservé à la demande explicite du propriétaire. « Galaxy Siege »
est le titre d'un jeu de MyPlayYard ; « Galaxy Siege: Reborn » peut créer un
risque de confusion ou de contrefaçon de marque. Avant toute vente :
recherche d'antériorité (INPI, EUIPO, USPTO, OMPI), vérification du nom sur
les stores, et au besoin licence ou changement de nom. Le package Android
`galaxysiegereborn.apk` et le titre affiché restent inchangés pour l'instant.

### 3.5 Traçabilité (établie le 22 décembre 2026)

- **Audio CC0** : le mapping des 65 MP3 est établi par comparaison audio
  (corrélation ≥ 0,9965) et archivé dans `docs/art-sources/README.md` (URL,
  fichiers sources, découpes, empreintes SHA-256, corrélations). 47 effets
  viennent de Kenney *Sci-Fi Sounds* ; 18 musiques de 7 pages OpenGameArt
  (MintoDog, mrpoly, setaiso, yd, Centurion_of_war, rubberduck). Toutes les
  sources sont sous CC0 1.0 ; aucune attribution n'est obligatoire.
  `Data/sounds.json` ne contient que les métadonnées de jeu.
- **Lot « art fourni »** : coque alien (`basealien.png`), module détruit
  (`dead.png`), cabine (`cockpit.png`), châssis `baseniveau2..10.png`,
  `shield1..10.png`, `protoshield1..10.png`, `fuellevel1..10.png`, pince et
  fil (`grabberferme.png`, `grabberouvert.png`, `filgrabber.png`),
  `magnet4..10.png` : ajouts et modifications dans les commits du 2 au
  9 décembre 2026 (auteur `Valoux`), châssis et coque alien redessinés le
  18 décembre 2026 par `tools/build_module_bases.py`. Les preuves Git et
  textuelles sont détaillées dans `docs/art-sources/README.md` (section
  « Art fourni au projet »). Limite : le dépôt ne contient ni bon de commande,
  ni cession, ni fichier source tiers, ni licence tierce pour ce lot ; ces
  pièces restent à obtenir si l'art vient d'un tiers. Les drones HD
  `grabber2.png`, `grabber3.png` et `grabber_flamme.png` (commit `7a4be3af`,
  20 décembre 2026) sont hors du lot fourni : leur origine n'est pas établie
  par le dépôt.

### 3.6 Mise en vente (non vérifié / manquant)

- **Builds** : exe Windows non signé ; AAB/APK Android signés avec une clé de
  test locale ; aucun test sur appareil Android réel ni session humaine jouée
  (voir `docs/audit/RECETTE.md` et `LIMITATIONS.md`).
- **Conformité store** : politique de confidentialité, classement de contenu,
  déclaration des contenus générés par IA (icône, planètes, fonds, sprites IA),
  fiche de magasin (captures, description, icône 512 px) à produire.
- **Captures de référence** : `docs/renders/reference/`, `docs/renders/game/baseline/`
  et `docs/audit/` contiennent des captures du jeu original ; elles sont
exclues des exports mais présentes dans le dépôt et l'historique.
- **Provenance** : `tools/check_export_hygiene.py` n'accepte plus que les
  emplacements originaux en liste blanche ; tout fichier inconnu dans `assets/`
  est signalé et fait échouer `--strict`.

## 4. Procédure pour finir

1. **Choix de stratégie** : remplacer le graphisme ou obtenir l'autorisation
   écrite. Le remplacement complet est estimé à 5-10 jours de travail
   (reconstruction des 521 PNG restants, `docs/ASSET_REPLACEMENT_PLAN.md` ;
   tuiles, décors d'étoiles et planètes 1x déjà remplacés le 22 décembre 2026,
   boutons HD déjà remplacés le 23 décembre 2026, puis ennemis/boss et
   panneaux UI).
2. **À chaque lot remplacé** : garder les mêmes chemins, lancer
   `--headless --import`, les suites de tests, `asset_weight_report.py`,
   `check_export_hygiene.py`, `check_docs.py`, `check_counters.py`,
   `check_visual_guard.py`, et régénérer `compare_renders.py` si les rendus
   changent. Le compteur « hérités » de `check_export_hygiene.py` doit
   décroître jusqu'à 0.
3. **Données** : fait le 22 décembre 2026 — les 13 JSON `Data/` sont reformulés
   et retirés de `LEGACY_DATA` (`tools/reformulate_data.py`, 0 donnée dérivée).
4. **Traçabilité** : fait le 22 décembre 2026 — mapping audio et preuves du
   lot « art fourni » dans `docs/art-sources/README.md` (§ 3.5). Limites :
   ni cession ni fichier source tiers pour l'art fourni ; origine des drones
   HD `grabber2/3` et `grabber_flamme` non établie.
5. **Dépôt propre** : créer un nouveau dépôt sans historique hérité (ou
   `git filter-repo`) avec `python tools/prepare_clean_repo.py`, vérifier
   `python tools/check_export_hygiene.py --strict` dans `build/clean-repo`
   (sortie 0 : héritage assets = 0, données dérivées = 0 et aucun dossier
   d'étude suivi), ajouter les licences et notices.
6. **Marque et juridique** : recherche d'antériorité, avis d'un juriste,
   autorisation écrite si le nom ou des restes GS3 sont conservés.
7. **Validation réelle** : tests sur appareil Android, session humaine
   complète, signature de production (keystore et certificat Windows),
   politique de confidentialité et fiche de magasin.

## 5. Commandes de contrôle

```bash
python tools/check_export_hygiene.py            # provenance + exclusions (exit 0)
python tools/check_export_hygiene.py --strict   # échoue tant qu'il reste un héritage
python tools/prepare_clean_repo.py              # instantané propre dans build/clean-repo
(cd build/clean-repo && python tools/check_export_hygiene.py --strict)  # exit 0
python tools/asset_weight_report.py             # poids et référence des fichiers
python tools/check_docs.py
python tools/check_counters.py
python tools/check_visual_guard.py
```

Dernier état mesuré (25 décembre 2026) : `docs/APP-WEIGHT-REPORT.md`
(empreinte des sources `752497b5423a4ad3`, 1 071 fichiers, 163,4 Mio /
171 328 595 octets, 80 candidats non référencés).

Contrôles au 25 décembre 2026 : `tools/verify_all.sh` réussit les 16 suites
(15 rapports, **5 099 contrôles, 0 échec**) ; `check_docs.py`,
`check_counters.py`, `check_export_hygiene.py` (exit 0) et
`check_visual_guard.py` passent ; `check_export_hygiene.py --strict` sort
volontairement en **exit 1** tant que les 521 fichiers graphiques hérités et
l'historique Git ne sont pas réglés (données `Data/` dérivées : 0). Le lot tuiles/décors du
22 décembre 2026 a passé `--verify-screens` (683 contrôles), `--verify-game`
(1 189 contrôles), la comparaison visuelle (11/11) et les rendus de jeu
(36 captures, `golden-report.json` OK) ; captures avant/après dans
`docs/renders/replacement/`. Aucun test sur appareil réel, aucune session
humaine jouée.
