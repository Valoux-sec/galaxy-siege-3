# Galaxy Siege: Reborn — Audit des licences et des ressources

Date : 21 décembre 2026. Mise à jour : 22 décembre 2026 (passe propriété),
23 décembre 2026 (boutons HD originaux), 24 décembre 2026 (modules HD),
25 décembre 2026 (301 PNG hérités inutilisés supprimés, PNG optimisés sans perte, contenu source VFX Free Pack retiré).
Synthèse opérationnelle de `LICENSE`, `THIRD_PARTY_NOTICES.md`, `licenses/`,
`docs/ASSET-INVENTORY.md`, `docs/COMMERCIAL_READINESS.md` et
`docs/ART-INSPIRATION-APK.md`. **Conclusion principale : aucune version
publiquement distribuable n'est prête aujourd'hui**, car le jeu embarque
encore 521 fichiers graphiques (521 PNG) hérités de Galaxy Siege 3 sans
licence, et l'historique Git public les conserve. Les 53 PNG de boutons HD et
leur manifeste sont remplacés le 23 décembre 2026 par des créations originales
(`tools/build_original_buttons.py`). Les 13 fichiers `Data/` ont été reformulés
le 22 décembre 2026 dans le schéma projet (`reborn.*`) et ne sont plus listés
comme dérivés.

## 1. Inventaire par catégorie

Chiffres du 25 décembre 2026 : `assets/` contient **1 071 fichiers** (hors
`.import`), soit **163,4 Mio** (171 328 595 octets après optimisation PNG sans perte, voir
`docs/APP-WEIGHT-REPORT.md`). Par provenance : **477 fichiers originaux ou du
projet** (dont les 80 PNG HD de modules et les 53 PNG de boutons HD + leur
manifeste), **73 sous licence établie** (CC0/OFL) et **521 hérités de Galaxy
Siege 3** (162 PNG décompilés, 359 PNG HD).
`tools/check_export_hygiene.py` calcule et affiche ces compteurs. Le 25 décembre 2026, 301 PNG
hérités inutilisés de `assets/sprites/decompiled/` sont supprimés (161 dossiers vidés, 2 dossiers
`DefineSprite_392_Lair_shield` et `_394_Lair_shoot` remis pour `--verify-enemies`), soit 822 → 521.
Le lot modules du 24 décembre 2026 avait retiré 39 PNG hérités inutilisés (23 PNG puis 16 frames).
`Data/textures.json` garde ses 205 descripteurs d'origine (202 avec sprite, dont 5 orphelins 110/154/155/158/160 conservés pour les compteurs du manifeste).

