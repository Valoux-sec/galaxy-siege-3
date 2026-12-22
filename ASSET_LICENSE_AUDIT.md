# Galaxy Siege: Reborn — Audit des licences et des ressources

Date : 21 décembre 2026. Mise à jour : 22 décembre 2026 (passe propriété).
Synthèse opérationnelle de `LICENSE`, `THIRD_PARTY_NOTICES.md`, `licenses/`,
`docs/ASSET-INVENTORY.md`, `docs/COMMERCIAL_READINESS.md` et
`docs/ART-INSPIRATION-APK.md`. **Conclusion principale : aucune version
publiquement distribuable n'est prête aujourd'hui**, car le jeu embarque
encore 894 fichiers graphiques et 13 fichiers `Data/` hérités de Galaxy
Siege 3 sans licence, et l'historique Git public les conserve.

## 1. Inventaire par catégorie

Chiffres du 22 décembre 2026 : `assets/` contient **1 193 fichiers** (hors
`.import`), soit **187,7 Mio** (196 834 952 octets, voir
`docs/APP-WEIGHT-REPORT.md`). Par provenance : 226 fichiers originaux ou du
projet, 73 sous licence établie (CC0/OFL) et **894 hérités de Galaxy Siege 3**
(472 PNG décompilés, 368 PNG HD, 53 PNG de boutons HD + `hd_buttons/manifest.json`).
`tools/check_export_hygiene.py` calcule et affiche ces compteurs.

