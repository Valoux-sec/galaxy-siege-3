# Index des livrables d'audit

Version consolidée : **0.10.0-step10** — Godot 4.7.2.stable — **état et
vérifications au 20 décembre 2026** (15 suites, 5 021 contrôles, 0 échec),
build Windows release du 16 décembre 2026.

Les rapports `FUNCTIONS.md`, `GAMEPLAY.md`, `VISUAL.md`, `RESOURCES.md`,
`WINDOWS.md`, `ANDROID.md`, `ANOMALIES.md`, `LIMITATIONS.md`,
`STEP10-REGISTRY.md` et `BALANCE.md` sont resynchronisés sur cet état. Les
documents `STEP10.md`, `STEP10-REGRESSION.md` et les captures historiques
restent datés de leur passe. `tools/check_counters.py` et
`tools/check_docs.py` vérifient respectivement les compteurs et les statuts
documentés.

## Livrables de l'étape 10 et de la passe de décembre

| # | Livrable | Fichier |
| ---: | --- | --- |
| 1 | Rapport de revisite générale | [`../STEP10.md`](../STEP10.md) (historique) |
| 2 | Registre des découvertes et suites | [`STEP10-REGISTRY.md`](STEP10-REGISTRY.md) |
| 3 | Corrections effectuées | [`STEP10-REGISTRY.md`](STEP10-REGISTRY.md) § 1 |
| 4 | Différences restantes | [`LIMITATIONS.md`](LIMITATIONS.md), [`ANOMALIES.md`](ANOMALIES.md) |
| 5 | Tests de non-régression | [`STEP10-REGRESSION.md`](STEP10-REGRESSION.md) (photo historique), [`../TECHNICAL.md`](../TECHNICAL.md) § 4 |
| 6 | Versions consolidées | [`RELEASE.md`](RELEASE.md) |
| 7 | Documentation technique | [`../TECHNICAL.md`](../TECHNICAL.md) |
| 8 | Fiche de recette manuelle | [`RECETTE.md`](RECETTE.md) |
| 9 | Comparaison avec l'original | [`../COMPARAISON-ORIGINAL-RECONSTRUCTION.md`](../COMPARAISON-ORIGINAL-RECONSTRUCTION.md) |
| 10 | Licences et provenance des assets | [`../../THIRD_PARTY_NOTICES.md`](../../THIRD_PARTY_NOTICES.md) |

## Rapports de référence

| Fichier | Contenu |
| --- | --- |
| [`FUNCTIONS.md`](FUNCTIONS.md) | matrice fonctionnelle et écrans |
| [`LEVELS.md`](LEVELS.md), [`levels.csv`](levels.csv), [`levels.json`](levels.json) | 128 niveaux |
| [`GAMEPLAY.md`](GAMEPLAY.md) | comparaison des mécaniques |
| [`VISUAL.md`](VISUAL.md) | comparaison statique et garde-fou visuel |
| [`RESOURCES.md`](RESOURCES.md) | PNG, MP3, textes, avertissements |
| [`WINDOWS.md`](WINDOWS.md) | exécution Windows release |
| [`ANDROID.md`](ANDROID.md) | paquets Android et absence de test d'exécution |
| [`ANOMALIES.md`](ANOMALIES.md) | anomalies corrigées et restantes |
| [`LIMITATIONS.md`](LIMITATIONS.md) | limites explicites |
| [`STEP10-REGISTRY.md`](STEP10-REGISTRY.md) | registre des découvertes |
| [`BALANCE.md`](BALANCE.md) | bilan final |
| [`RECETTE.md`](RECETTE.md) | fiche de recette manuelle datée |

## Contrôles automatiques

- `python tools/check_counters.py` : compteurs des 15 suites alignés sur les
  rapports et les tableaux de `TECHNICAL.md` et de la comparaison ; les rapports
  publiés `docs/renders/farm/verify-report.json` et
  `docs/renders/screens/verify-report.json` sont comparés aux rapports des
  suites `farm` et `screens`.
- `python tools/check_docs.py` : statuts documentés cohérents avec les sources
  et le build courant, aucune mention périmée.
- `python tools/check_visual_guard.py` : rapport visuel présent et frais,
  `ok`/`rawOk` vrais partout, métriques recalculées depuis les PNG, écarts
  connus bornés par `Data/render_screens.json` et référence différente du rendu
  pour ces écarts ; aucune zone ignorée dans le rapport strict courant (et, pour
  un rapport non strict, zones portrait limitées aux quatre scènes connues et à
  5 % de l'image). `--self-test` rejoue les tests négatifs.
- `tools/verify_all.sh` : suites, compteurs, statuts et garde-fou visuel.

## Légende

- **Conforme** : comportement exercé par un test reproductible et références
  concordantes.
- **Partiel** : fonction principale présente, dimension de fidélité ou de
  plateforme non vérifiée.
- **Absent** : fonctionnalité originale non reproduite.
- **Non vérifiable** : aucun appareil, média ou instrumentation disponible.

Une capture ne suffit jamais à elle seule à déclarer un comportement
conforme.