| Catégorie | Origine / auteur | Licence / droits | Emplacement | Embarqué dans les builds ? | Statut avant distribution |
| --- | --- | --- | --- | --- | --- |
| Code, documentation, binaires du projet | Propriétaire du dépôt | **Tous droits réservés** (sauf accord écrit) — voir `LICENSE` | racine, `scripts/`, `docs/`, `tools/`, `scenes/` | Code oui ; docs/tools filtrés selon preset | OK propriété ; commercialisation autorisée par le propriétaire |
| Créations graphiques originales du projet | IA (Freebuff), `tools/build_original_sprites.py`, `tools/build_original_world_art.py`, `tools/build_background_planets.py`, `tools/build_original_font_atlas.py`, `tools/build_turret_kit.py`, `tools/build_rocket_launcher_kit.py`, `tools/build_module_bases.py`, `tools/build_original_buttons.py`, `tools/build_shield_kits.py`, `tools/build_fuel_kits.py`, `tools/build_riffle_kit.py`, `tools/build_laser_kit.py`, `tools/build_aliengun_kit.py`, art fourni au projet (2-9 décembre 2026) | **Originales / propriété du projet** | Sprites top-level (214 PNG), 80 PNG HD de modules du 24 décembre 2026, `assets/sprites/turrets/` (68 fichiers), 7 planètes `Pic_mapStar`, 6 planètes de fond (3 HD + 3 replis 1x), 12 PNG tuiles/décors d'étoiles (`Tiles_s1..s4`, `Space_StarB_pic`, `Space_StarF_pic`), 53 PNG de boutons HD + `assets/sprites/hd_buttons/manifest.json` (23 décembre 2026), 2 fonds HD WebP, `assets/icons/` (5 fichiers), atlas de police bitmap Days One | Oui | OK ; traçabilité IA/procédurale et preuves du lot « art fourni » dans `docs/art-sources/README.md` (limites : ni cession ni fichier source tiers ; drones HD `grabber2..3` et `grabber_flamme` hors lot, origine à confirmer) ; captures avant/après dans `docs/renders/replacement/` |
| Audio (65 MP3) | 47 effets Kenney *Sci-Fi Sounds*, 18 musiques de 7 pages OpenGameArt (MintoDog, mrpoly, setaiso, yd, Centurion_of_war, rubberduck), remplacés le 21 décembre 2026 | **CC0 1.0** | `assets/audio/` | Oui | OK, aucune attribution obligatoire ; mapping fichier → source vérifié par corrélation audio dans `docs/art-sources/README.md` |
| VFX Free Pack et dérivés | CodeManu | **CC0 1.0 Universal** | Notice `VFX Free Pack/README.md`, `assets/sprites/vfx/` | Dérivés oui ; contenu source retiré du dépôt le 25 décembre 2026 (96,6 Mo) | OK, notice conservée |
| Police **Days One** | Jovanny Lemonad | **SIL Open Font License 1.1** | `assets/fonts/DaysOne-Regular.ttf`, `assets/fonts/OFL-DaysOne.txt`, `licenses/OFL-1.1-DaysOne.txt` | Oui | OK, notice conservée |
| Atlas de police bitmap (texture 16) | Days One (OFL), généré le 22 décembre 2026 par `tools/build_original_font_atlas.py` (153 glyphes, 1025 × 456) | **SIL Open Font License 1.1** | `assets/sprites/decompiled/DefineSprite_181_Font_clip_title/1.png`, `Data/fonts.json` | Oui | OK : remplace l'ancien atlas Walibi |
| Police bitmap Walibi 0615 | Extraite de Galaxy Siege 3 | **Tous droits réservés** | Source locale `apk-work/extract/data/fonts/179_Walibi0615.ttf` ; **absente de `assets/`** | Non | **Retiré** le 22 décembre 2026 (`DefineSprite_16` supprimé, `Data/fonts.json` réécrit) |
| Police `172_Days.ttf` | Extraite de Galaxy Siege 3 | **Tous droits réservés** | Source locale `apk-work/extract/data/fonts/172_Days.ttf` ; `assets/fonts/172_Days.ttf` **retiré** | Non | **Retiré** le 21 décembre 2026 |
| Vidéo de chargement `loading.ogv` | Licence non documentée | — | `assets/video/loading.ogv` **retiré** le 21 décembre 2026 | Non | **Retiré** |
| **Restes Galaxy Siege 3** : sprites décompilés et HD | Extraction FFDec / ré-exports HD | **Tous droits réservés** | `assets/sprites/decompiled/` (162 PNG), `assets/sprites/hd/` (359 PNG) | **Oui** | **Bloquant** : remplacer les 521 PNG restants (tuiles, étoiles et planètes 1x déjà remplacées le 22 décembre 2026 ; boutons HD remplacés le 23 décembre 2026 ; 80 PNG HD de modules ajoutés et 39 PNG hérités inutilisés supprimés le 24 décembre 2026 ; 301 PNG hérités inutilisés supprimés le 25 décembre 2026, 822 → 521) |
| **Données `Data/` reformulées** | Schéma projet `reborn.*` (`tools/reformulate_data.py`) ; valeurs de jeu conservées, noms de symboles et métadonnées d'extraction remplacés | **Propriété du projet** | `Data/manifest.json`, `class_registry.json`, `scenes.json`, `objects.json`, `textures.json`, `symbols.json`, `sounds.json`, `texts.json`, `modules.json`, `enemies.json`, `levels.json`, `generator_parts.json`, `ship_modules.json` | **Oui** | **OK** : 13 JSON reformulés le 22 décembre 2026, `LEGACY_DATA` vide (0 dérivé) ; chemins d'assets existants conservés |
| Ressources **Galaxy Siege 2** | MyPlayYard (APK 1.2.25) | **Tous droits réservés** | `apk2-work/` (copie locale non suivie depuis le 22 décembre 2026), `docs/GALAXY-SIEGE-2.md` | Non (dossier exclu des exports) | Étude privée uniquement ; ne pas redistribuer |
| Ressources **Space Arena 3.35.0** | HeroCraft | **Tous droits réservés** | `space-arena-assets/` (copie locale non suivie depuis le 22 décembre 2026) | Non (exclu des exports) | Étude/inspiration uniquement ; ne pas redistribuer |
| Outils de développement | FFDec (GPLv3), JADX (Apache 2.0), apktool (Apache 2.0), Godot Engine (MIT) | Licences libres respectives | Copies locales non suivies : `tools/ffdec/`, `tools/jadx/`, `tools/apktool.jar`, `tools/godot/` | Non (outils de dev) | OK, ne pas embarquer dans les builds |

