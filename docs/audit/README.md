# Index des livrables d'audit

Version consolidée : **0.10.0-step10** — Godot 4.7.2.stable — build du
1er décembre 2026 ; index et vérifications mis à jour le 6 décembre 2026 (fond d'accueil).

Cette index couvre la revisite finale. Les rapports `FUNCTIONS.md`,
`GAMEPLAY.md`, `VISUAL.md`, `RESOURCES.md`, `WINDOWS.md` et `ANDROID.md` ont
été mis à jour lorsque leurs chiffres ou leurs conclusions changeaient ; les
documents `STEP9.md` et les captures historiques restent archivés.

## Livrables de l'étape 10

| # | Livrable | Fichier |
| ---: | --- | --- |
| 1 | Rapport de revisite générale | [`../STEP10.md`](../STEP10.md) |
| 2 | Éléments oubliés découverts | [`STEP10-REGISTRY.md`](STEP10-REGISTRY.md) § 1–2 |
| 3 | Registre des améliorations | [`STEP10-REGISTRY.md`](STEP10-REGISTRY.md) |
| 4 | Corrections effectuées | [`STEP10-REGISTRY.md`](STEP10-REGISTRY.md) § 1 |
| 5 | Différences restantes | [`../STEP10.md`](../STEP10.md) § 5, [`LIMITATIONS.md`](LIMITATIONS.md) |
| 6 | Tests de non-régression | [`STEP10-REGRESSION.md`](STEP10-REGRESSION.md) |
| 7 | Versions consolidées | [`RELEASE.md`](RELEASE.md) |
| 8 | Documentation technique | [`../TECHNICAL.md`](../TECHNICAL.md) |
| 9 | Commit Git final | hash indiqué dans le compte rendu de livraison |

## Rapports de référence

| Fichier | Contenu |
| --- | --- |
| [`FUNCTIONS.md`](FUNCTIONS.md) | matrice fonctionnelle et écrans |
| [`LEVELS.md`](LEVELS.md), [`levels.csv`](levels.csv), [`levels.json`](levels.json) | 128 niveaux |
| [`GAMEPLAY.md`](GAMEPLAY.md) | comparaison des mécaniques |
| [`VISUAL.md`](VISUAL.md) | comparaison statique |
| [`RESOURCES.md`](RESOURCES.md) | PNG, MP3, textes, avertissements |
| [`WINDOWS.md`](WINDOWS.md) | exécution Windows 0.10.0 |
| [`ANDROID.md`](ANDROID.md) | paquets Android et absence de test d'exécution |
| [`ANOMALIES.md`](ANOMALIES.md) | anomalies corrigées et restantes |
| [`LIMITATIONS.md`](LIMITATIONS.md) | limites explicites |
| [`BALANCE.md`](BALANCE.md) | bilan final |

## Légende

- **Conforme** : comportement exercé par un test reproductible et références
  concordantes.
- **Partiel** : fonction principale présente, dimension de fidélité ou de
  plateforme non vérifiée.
- **Absent** : fonctionnalité originale non reproduite.
- **Non vérifiable** : aucun appareil, média ou instrumentation disponible.

Une capture ne suffit jamais à elle seule à déclarer un comportement
conforme.
