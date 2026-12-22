# Galaxy Siege: Reborn — État de préparation commerciale

Date : 22 décembre 2026. Document de synthèse après la passe « propriété ».
Il complète `ASSET_LICENSE_AUDIT.md`, `THIRD_PARTY_NOTICES.md`, `LICENSE` et
`docs/ASSET_REPLACEMENT_PLAN.md`. Il ne constitue pas un avis juridique.

## 1. Verdict

**Le jeu n'est pas encore distributable commercialement en l'état.** Le jeu
fonctionne et une grande partie des ressources appartient désormais au projet
ou est sous licence compatible avec la vente, mais **893 images et 13 fichiers
de données** restent hérités de Galaxy Siege 3 (MyPlayYard), l'historique Git
public les contient, et le nom « Galaxy Siege: Reborn » reprend la marque
« Galaxy Siege » de MyPlayYard (conservé à la demande du propriétaire).
Tant que les points du § 3 ne sont pas réglés, limiter les builds à un usage
privé et ne rien publier sur un store.

## 2. Ce qui est acquis (propriété du projet ou licence commerciale)

Chiffres du 22 décembre 2026 (`python tools/check_export_hygiene.py`,
`docs/APP-WEIGHT-REPORT.md`) : `assets/` = **1 193 fichiers**, **187,7 Mio**
(196 834 952 octets), hors `.import`.

| Ensemble | Fichiers | Statut |
| --- | ---: | --- |
| Code, scènes, scripts, outils, documentation | — | **Propriété du projet**, tous droits réservés (`LICENSE`) |
| Sprites top-level (`assets/sprites/*.png`) | 141 | **Originaux** ou art fourni au projet (36 remplacés en Phase 2, kits, châssis, boucliers, réservoirs, pince, aimants, coque alien, module détruit, cabine) |
| Kit de tourelles 60/61/62 | 68 fichiers dans `assets/sprites/turrets/` (67 PNG + `manifest.json`) | **Original** (`tools/build_turret_kit.py` + sources IA) |
| Planètes de carte et de fiche | 7 | **Originales** (IA, `docs/art-sources/p1..p7.jpg`) |
| Fonds HD WebP | 2 | **Originaux** (IA, `fonddujeu_hd.webp`, `backgroundhangar_hd.webp`) |
| Icône de l'application | 5 fichiers (`icon.ico`, `icon_192.png`, `icon_200.png`, 2 adaptatifs) | **Originale** (IA, `docs/art-sources/icon_reborn_1024.png`) |
| Police Days One + atlas bitmap (texture 16) | 1 + 1 + notices | **OFL 1.1** : `assets/fonts/DaysOne-Regular.ttf`, atlas 153 glyphes généré par `tools/build_original_font_atlas.py` |
| Audio | 65 MP3 | **CC0 1.0** (Kenney, OpenGameArt), remplacés le 21 décembre 2026 |
| VFX Free Pack et 5 feuilles dérivées | 6 | **CC0 1.0** (CodeManu) |
| Total sans héritage | 226 originaux + 73 sous licence | **299 fichiers sur 1 193** |

Nettoyage de cette passe : 37 sprites top-level non référencés et 210 dossiers
`decompiled/` jamais chargés (293 PNG) supprimés, soit **656 fichiers**
(8 828 653 octets) ; ancien atlas de police Walibi et `DefineSprite_16`
retirés ; dossiers d'étude `apk-work/`, `apk2-work/`, `space-arena-assets/`,
APK et outils `tools/ffdec/`, `tools/jadx/` retirés du suivi Git (copies
locales intactes, `.gitignore`). Métadonnées `project.godot` et
`export_presets.cfg` mises à jour : description sans revendication de
franchise, copyright propriétaire, `company_name` vide.

## 3. Blocages avant toute vente

### 3.1 Ressources graphiques héritées — 894 fichiers (bloquant juridique)

| Dossier | Fichiers hérités | Dont | Usage |
| --- | ---: | --- | --- |
| `assets/sprites/decompiled/` | 472 PNG | 428 chargés par `Data/textures.json` / `generator_parts.json` / littéraux, 44 dans dossiers conservés | Tuiles, aliens, boss, effets, panneaux, modules, étoiles |
| `assets/sprites/hd/` | 368 PNG | + 7 planètes IA et 2 fonds WebP IA (originaux) | Scènes, menus, terrain, objets HD |
| `assets/sprites/hd_buttons/` | 53 PNG + `manifest.json` | — | Boutons d'interface |
| **Total** | **894 fichiers** | | |