Notes : le lot « art fourni au projet » (coque alien `basealien`, module
détruit `dead`, cabine `cockpit`, châssis `baseniveau2..10`, boucliers,
protoboucliers, réservoirs, pince et fil `grabberferme`/`grabberouvert`/
`filgrabber`, aimants 4-10) est réputé propriété du projet ; preuves Git et
textuelles et limites dans `docs/art-sources/README.md` (section « Art fourni
au projet ») et `docs/ASSET_REPLACEMENT_PLAN.md` §1. Aucune cession ni source
tierce n'est archivée. Les kits de roquettes et de tourelles 60/61/62 sont
générés par les outils du dépôt (`tools/build_rocket_launcher_kit.py`,
`tools/build_turret_kit.py`). Les drones HD `grabber2.png`, `grabber3.png`,
`grabber_flamme.png` (commit `7a4be3af`, 20 décembre 2026) ne font pas partie
du lot fourni et leur origine n'est pas établie par le dépôt. Les sprites
top-level restants sont tous originaux (36 remplacés en Phase 2 + kits + art
fourni) ; les 37 fichiers non référencés ont été supprimés le 22 décembre
2026.

## 2. Métadonnées de build

Mises à jour le 22 décembre 2026 dans `project.godot` et `export_presets.cfg` :

- nom du projet, `product_name` Windows et `package/name` Android des trois
  presets : « Galaxy Siege: Reborn » ;
- description du projet et `file_description` Windows : « jeu d'arcade spatial
  original sous Godot 4 » (sans revendication de franchise) ;
- `company_name` Windows laissé vide (au lieu de « MyPlayYard », qui aurait
  attribué à tort le jeu à l'éditeur d'origine) ;
- copyright Windows : « © 2026 Galaxy Siege: Reborn — Tous droits réservés.
  Ressources tierces : voir THIRD_PARTY_NOTICES.md. » ;
- identifiant de package Android inchangé (`galaxysiegereborn.apk`) pour la
  continuité des mises à jour ;
- marque : le nom « Galaxy Siege: Reborn » est conservé à la demande du
  propriétaire ; « Galaxy Siege » appartient à MyPlayYard. Une recherche
  d'antériorité de marque reste nécessaire avant toute vente.

Ces changements ne règlent pas les droits sur les ressources restantes : ils
évitent une attribution trompeuse et posent une base propriétaire.

## 3. Risques et dépendances

