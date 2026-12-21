# Galaxy Siege: Reborn — Audit des licences et des ressources

Date : 21 décembre 2026. Synthèse opérationnelle de `LICENSE`,
`THIRD_PARTY_NOTICES.md`, `licenses/`, `docs/ASSET-INVENTORY.md` et
`docs/ART-INSPIRATION-APK.md`. **Conclusion principale : aucune version
publiquement distribuable n'est prête aujourd'hui**, car le jeu embarque
encore des ressources extraites d'APK commerciaux sans licence, et le dépôt
distant est public.

## 1. Inventaire par catégorie

| Catégorie | Origine / auteur | Licence / droits | Emplacement | Embarqué dans les builds ? | Statut avant distribution |
| --- | --- | --- | --- | --- | --- |
| Code, documentation, binaires du projet | Propriétaire du dépôt | Aucune licence accordée (tous droits réservés, sauf accord écrit) — voir `LICENSE` | racine, `scripts/`, `docs/`, `tools/`, `scenes/` | Code oui ; docs/tools filtrés selon preset | OK pour usage privé ; licence du code à préciser si ouverture |
| Ressources **Galaxy Siege 3** | MyPlayYard (APK 1.1.0, `com.myplayyard.gs3`, SHA-256 `d4ae6907…06c7`) | **Tous droits réservés**, aucune licence | `assets/` (sprites, audio, polices, vidéo), `data/` dérivés, `apk-work/`, `docs/audit/` | **Oui** (sprites/audio/police/vidéo) | **Bloquant** : retirer/remplacer ou obtenir autorisation écrite |
| Ressources **Galaxy Siege 2** | MyPlayYard (APK 1.2.25, `air.air.galaxysiege2.myplayyard.com`) | **Tous droits réservés** | `apk2-work/`, `docs/GALAXY-SIEGE-2.md` | Non (dossier exclu des exports) | Étude privée uniquement ; ne pas redistribuer |
| Ressources **Space Arena 3.35.0** | HeroCraft (`com.herocraft.game.free.spaceshipbattles`) | **Tous droits réservés** | `space-arena-assets/` (3 340 fichiers suivis) | Non (exclu des exports) | Étude/inspiration uniquement ; ne pas redistribuer |
| VFX Free Pack (22 effets) | CodeManu (créé avec SpriteMancer) | **CC0 1.0 Universal** (domaine public) | `VFX Free Pack/` | Non (sources exclues) ; dérivés oui | OK, crédit apprécié |
| Feuilles VFX dérivées | Conversions de 5 effets du VFX Free Pack | **CC0 1.0** | `assets/sprites/vfx/` | Oui | OK |
| Police **Days One** | Jovanny Lemonad | **SIL Open Font License 1.1** | `assets/fonts/DaysOne-Regular.ttf`, `assets/fonts/OFL-DaysOne.txt`, `licenses/OFL-1.1-DaysOne.txt` | Oui (police d'exécution) | OK, notice conservée |
| Police **172_Days.ttf** | Extraite de Galaxy Siege 3 | **Tous droits réservés** | `apk-work/extract/data/fonts/172_Days.ttf` (source) ; `assets/fonts/172_Days.ttf` **retiré** | Non utilisée à l'exécution | **Retiré** : fichier, `.import`, référence `Data/fonts.json` et copie `tools/sync_export_assets.py` supprimés le 21 décembre 2026 |
| Icône « Galaxy Siege Reborn » | Image originale générée par IA (Freebuff), 19 décembre 2026 | **Originale**, aucune licence tierce (source `docs/art-sources/icon_reborn_1024.png`) | `assets/icons/*` | Oui | OK, conserver la traçabilité de génération |
| Planètes de carte et de fiche (`Pic_mapStar`) | Images originales générées par IA (Freebuff), 19 décembre 2026 | **Originales** (inspirées de Space Arena sans reprise de pixels) | `assets/sprites/hd/DefineSprite_568_Pic_mapStar/1..7.png`, sources `docs/art-sources/p1..p7.jpg` | Oui | OK ; documenter l'inspiration |
| Planètes de fond | Générées par IA le 20 décembre 2026 | **Originales** | `docs/art-sources/space_p1..p3.jpg`, sprites de décor | Oui | OK |
| Kits graphiques tourelles 60/61/62 et lance-roquettes | Créés pour Reborn via les outils du dépôt (`tools/build_turret_kit.py`, `build_rocket_launcher_kit.py`, sources `docs/art-sources/turrets-fx/`) | Ressources propres au projet, à confirmer au cas par cas avec les sources génératrices | `assets/sprites/...` kit, `docs/TURRET-KIT.md`, `docs/ROCKET-LAUNCHER-KIT.md` | Oui | Vérifier que chaque source ne dérive pas d'un asset GS3 |
| Vidéo de chargement `loading.ogv` | Convertie depuis `loading.mp4` fourni | **Licence non documentée**, à confirmer | `assets/video/loading.ogv` **retiré** le 21 décembre 2026 | Non | **Retiré** : fichier et `.uid` supprimés ; l'écran de chargement affiche le nom du jeu sans vidéo |
| Polices/icônes/autres sprites HD dérivés de l'APK | MyPlayYard / extraction | **Tous droits réservés** | `assets/sprites/`, `assets/audio/` | Oui | **Bloquant** : inventaire fichier par fichier à remplacer |
| Outils de développement | FFDec (GPLv3), JADX (Apache 2.0), Godot Engine (MIT) | Licences libres respectives | `tools/ffdec/`, `tools/jadx/`, `tools/godot/` (ignoré) | Non (outils de dev) | OK, conserver les notices ; ne pas embarquer dans les builds |

Notes : `assets/` contient environ 3 041 fichiers suivis (surtout issus de
l'APK Galaxy Siege 3, contrôle d'hygiène d'export du 21 décembre 2026) ;
`172_Days.ttf` et `loading.ogv` ont été retirés le 21 décembre 2026, ce qui
supprime les 1,7 Mo de vidéo. Sprites 255 Mo, audio 6,9 Mo, icônes 436 Ko,
polices 124 Ko (mesures indicatives, voir `docs/APP-WEIGHT-REPORT.md` /
`docs/asset-weight-report.json` : 1 526 fichiers, 252,1 Mio). `data/` contient
les JSON de jeu dérivés des données extraites de GS3, auxquels s'ajoutent des
ajouts propres à Reborn (textes UI/UX, surcharges d'équilibrage, paramètres
Reborn).

## 2. Métadonnées de build

Alignées le 21 décembre 2026 dans `project.godot` et `export_presets.cfg` :

- nom du projet, description, `product_name` et `file_description` Windows :
  « Galaxy Siege: Reborn » ;
- libellé Android (`package/name`) des trois presets : « Galaxy Siege: Reborn »
  (l'ancien AAB déjà construit conserve son ancien libellé jusqu'à
  réexport) ;
- `company_name` Windows laissé vide (au lieu de « MyPlayYard », qui aurait
  attribué à tort le jeu à l'éditeur d'origine) ;
- copyright : « Projet personnel non commercial ; ressources tierces sous
  licences respectives. » ;
- identifiant de package Android inchangé (`galaxysiegereborn.apk`) pour la
  continuité des mises à jour.

Ces changements ne règlent pas les droits sur les ressources : ils évitent
seulement une attribution trompeuse.

## 3. Risques et dépendances

1. **Dépôt public + historique Git** : les assets GS3/GS2/Space Arena et
   plusieurs binaires (APK, AAB, EXE) sont déjà dans l'historique distant. Un
   commit de suppression ne les retire pas : il faut réécrire l'historique ou
   créer un dépôt propre.
2. **Builds locaux** : les presets filtrent les dossiers d'étude
   (`apk-work/`, `apk2-work/`, `space-arena-assets/`, `VFX Free Pack/`,
   `tools/`, `docs/`), vérifié par `tools/check_export_hygiene.py`, mais
   `assets/` embarque toujours les sprites/audio/vidéo/police GS3.
3. **Ressources remplacées partiellement** : icône et planètes sont
   originales ; la police `172_Days.ttf` a été retirée (non utilisée à
   l'exécution) et la vidéo de chargement `loading.ogv` a été retirée
   (licence non documentée). La majorité des sprites de vaisseaux, ennemis,
   effets et tuiles et les 65 MP3 restent issus de l'APK.
4. **Vidéo de chargement** : retirée (`loading.ogv` et `.uid` supprimés) ;
   l'écran de chargement affiche le nom du jeu sans vidéo. Aucune vidéo
   sous licence n'est actuellement embarquée.
5. **Outils** : FFDec/JADX/Godot ne sont pas dans les exports ; conserver
   leurs fichiers de licence.
6. **Assets générés par IA** : conserver les prompts/sources et dates dans
   `docs/art-sources/` et `THIRD_PARTY_NOTICES.md` pour prouver l'origine.

## 4. Plan de transition vers une version distribuable

| Étape | Action | Preuve attendue | Risque / effort |
| ---: | --- | --- | --- |
| 1 | Geler une version de développement fonctionnelle (courante) et interdire toute nouvelle publication de binaire | Note de gel, aucun nouvel upload | Faible |
| 2 | Inventaire fichier par fichier de `assets/`, `data/`, `assets/fonts/`, `assets/video/` avec statut licence | Tableau CSV/JSON relié au manifeste | Moyen |
| 3 | Remplacer d'abord la police `172_Days.ttf` (déjà non utilisée à l'exécution) et la vidéo de chargement | **Terminé** : `172_Days.ttf`, `.import`, `loading.ogv` et `.uid` retirés ; `Data/fonts.json`, `manifest.json` et `sync_export_assets.py` mis à jour | Faible |
| 4 | Remplacer les sprites/effets/tuiles par des créations originales ou des packs sous licence (CC0/OFL/CC-BY compatible) | Nouvelles sources + captures de non-régression | Élevé (volume) |
| 5 | Remplacer les 65 MP3 par une bande-son originale ou sous licence | Catalogue `sounds.json` mis à jour, notices | Élevé |
| 6 | Vérifier les données dérivées (`data/`) : reformuler ou régénérer ce qui reproduit une expression protégée ; conserver les règles de jeu et ajouts Reborn | Revue juridique | Moyen |
| 7 | Faire valider par un juriste ou obtenir une autorisation écrite des ayants droit | Document signé | Externe |
| 8 | Créer un dépôt propre sans assets commerciaux (ou réécrire l'historique) et retirer les anciens binaires | `git log` filtré, `check_export_hygiene.py` OK | Moyen |
| 9 | Mettre à jour `LICENSE`, `THIRD_PARTY_NOTICES.md`, `ASSET_LICENSE_AUDIT.md` et déclarer les assets IA (conformité store) | Notices finales | Faible |

Tant que les étapes 3 à 8 ne sont pas terminées, **ne pas présenter Reborn
comme prêt à distribuer** et limiter les builds à un usage privé.

## 5. Ce qui est déjà conforme

- Code et docs du projet non réutilisables sans accord (mentions `LICENSE`).
- VFX Free Pack et dérivés sous CC0, textes de licence présents.
- Police Days One sous OFL 1.1, notices présentes.
- Icône et planètes originales documentées.
- Outils de développement hors exports, licences conservées.
- Presets filtrant les dossiers d'étude, contrôles automatiques d'hygiène
  d'export (`check_export_hygiene.py`) et de documentation (`check_docs.py`).
- Nouveaux libellés et métadonnées « Galaxy Siege: Reborn » sans attribution à
  MyPlayYard.
