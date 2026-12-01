# Étape 9 — index des livrables d'audit

Version auditée : **0.9.0-step9** — Godot 4.7.2.stable — 1er décembre 2026.

Cette étape est une étape de validation et de finalisation. Aucun niveau,
ennemi, module ou mécanique n'a été ajouté. Les seuls changements de code sont
des corrections de défauts constatés pendant les tests et le nettoyage de
l'outil d'audit.

## Livrables

| # | Livrable demandé | Fichier |
| ---: | --- | --- |
| 1 | Rapport d'audit fonctionnel | [`FUNCTIONS.md`](FUNCTIONS.md) |
| 2 | Grille de validation des 128 niveaux | [`LEVELS.md`](LEVELS.md), [`levels.csv`](levels.csv), [`levels.json`](levels.json) |
| 3 | Rapport de comparaison visuelle | [`VISUAL.md`](VISUAL.md) |
| 4 | Rapport de comparaison du gameplay | [`GAMEPLAY.md`](GAMEPLAY.md) |
| 5 | Bilan des ressources graphiques et sonores | [`RESOURCES.md`](RESOURCES.md) |
| 6 | Rapport de tests Windows | [`WINDOWS.md`](WINDOWS.md) |
| 7 | Rapport de tests Android | [`ANDROID.md`](ANDROID.md) |
| 8 | Anomalies corrigées | [`ANOMALIES.md`](ANOMALIES.md) |
| 9 | Limitations restantes | [`LIMITATIONS.md`](LIMITATIONS.md) |
| 10 | Versions finales compilées | [`RELEASE.md`](RELEASE.md) |
| 11 | Documentation technique | [`../TECHNICAL.md`](../TECHNICAL.md) |
| 12 | Bilan général | [`BALANCE.md`](BALANCE.md) |

Le rapport de synthèse, qui renvoie à ces annexes, est
[`../STEP9.md`](../STEP9.md).

## Règle de lecture

Les états utilisés dans les tableaux sont :

- **Conforme** : le comportement a été exercé par un test reproductible et
  les références disponibles concordent ;
- **Partiel** : le comportement principal existe et est testé, mais une
  dimension de fidélité, d'interaction ou de plateforme reste non vérifiée ;
- **Non conforme / absent** : la fonctionnalité originale n'est pas reproduite ;
- **Non vérifiable** : aucun appareil, média original ou instrumentation ne
  permet de conclure.

Une capture ou une ressemblance visuelle ne suffit jamais, à elle seule, à
classer une fonctionnalité comme conforme.