1. **Dépôt public + historique Git** : les assets GS3/GS2/Space Arena et
   plusieurs binaires (APK, AAB, EXE) sont déjà dans l'historique distant. Un
   commit de suppression ne les retire pas : il faut réécrire l'historique ou
   créer un dépôt propre. Depuis le 22 décembre 2026, `apk-work/`,
   `apk2-work/`, `space-arena-assets/`, `galaxy-siege-3.apk`, `tools/ffdec/`
   et `tools/jadx/` ne sont plus suivis par Git (copies locales conservées
   hors dépôt via `.gitignore`), et `tools/apktool.jar` depuis le 23 décembre
   2026, mais l'historique les contient toujours. `check_export_hygiene.py`
   vérifie aussi ces outils et échoue en `--strict` si `git ls-files` échoue.
2. **Builds locaux** : les presets filtrent les dossiers d'étude
   (`apk-work/`, `apk2-work/`, `space-arena-assets/`, `third_party/`,
   `tools/`, `docs/`), vérifié par `tools/check_export_hygiene.py`, mais
   `assets/` embarque toujours 521 fichiers hérités de Galaxy Siege 3 ; les
   13 JSON `Data/` sont reformulés (0 dérivé listé).
3. **Ressources remplacées partiellement** : icône, planètes, châssis,
   boucliers, réservoirs, pince, aimants, kits de tourelles et de roquettes
   sont originaux ; `172_Days.ttf` et `loading.ogv` sont retirés ; les 65 MP3
   sont CC0 ; 36 sprites top-level sont originaux (3 IA + 33 procéduraux) ;
   l'atlas de police bitmap (texture 16) est généré depuis Days One (OFL) ;
   37 sprites top-level non référencés et 210 dossiers décompilés jamais
   chargés (293 PNG) ont été supprimés. Le 22 décembre 2026, 15 PNG (tuiles
   `Tiles_s1..s4`, décors `Space_StarB_pic`/`Space_StarF_pic`, replis 1x des
   planètes `Space_p1..p3`) sont remplacés par des créations originales et
   3 planètes HD déjà IA sont reclassées. Le 23 décembre 2026, les 53 PNG de
   boutons HD et leur manifeste sont remplacés par des créations originales
   nées à coins vifs (`tools/build_original_buttons.py`, captures
   `docs/renders/replacement-boutons-hd/`) ; 80 PNG HD de modules ajoutés le
   24 décembre 2026 et 39 PNG hérités inutilisés supprimés (23 PNG puis 16
   frames) ; le 25 décembre 2026, 301 PNG hérités inutilisés supprimés de
   `assets/sprites/decompiled/` (161 dossiers, 822 → 521) : il reste 521 PNG hérités (tuiles, aliens, boss, effets, panneaux, décors de scènes) ; les 13 JSON `Data/` sont
   reformulés depuis le 22 décembre 2026.
4. **Vidéo de chargement** : retirée (`loading.ogv` et `.uid` supprimés) ;
   l'écran de chargement affiche le nom du jeu sans vidéo. Aucune vidéo
   sous licence n'est actuellement embarquée.
5. **Outils** : FFDec/JADX/Godot ne sont pas dans les exports et ne sont plus
   suivis par Git ; leurs licences restent dans les copies locales.
6. **Assets générés par IA ou procéduraux** : conserver les prompts/sources et
   dates dans `docs/art-sources/` et `THIRD_PARTY_NOTICES.md` pour prouver
   l'origine. Les sprites procéduraux se reconstruisent par
   `python tools/build_original_sprites.py` et l'atlas de police par
   `python tools/build_original_font_atlas.py` (graines fixes, aucun fichier
   source externe). Les tuiles et décors d'étoiles se reconstruisent par
   `python tools/build_original_world_art.py`, les planètes et leurs replis 1x
   par `python tools/build_background_planets.py`.

## 4. Plan de transition vers une version distribuable