| Catégorie | Origine / auteur | Licence / droits | Emplacement | Embarqué dans les builds ? | Statut avant distribution |
| --- | --- | --- | --- | --- | --- |
| Code, documentation, binaires du projet | Propriétaire du dépôt | **Tous droits réservés** (sauf accord écrit) — voir `LICENSE` | racine, `scripts/`, `docs/`, `tools/`, `scenes/` | Code oui ; docs/tools filtrés selon preset | OK propriété ; commercialisation autorisée par le propriétaire |
| Créations graphiques originales du projet | IA (Freebuff), `tools/build_original_sprites.py`, `tools/build_original_font_atlas.py`, `tools/build_turret_kit.py`, `tools/build_rocket_launcher_kit.py`, `tools/build_module_bases.py`, art fourni au projet (2-8 décembre 2026) | **Originales / propriété du projet** | Sprites top-level (141 fichiers), `assets/sprites/turrets/` (68 fichiers), 7 planètes `Pic_mapStar`, 2 fonds HD WebP, `assets/icons/` (5 fichiers), atlas de police bitmap Days One | Oui | OK ; traçabilité IA/procédurale dans `docs/art-sources/README.md`, preuves du lot « art fourni » à compléter |
| Audio (65 MP3) | Packs CC0 Kenney et OpenGameArt, remplacés le 21 décembre 2026 | **CC0 1.0** | `assets/audio/` | Oui | OK, aucune attribution obligatoire ; mapping fichier → pack source à documenter (§3.5 de `docs/COMMERCIAL_READINESS.md`) |
| VFX Free Pack et dérivés | CodeManu | **CC0 1.0 Universal** | `VFX Free Pack/`, `assets/sprites/vfx/` | Dérivés oui ; source exclue | OK, notice conservée |
| Police **Days One** | Jovanny Lemonad | **SIL Open Font License 1.1** | `assets/fonts/DaysOne-Regular.ttf`, `assets/fonts/OFL-DaysOne.txt`, `licenses/OFL-1.1-DaysOne.txt` | Oui | OK, notice conservée |
| Atlas de police bitmap (texture 16) | Days One (OFL), généré le 22 décembre 2026 par `tools/build_original_font_atlas.py` (153 glyphes, 1025 × 456) | **SIL Open Font License 1.1** | `assets/sprites/decompiled/DefineSprite_181_Font_clip_title/1.png`, `Data/fonts.json` | Oui | OK : remplace l'ancien atlas Walibi |
| Police bitmap Walibi 0615 | Extraite de Galaxy Siege 3 | **Tous droits réservés** | Source locale `apk-work/extract/data/fonts/179_Walibi0615.ttf` ; **absente de `assets/`** | Non | **Retiré** le 22 décembre 2026 (`DefineSprite_16` supprimé, `Data/fonts.json` réécrit) |
| Police `172_Days.ttf` | Extraite de Galaxy Siege 3 | **Tous droits réservés** | Source locale `apk-work/extract/data/fonts/172_Days.ttf` ; `assets/fonts/172_Days.ttf` **retiré** | Non | **Retiré** le 21 décembre 2026 |
| Vidéo de chargement `loading.ogv` | Licence non documentée | — | `assets/video/loading.ogv` **retiré** le 21 décembre 2026 | Non | **Retiré** |
| **Restes Galaxy Siege 3** : sprites décompilés, HD et boutons HD | Extraction FFDec / ré-exports HD | **Tous droits réservés** | `assets/sprites/decompiled/` (472 PNG), `assets/sprites/hd/` (368 PNG), `assets/sprites/hd_buttons/` (53 PNG + `manifest.json`) | **Oui** | **Bloquant** : remplacer les 893 PNG restants |
| **Restes Galaxy Siege 3** : données `Data/` dérivées | Analyse de l'APK et des classes AS3 | **Tous droits réservés** (données dérivées) | `Data/manifest.json`, `class_registry.json`, `scenes.json`, `objects.json`, `textures.json`, `symbols.json`, `sounds.json`, `texts.json`, `modules.json`, `enemies.json`, `levels.json`, `generator_parts.json`, `ship_modules.json` | **Oui** | **Bloquant** : reformuler ces 13 JSON |
| Ressources **Galaxy Siege 2** | MyPlayYard (APK 1.2.25) | **Tous droits réservés** | `apk2-work/` (copie locale non suivie depuis le 22 décembre 2026), `docs/GALAXY-SIEGE-2.md` | Non (dossier exclu des exports) | Étude privée uniquement ; ne pas redistribuer |
| Ressources **Space Arena 3.35.0** | HeroCraft | **Tous droits réservés** | `space-arena-assets/` (copie locale non suivie depuis le 22 décembre 2026) | Non (exclu des exports) | Étude/inspiration uniquement ; ne pas redistribuer |
| Outils de développement | FFDec (GPLv3), JADX (Apache 2.0), Godot Engine (MIT) | Licences libres respectives | Copies locales non suivies : `tools/ffdec/`, `tools/jadx/`, `tools/godot/` | Non (outils de dev) | OK, ne pas embarquer dans les builds |

Notes : le lot « art fourni au projet » (coque alien `basealien`, module
détruit `dead`, cabine `cockpit`, châssis `baseniveau2..10`, boucliers,
protoboucliers, réservoirs, pince, fil, drones, aimants 4-10, kits de
roquettes et de tourelles 60/61/62) est déjà propriété du projet ; voir
`docs/ASSET_REPLACEMENT_PLAN.md` §1 et §2.2. Les sprites top-level restants
sont tous originaux (36 remplacés en Phase 2 + kits + art fourni) ; les 37
fichiers non référencés ont été supprimés le 22 décembre 2026.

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
   hors dépôt via `.gitignore`), mais l'historique les contient toujours.
   `check_export_hygiene.py` vérifie aussi ces deux dossiers d'outils et
   échoue en `--strict` si `git ls-files` échoue.
2. **Builds locaux** : les presets filtrent les dossiers d'étude
   (`apk-work/`, `apk2-work/`, `space-arena-assets/`, `VFX Free Pack/`,
   `tools/`, `docs/`), vérifié par `tools/check_export_hygiene.py`, mais
   `assets/` embarque toujours 894 fichiers hérités de Galaxy Siege 3 et
   `Data/` 13 JSON dérivés.
