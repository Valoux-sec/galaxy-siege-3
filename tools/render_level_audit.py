#!/usr/bin/env python3
"""Génère la grille Markdown/CSV des 128 niveaux depuis docs/audit/levels.json."""

from __future__ import annotations

import csv
import io
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "docs" / "audit" / "levels.json"
MARKDOWN = ROOT / "docs" / "audit" / "LEVELS.md"
CSV = ROOT / "docs" / "audit" / "levels.csv"

CSV_HEADER = [
    "niveau", "y", "seed", "largeur", "hauteur", "recompense",
    "presence", "vagues", "ennemis_planifies", "boss_parties",
    "ressources", "corridor", "victoire_projectile", "ok",
]


def yes(value: bool) -> str:
    return "oui" if value else "non"


def presence(row: dict) -> str:
    flags = row.get("presence", {})
    return "".join(
        letter if flags.get(key) else "-"
        for key, letter in (("small", "S"), ("middle", "M"), ("big", "B"))
    )


def csv_text(data: dict) -> str:
    buffer = io.StringIO(newline="")
    writer = csv.writer(buffer, delimiter=";")
    writer.writerow(CSV_HEADER)
    for row in data["levels"]:
        writer.writerow([
            row["level"], row["y"], row["seed"], row["width"], row["height"],
            row["reward"], presence(row), row["waveCount"],
            row["plannedEnemies"], row["bossParts"],
            row["resourceCount"], yes(row["corridorConnected"]),
            yes(row["simulatedVictory"]), yes(row["ok"]),
        ])
    return buffer.getvalue()


def markdown_text(data: dict) -> str:
    levels = data["levels"]
    empty_levels = [str(row["level"]) for row in levels if row["plannedEnemies"] == 0]
    if empty_levels:
        empty_note = [
            f"- Niveaux sans ennemi de vague : {', '.join(empty_levels)}. Ce cas est autorisé par",
            "  `Galaxy.generate` (les trois tailles peuvent être désactivées) ; la base reste",
            "  présente.",
        ]
    else:
        empty_note = [
            f"- Les {len(levels)} niveaux planifient tous au moins un ennemi de vague en plus",
            "  de la base.",
        ]
    lines = [
        "# Grille de validation des 128 niveaux",
        "",
        "Générée par `tools/render_level_audit.py` depuis `docs/audit/levels.json`.",
        "La colonne **Victoire** signifie qu'un projectile de test a suivi le même",
        "chemin de collision qu'un tir de joueur et détruit le cœur activé ; le",
        "vaisseau est placé à son point de départ par l'outil, donc ce n'est pas un",
        "parcours manuel complet. **Présence** : S = petit, M = moyen, B = grand ;",
        "`---` signifie qu'aucune taille n'est active dans `Galaxy.generate`.",
        "",
        f"- Version : **{data.get('version', '—')}**",
        f"- Niveaux audités : **{data['levelsAudited']}**",
        f"- Niveaux conformes à l'audit automatisé : **{data['levelsOk']}**",
        f"- Échecs : **{len(data['failures'])}**",
        *empty_note,
        "",
        "| Niveau | Y | Seed | Taille | Récompense | Présence | Vagues | Ennemis prévus | Boss | Ressources | Corridor | Victoire | État |",
        "| ---: | ---: | ---: | --- | ---: | :---: | ---: | ---: | ---: | ---: | :---: | :---: | :---: |",
    ]
    for row in levels:
        state = "OK" if row["ok"] else "ÉCHEC"
        if row["plannedEnemies"] == 0:
            state += "*"
        lines.append(
            "| {level} | {y} | {seed} | {width}×{height} | {reward} | {presence} | "
            "{waves} | {planned} | {boss} | {resources} | {corridor} | "
            "{victory} | {state} |".format(
                level=row["level"], y=row["y"], seed=row["seed"], width=row["width"],
                height=row["height"], reward=row["reward"],
                presence=presence(row), waves=row["waveCount"],
                planned=row["plannedEnemies"], boss=row["bossParts"],
                resources=row["resourceCount"],
                corridor=yes(row["corridorConnected"]),
                victory=yes(row["simulatedVictory"]), state=state,
            )
        )
    if empty_levels:
        lines.extend([
            "",
            "`*` Niveau sans ennemi de vague standard ; la base et les espions restent",
            "présents. Cette configuration provient des données/RNG du niveau, pas d'une",
            "suppression de la reconstruction.",
        ])
    lines.extend([
        "",
        "## Détail des contrôles",
        "",
        "- chargement par `LevelManager` et `GameController` ;",
        "- dimensions, seed et récompense positifs ;",
        "- zones de départ et du cœur ouvertes ;",
        "- corridor relié de bout en bout par recherche en largeur ;",
        "- configuration ennemie, vagues et base construites ;",
        "- rôles (rapide, résistant, distance, soutien) recomptés depuis les vagues et profils vérifiés ;",
        "- trois paliers de boss (seuils 100 %, 66 %, 33 %), télégraphes lisibles, fenêtres de vulnérabilité ;",
        "- récompense adaptée au boss (base de la variante + paliers) créditée à la victoire ;",
        "- ressources générées ;",
        "- activation et destruction du cœur, phase `WON` ;",
        "- récompense de niveau conservée dans l'état de victoire.",
        "",
        "Les timings de combat, la difficulté réelle et les trajectoires ne sont pas",
        "prouvés par cette grille ; ils restent documentés comme non vérifiables sans",
        "vidéo ou appareil original.",
    ])
    return "\n".join(lines) + "\n"


def main() -> None:
    data = json.loads(SOURCE.read_text(encoding="utf-8"))
    MARKDOWN.parent.mkdir(parents=True, exist_ok=True)
    MARKDOWN.write_text(markdown_text(data), encoding="utf-8")
    with CSV.open("w", encoding="utf-8", newline="") as handle:
        handle.write(csv_text(data))
    print(f"{len(data['levels'])} niveaux -> {MARKDOWN.relative_to(ROOT)}")
    print(f"{len(data['levels'])} niveaux -> {CSV.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