| Étape | Action | Preuve attendue | Risque / effort |
| ---: | --- | --- | --- |
| 1 | Geler une version de développement fonctionnelle (courante) et interdire toute nouvelle publication de binaire | Note de gel, aucun nouvel upload | Faible |
| 2 | Inventaire fichier par fichier de `assets/`, `Data/` avec statut licence | Compteurs de `check_export_hygiene.py` (originaux / licence / hérités) | **Fait** le 22 décembre 2026 |
| 3 | Remplacer la police bitmap, `172_Days.ttf` et la vidéo de chargement | **Terminé** : `172_Days.ttf`, `loading.ogv` retirés ; atlas texture 16 régénéré depuis Days One (OFL) ; `Data/fonts.json` et `manifest.json` mis à jour | Faible |
| 4 | Remplacer les 521 PNG hérités (décompilés, HD) et supprimer les fichiers morts | Lot tuiles/décors du 22 décembre 2026 fait (15 PNG + 3 reclassés, captures `docs/renders/replacement/`) ; lot boutons HD du 23 décembre 2026 fait (53 PNG + manifeste, captures `docs/renders/replacement-boutons-hd/`) ; lot modules du 24 décembre 2026 fait (80 PNG HD originaux + 39 PNG hérités inutilisés supprimés, 16 frames en plus des 23 PNG) ; nettoyage du 25 décembre 2026 fait (301 PNG hérités inutilisés supprimés de `decompiled/`, 161 dossiers, 822 → 521) ; nouvelles sources + captures pour le reste | Élevé (volume) |
| 5 | Remplacer les 65 MP3 par une bande-son originale ou sous licence | **Terminé** le 21 décembre 2026 (65 MP3 CC0), `Data/sounds.json` à jour | — |
| 6 | Vérifier les 13 `Data/` dérivés : reformuler ou régénérer ce qui reproduit une expression protégée ; conserver les règles de jeu et ajouts Reborn | **Terminé** le 22 décembre 2026 : 13 JSON reformulés (`tools/reformulate_data.py`, schéma `reborn.*`), `LEGACY_DATA` vide (0 dérivé), tests verts | Faible |
| 7 | Faire valider par un juriste / rechercher l'antériorité de la marque « Galaxy Siege: Reborn » | Document signé | Externe |
| 8 | Créer un dépôt propre sans assets commerciaux (réécrire l'historique) et retirer les anciens binaires | `python tools/prepare_clean_repo.py` crée `build/clean-repo` (1 commit, sans dépôt distant, `CLEAN-SNAPSHOT.md`, rapport de poids régénéré, `check_docs.py` en mode instantané) ; `check_export_hygiene.py --strict` OK | Moyen |
| 9 | Mettre à jour `LICENSE`, `THIRD_PARTY_NOTICES.md`, `ASSET_LICENSE_AUDIT.md` et déclarer les assets IA (conformité store) | Notices finales | Faible |

Tant que les étapes 4 et 8 ne sont pas terminées, **ne pas présenter
Reborn comme prêt à distribuer** et limiter les builds à un usage privé. Voir
`docs/COMMERCIAL_READINESS.md` pour la liste exacte des blocages.

## 5. Ce qui est déjà conforme

- Code, docs et créations originales du projet sous **tous droits réservés**
  (`LICENSE` propriétaire).
- VFX Free Pack et dérivés sous CC0, textes de licence présents.
- 65 MP3 sous CC0, mapping des sources dans `docs/art-sources/README.md`, `Data/sounds.json` à jour.
- Police Days One et atlas bitmap texture 16 sous OFL 1.1, notices présentes.
- Icône, planètes, châssis, kits tourelles/roquettes, boucliers, réservoirs,
  pince, aimants et 36 sprites Phase 2 originaux documentés.
- 37 sprites top-level non référencés et 293 PNG décompilés jamais chargés
  supprimés, 39 PNG hérités inutilisés le 24 décembre 2026 et 301 PNG hérités inutilisés le 25 décembre 2026 (161 dossiers, 822 → 521) ; dossiers d'étude et outils retirés du suivi Git.
- Outils de développement hors exports, licences conservées localement.
- Presets filtrant les dossiers d'étude, contrôles automatiques d'hygiène
  d'export (`check_export_hygiene.py`, compteurs de provenance), de
  documentation (`check_docs.py`) et garde-fou visuel.
- Métadonnées « Galaxy Siege: Reborn » sans attribution à MyPlayYard ni
  revendication de franchise.
