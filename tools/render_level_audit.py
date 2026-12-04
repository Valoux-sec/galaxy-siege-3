#!/usr/bin/env python3
"""Génère la grille Markdown/CSV des 128 niveaux depuis docs/audit/levels.json."""

from __future__ import annotations

import csv
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "docs" / "audit" / "levels.json"
MARKDOWN = ROOT / "docs" / "audit" / "LEVELS.md"
CSV = ROOT / "docs" / "audit" / "levels.csv"


def yes(value: bool) -> str:
    return "oui" if value else "non"


def presence(row: dict) -> str:
    flags = row.get("presence", {})
    return "".join(
        letter if flags.get(key) else "-"
        for key, letter in (("small", "S"), ("middle", "M"), ("big", "B"))
    )


def main() -> None:
    data = json.loads(SOURCE.read_text(encoding="utf-8"))
    levels = data["levels"]
    MARKDOWN.parent.mkdir(parents=True, exist_ok=True)
    with CSV.open("w", encoding="utf-8", newline="") as handle:
        writer = csv.writer(handle, delimiter=";")
        writer.writerow([
            "niveau", "seed", "largeur", "hauteur", "recompense",
            "presence", "vagues", "ennemis_planifies", "boss_parties",
            "ressources", "corridor", "victoire_projectile", "ok",
        ])
        for row in levels:
            writer.writerow([
                row["level"], row["seed"], row["width"], row["height"],
                row["reward"], presence(row), row["waveCount"],
                row["plannedEnemies"], row["bossParts"],
                row["resourceCount"], yes(row["corridorConnected"]),
                yes(row["simulatedVictory"]), yes(row["ok"]),
            ])

    lines = [
        "# Grille de validation des 128 niveaux",
        "",
        "Générée par `tools/render_level_audit.py` depuis `docs/audit/levels.json`.",
        "La colonne **Victoire** signifie qu'un projectile de test a suivi le même",
        "chemin de collision qu'un tir de joueur et détruit le cœur activé ; le",
        "vaisseau est téléporté par l'outil, donc ce n'est pas un parcours manuel",
        "complet. **Présence** : S = petit, M = moyen, B = grand ; `---` signifie",
        "qu'aucune taille n'est active dans `Galaxy.generate`.",
        "",
        f"- Version : **{data.get('version', '—')}**",
        f"- Niveaux audités : **{data['levelsAudited']}**",
        f"- Niveaux conformes à l'audit automatisé : **{data['levelsOk']}**",
        f"- Échecs : **{len(data['failures'])}**",
        "- Les niveaux 64 et 68 ont zéro ennemi de vague : ce cas est autorisé par",
        "  `Galaxy.generate` (les trois tailles peuvent être désactivées). Ils gardent",
        "  deux espions et la base-boss.",
        "",
        "| Niveau | Seed | Taille | Récompense | Présence | Vagues | Ennemis prévus | Boss | Ressources | Corridor | Victoire | État |",
        "| ---: | ---: | --- | ---: | :---: | ---: | ---: | ---: | ---: | :---: | :---: | :---: |",
    ]
    for row in levels:
        state = "OK" if row["ok"] else "ÉCHEC"
        if row["plannedEnemies"] == 0:
            state += "*"
        lines.append(
            "| {level} | {seed} | {width}×{height} | {reward} | {presence} | "
            "{waves} | {planned} | {boss} | {resources} | {corridor} | "
            "{victory} | {state} |".format(
                level=row["level"], seed=row["seed"], width=row["width"],
                height=row["height"], reward=row["reward"],
                presence=presence(row), waves=row["waveCount"],
                planned=row["plannedEnemies"], boss=row["bossParts"],
                resources=row["resourceCount"],
                corridor=yes(row["corridorConnected"]),
                victory=yes(row["simulatedVictory"]), state=state,
            )
        )
    lines.extend([
        "",
        "`*` Niveau sans ennemi de vague standard ; la base et les espions restent",
        "présents. Cette configuration provient des données/RNG du niveau, pas d'une",
        "suppression de la reconstruction.",
        "",
        "## Détail des contrôles",
        "",
        "- chargement par `LevelManager` et `GameController` ;",
        "- dimensions, seed et récompense positifs ;",
        "- zones de départ et du cœur ouvertes ;",
        "- corridor relié de bout en bout par recherche en largeur ;",
        "- configuration ennemie, vagues et base construites ;",
        "- ressources générées ;",
        "- activation et destruction du cœur, phase `WON` ;",
        "- récompense de niveau conservée dans l'état de victoire.",
        "",
        "Les timings de combat, la difficulté réelle et les trajectoires ne sont pas",
        "prouvés par cette grille ; ils restent documentés comme non vérifiables sans",
        "vidéo ou appareil original.",
    ])
    MARKDOWN.write_text("\n".join(lines) + "\n", encoding="utf-8")
    print(f"{len(levels)} niveaux -> {MARKDOWN.relative_to(ROOT)}")
    print(f"{len(levels)} niveaux -> {CSV.relative_to(ROOT)}")


if __name__ == "__main__":
    main()