3. **Ressources remplacées partiellement** : icône, planètes, châssis,
   boucliers, réservoirs, pince, aimants, kits de tourelles et de roquettes
   sont originaux ; `172_Days.ttf` et `loading.ogv` sont retirés ; les 65 MP3
   sont CC0 ; 36 sprites top-level sont originaux (3 IA + 33 procéduraux) ;
   l'atlas de police bitmap (texture 16) est généré depuis Days One (OFL) ;
   37 sprites top-level non référencés et 210 dossiers décompilés jamais
   chargés (293 PNG) ont été supprimés. Il reste 893 PNG hérités (tuiles,
   aliens, boss, effets, panneaux, boutons, décors de scènes) et 13 JSON
   dérivés.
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
   source externe).

## 4. Plan de transition vers une version distribuable

| Étape | Action | Preuve attendue | Risque / effort |
| ---: | --- | --- | --- |
| 1 | Geler une version de développement fonctionnelle (courante) et interdire toute nouvelle publication de binaire | Note de gel, aucun nouvel upload | Faible |
| 2 | Inventaire fichier par fichier de `assets/`, `Data/` avec statut licence | Compteurs de `check_export_hygiene.py` (originaux / licence / hérités) | **Fait** le 22 décembre 2026 |
| 3 | Remplacer la police bitmap, `172_Days.ttf` et la vidéo de chargement | **Terminé** : `172_Days.ttf`, `loading.ogv` retirés ; atlas texture 16 régénéré depuis Days One (OFL) ; `Data/fonts.json` et `manifest.json` mis à jour | Faible |
| 4 | Remplacer les 893 PNG hérités (décompilés, HD, boutons HD) et supprimer les fichiers morts | Nouvelles sources + captures de non-régression | Élevé (volume) |
| 5 | Remplacer les 65 MP3 par une bande-son originale ou sous licence | **Terminé** le 21 décembre 2026 (65 MP3 CC0), `Data/sounds.json` à jour | — |
| 6 | Vérifier les 13 `Data/` dérivés : reformuler ou régénérer ce qui reproduit une expression protégée ; conserver les règles de jeu et ajouts Reborn | Revue juridique | Moyen |
| 7 | Faire valider par un juriste / rechercher l'antériorité de la marque « Galaxy Siege: Reborn » | Document signé | Externe |
| 8 | Créer un dépôt propre sans assets commerciaux (réécrire l'historique) et retirer les anciens binaires | `git log` filtré, `check_export_hygiene.py --strict` OK | Moyen |
| 9 | Mettre à jour `LICENSE`, `THIRD_PARTY_NOTICES.md`, `ASSET_LICENSE_AUDIT.md` et déclarer les assets IA (conformité store) | Notices finales | Faible |

Tant que les étapes 4, 6 et 8 ne sont pas terminées, **ne pas présenter
Reborn comme prêt à distribuer** et limiter les builds à un usage privé. Voir
`docs/COMMERCIAL_READINESS.md` pour la liste exacte des blocages.

## 5. Ce qui est déjà conforme

- Code, docs et créations originales du projet sous **tous droits réservés**
  (`LICENSE` propriétaire).
- VFX Free Pack et dérivés sous CC0, textes de licence présents.
- 65 MP3 sous CC0, `Data/sounds.json` à jour.
- Police Days One et atlas bitmap texture 16 sous OFL 1.1, notices présentes.
- Icône, planètes, châssis, kits tourelles/roquettes, boucliers, réservoirs,
  pince, aimants et 36 sprites Phase 2 originaux documentés.
- 37 sprites top-level non référencés et 293 PNG décompilés jamais chargés
  supprimés ; dossiers d'étude et outils retirés du suivi Git.
- Outils de développement hors exports, licences conservées localement.
- Presets filtrant les dossiers d'étude, contrôles automatiques d'hygiène
  d'export (`check_export_hygiene.py`, compteurs de provenance), de
  documentation (`check_docs.py`) et garde-fou visuel.
- Métadonnées « Galaxy Siege: Reborn » sans attribution à MyPlayYard ni
  revendication de franchise.
