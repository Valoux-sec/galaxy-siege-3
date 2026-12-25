# Galaxy Siege: Reborn

Reconstruction jouable sous Godot 4.7.2 du jeu d'arcade spatial Galaxy Siege 3 :
hangar de modules, 128 niveaux, boutique, atelier, Faille sans fin, boss à
paliers, interface EN/FR/RU et sauvegardes versionnées.

> **Usage privé uniquement.** Le dépôt contient encore 521 fichiers graphiques
> hérités de Galaxy Siege 3 (MyPlayYard) et le nom « Galaxy Siege: Reborn »
> reprend la marque « Galaxy Siege ». Aucun build n'est distributable
> publiquement sans autorisation écrite ou remplacement complet des ressources.
> Voir [`docs/COMMERCIAL_READINESS.md`](docs/COMMERCIAL_READINESS.md),
> [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md) et [`LICENSE`](LICENSE).

## Refonte des interfaces et des modules du 25 décembre 2026

Le projet garde Godot 4.7.2, la campagne et le format du profil. Les écrans
utilisent les fonds originaux `reborn_orbit.png` et `reborn_dock.png` générés
avec ImageGen. Les châssis, émetteurs, instruments et tourelles sont assemblés
à partir des tracés Godot et des pièces HD du projet. Les sources sont dans
[scripts/hangar/module_art.gd](scripts/hangar/module_art.gd). Le contrôle
complémentaire couvre les 365 couples type et niveau, y compris les niveaux
21 à 38 des armes artisanales. Voir [TESTING.md](TESTING.md).

Les résultats et les binaires indiqués ci-dessous décrivent la version
antérieure à cette refonte. Les anciennes références visuelles sont conservées.

## État

- Version : `0.10.1` ; moteur Godot `4.7.2.stable` (GL Compatibility).
- Plateformes : Windows et Android (presets dans `export_presets.cfg`).
- Validation : 15 suites headless, **5 099 contrôles, 0 échec** au 23 décembre
  2026 sous Windows (`bash tools/verify_all.sh`) ; audit des 128 niveaux
  128/128 (2 048 contrôles) ; comparaison visuelle 11/11.
- Limites : aucun test sur appareil Android réel, aucune session humaine
  complète, aucune écoute audio à l'oreille ; les builds `GalaxySiege3.exe`
  (20 décembre 2026) et AAB Reborn 1009 (21 décembre 2026) sont antérieurs aux
  correctifs du 22-23 décembre 2026 (voir `docs/audit/RELEASE.md`,
  `docs/audit/RECETTE.md`, `docs/audit/LIMITATIONS.md`).

## Lancer le jeu

Prérequis : Godot 4.7.2.stable (éditeur ou binaire console) et Python 3 pour
les outils.

```bash
godot --headless --path . --import   # première fois : importe les ressources
godot --path .                       # lance le jeu
```

Modes utiles :

```bash
godot --path . -- --main-menu        # écran du menu principal
godot --path . -- --game-level=0     # lance un niveau
godot --headless --path . -- --verify-data   # contrôle des données
```

Le premier lancement propose le choix de langue, puis l'écran de chargement
(titre en fondu, 2 s) ouvre le menu principal. La vidéo `loading.ogv` a été
retirée des sources le 21 décembre 2026.

## Tests et garde-fous

```bash
bash tools/verify_all.sh             # import + 15 suites + compteurs + docs + hygiène + visuel
python tools/check_docs.py
python tools/check_counters.py
python tools/check_export_hygiene.py
python tools/check_visual_guard.py --self-test
python tools/check_visual_guard.py
```

Les rapports sont écrits dans `build/reports/` (ignoré par Git). Les suites
couvrent le vaisseau et le hangar, le combat, la Faille, la progression, les
écrans et l'interface, l'audio, les ennemis et les générateurs ; la liste et
les compteurs sont dans [`TESTING.md`](TESTING.md) et
[`docs/TECHNICAL.md`](docs/TECHNICAL.md) §4. Le workflow GitHub Actions
[`.github/workflows/verify.yml`](.github/workflows/verify.yml) rejoue
`tools/verify_all.sh` sur un runner Linux (première exécution à confirmer sur
GitHub).

## Exports

Les 5 presets de `export_presets.cfg` excluent les tests, les outils de
développement et les dossiers d'étude. Scripts Android :
`tools/export_android_aab.sh` (AAB release) et `tools/export_android_apk.sh`
(APK universel dérivé). Export Windows : preset `Windows Desktop Release`
vers `GalaxySiege3.exe`. Vérifier l'hygiène avant chaque export :
`python tools/check_export_hygiene.py`.

## Sauvegardes

Le profil est écrit dans `user://galaxy_siege_ship.json` (schéma `gs3.ship/1`,
`SAVE_VERSION` 6) avec écriture atomique `.tmp` puis remplacement et secours
`.bak`. Les préférences UX (`galaxy_siege_ux.json`), de langue
(`galaxy_siege_locale.json`) et audio (`galaxy_siege_audio.json`) suivent la
même écriture atomique. En mode test, les fichiers réels ne sont jamais lus
ni modifiés.

## Structure du dépôt

- `scripts/` : code GDScript (autoloads, écrans, jeu, hangar, progression,
  audio, outils) et suites `*_tests.gd`.
- `scenes/` : les 21 scènes Godot.
- `Data/` : données JSON de jeu (niveaux, modules, textes EN/FR/RU, sons).
- `assets/` : sprites, audio, polices et licences embarqués.
- `tools/` : scripts Python (garde-fous, exports, générateurs) et
  `verify_all.sh`.
- `docs/` : documentation technique, audit, art-sources et historique.
- `.github/workflows/` : intégration continue.

## Documentation

- [`docs/audit/README.md`](docs/audit/README.md) : index des rapports d'audit.
- [`docs/TECHNICAL.md`](docs/TECHNICAL.md) et
  [`TECHNICAL_ARCHITECTURE.md`](TECHNICAL_ARCHITECTURE.md).
- [`TESTING.md`](TESTING.md), [`CHANGELOG.md`](CHANGELOG.md),
  [`GAMEPLAY_SYSTEMS.md`](GAMEPLAY_SYSTEMS.md).
- [`docs/art-sources/README.md`](docs/art-sources/README.md) : provenance de
  l'audio CC0 et du lot d'art fourni.
- [`docs/audit/RECETTE.md`](docs/audit/RECETTE.md) : recette manuelle à jouer.

## Licence et crédits

Le code et la documentation sont propriété du projet (`LICENSE`). Audio :
CC0 1.0 (Kenney, OpenGameArt) ; police Days One : OFL 1.1 ; VFX : CC0 1.0
(CodeManu). Les 521 fichiers hérités restent sous droits de MyPlayYard et se
limitent à un usage privé (voir `THIRD_PARTY_NOTICES.md`).