Toutes ces images sont dans `assets/` et embarquées dans chaque build. Elles
ne sont pas couvertes par `LICENSE`. Solutions possibles : (a) les remplacer
par des créations originales (procédural, IA ou commande d'art), (b) obtenir
une autorisation écrite de MyPlayYard (brouillon dans
`docs/PERMISSION_REQUEST_MYPLAYYARD.md`), (c) retirer les scènes/objets qui
les utilisent (non retenu : régression visuelle et fonctionnelle).

### 3.2 Données `Data/` dérivées — 13 fichiers (bloquant juridique)

`Data/manifest.json`, `class_registry.json`, `scenes.json`, `objects.json`,
`textures.json`, `symbols.json`, `sounds.json`, `texts.json`, `modules.json`,
`enemies.json`, `levels.json`, `generator_parts.json`, `ship_modules.json`
sont classés dérivés de l'étude de l'APK par `tools/check_export_hygiene.py`
(`LEGACY_DATA`, 13 fichiers). `Data/fonts.json` a été réécrit (Days One
uniquement, OFL 1.1) et **ne figure plus** dans cette liste. Les 4 ajouts
Reborn (`texts_fr.json`, `ui_texts.json`, `ux_texts.json`, `render_screens.json`)
sont hors liste : `Data/` compte 18 JSON = 13 dérivés + `fonts.json` + 4 ajouts.
Action : renommer les symboles FFDec, reformuler les métadonnées et séparer
les règles de jeu des données extraites (Phase 6 du plan de remplacement).

### 3.3 Dépôt public et historique Git (bloquant)

Le dépôt distant `Valoux-sec/galaxy-siege-3` est public. L'index a été
allégé le 22 décembre 2026 (`git rm --cached` sur `apk-work/`, `apk2-work/`,
`space-arena-assets/`, `galaxy-siege-3.apk`, `tools/ffdec/`, `tools/jadx/`,
~32 182 entrées) et `.gitignore` les exclut, **mais l'historique antérieur
contient encore tous ces fichiers**. Un commit ne les efface pas. Il faut
réécrire l'historique (`git filter-repo`) ou créer un nouveau dépôt propre à
partir d'un instantané sans restes hérités, puis vérifier
`python tools/check_export_hygiene.py --strict` (exit 0 exigé).

### 3.4 Marque « Galaxy Siege: Reborn » (risque commercial)

Le nom est conservé à la demande explicite du propriétaire. « Galaxy Siege »
est le titre d'un jeu de MyPlayYard ; « Galaxy Siege: Reborn » peut créer un
risque de confusion ou de contrefaçon de marque. Avant toute vente :
recherche d'antériorité (INPI, EUIPO, USPTO, OMPI), vérification du nom sur
les stores, et au besoin licence ou changement de nom. Le package Android
`galaxysiegereborn.apk` et le titre affiché restent inchangés pour l'instant.

### 3.5 Traçabilité à compléter (propriété)

- **Audio CC0** : les 65 MP3 ont été remplacés le 21 décembre 2026 par des
  pistes CC0 (packs Kenney et OpenGameArt), mais aucun mapping fichier → pack
  ou URL source n'est conservé pour l'instant (`Data/sounds.json` ne contient
  que les métadonnées de jeu). Le conserver avant toute réclamation de
  propriété ou contrôle store.
- **Lot « art fourni »** : coque alien (`basealien.png`), module détruit
  (`dead.png`), cabine (`cockpit.png`), châssis `baseniveau2..10.png`,
  `shield1..10.png`, `protoshield1..10.png`, `fuellevel1..10.png`, pince et
  filtres (`grabber*`, `filgrabber.png`), `magnet4..10.png` ont été ajoutés au
  projet entre le 2 et le 8 décembre 2026 (commits du projet, hors extraction
  APK). Ils sont réputés propriété du projet ; conserver les fichiers sources
  ou la preuve de commande s'ils viennent d'un tiers (voir
  `docs/art-sources/README.md`).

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
   (reconstruction des 893 PNG, `docs/ASSET_REPLACEMENT_PLAN.md`, priorité :
   tuiles et décors de jeu, puis ennemis/boss, puis boutons et panneaux UI).
2. **À chaque lot remplacé** : garder les mêmes chemins, lancer
   `--headless --import`, les suites de tests, `asset_weight_report.py`,
   `check_export_hygiene.py`, `check_docs.py`, `check_counters.py`,
   `check_visual_guard.py`, et régénérer `compare_renders.py` si les rendus
   changent. Le compteur « hérités » de `check_export_hygiene.py` doit
   décroître jusqu'à 0.
3. **Données** : reformuler les 13 JSON `Data/` (Phase 6), puis retirer chaque
   fichier de `LEGACY_DATA` dans `tools/check_export_hygiene.py` quand il ne
   reproduit plus l'extraction.
3 bis. **Traçabilité** : établir le mapping des 65 MP3 CC0 vers leurs packs
   sources et joindre les preuves du lot « art fourni » (§ 3.5).
4. **Dépôt propre** : créer un nouveau dépôt sans historique hérité (ou
   `git filter-repo`), vérifier `python tools/check_export_hygiene.py --strict`
   (doit sortir 0 seulement quand héritage assets = 0, données dérivées = 0 et
   aucun dossier d'étude suivi), ajouter les licences et notices.
5. **Marque et juridique** : recherche d'antériorité, avis d'un juriste,
   autorisation écrite si le nom ou des restes GS3 sont conservés.
6. **Validation réelle** : tests sur appareil Android, session humaine
   complète, signature de production (keystore et certificat Windows),
   politique de confidentialité et fiche de magasin.

## 5. Commandes de contrôle

```bash
python tools/check_export_hygiene.py            # provenance + exclusions (exit 0)
python tools/check_export_hygiene.py --strict   # échoue tant qu'il reste un héritage
python tools/asset_weight_report.py             # poids et référence des fichiers
python tools/check_docs.py
python tools/check_counters.py
python tools/check_visual_guard.py
```

Dernier état mesuré (22 décembre 2026) : `docs/APP-WEIGHT-REPORT.md`
(empreinte des sources `f80dce65eb611bd2`, 1 193 fichiers, 187,7 Mio,
19 doublons, 60 candidats non référencés tous en sous-dossier).

Contrôles de cette passe : `tools/verify_all.sh` réussit les 16 suites
(15 rapports, **5 054 contrôles, 0 échec**) ; `check_docs.py`,
`check_counters.py`, `check_export_hygiene.py` (exit 0) et
`check_visual_guard.py` passent ; `check_export_hygiene.py --strict` sort
volontairement en **exit 1** tant que les 894 fichiers hérités, les 13 JSON
dérivés et l'historique Git ne sont pas réglés. Aucun test sur appareil réel,
aucune session humaine jouée.
