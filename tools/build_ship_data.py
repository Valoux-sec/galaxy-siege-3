#!/usr/bin/env python3
"""Construit Data/ship_modules.json à partir des données déjà extraites.

Sources :
- Data/modules.json : prix de départ, modèle de croissance, visuels, déblocages ;
- docs/module_stats.json (variante B) : niveaux 1-20 (38 pour le module 50)
  calculés par le portage AS3.

Le fichier produit est volontairement explicite sur son statut : seul le niveau 1
est certain, les autres niveaux sont calculés et restent à confirmer sur appareil.
Aucune statistique n'est inventée ici.
"""

from __future__ import annotations

import json
from pathlib import Path

from gs3modules import max_level

ROOT = Path(__file__).resolve().parent.parent
MODULES_PATH = ROOT / "Data" / "modules.json"
STATS_PATH = ROOT / "docs" / "module_stats.json"
OUTPUT_PATH = ROOT / "Data" / "ship_modules.json"


def main() -> None:
    modules = json.loads(MODULES_PATH.read_text(encoding="utf-8"))
    stats = json.loads(STATS_PATH.read_text(encoding="utf-8"))

    type_ids = sorted(int(value) for value in modules["types"].keys())
    expected = [0, 1, 2, 3, 5, 10, 15, 20, 25, 30, 35, 36, 40, 50, 55, 56, 57, 60, 61, 62]
    if type_ids != expected:
        raise SystemExit(f"types inattendus : {type_ids}")

    starting = {int(pair[0]) for pair in modules.get("startingUnlocks", [])}
    premium = {int(pair[0]) for pair in modules.get("premiumUnlocks", [])}

    types = {}
    for type_id in type_ids:
        source = modules["types"][str(type_id)]
        levels_b = stats.get("stats", {}).get(str(type_id), {}).get("B", {})
        entry = {
            "nameKey": source["nameKey"],
            "premium": bool(source.get("premium", False)),
            "crafted": bool(source.get("crafted", False)),
            "price": source.get("price"),
            "visual": source.get("visual", {}),
            "effects": source.get("effects", {}),
            "special": source.get("special"),
            "startingUnlock": type_id in starting,
            "premiumUnlock": type_id in premium,
            "levels": {},
        }
        for level in range(1, max_level(type_id) + 1):
            values = levels_b.get(str(level), {})
            if values:
                entry["levels"][str(level)] = values
        types[str(type_id)] = entry

    output = {
        "schema": "reborn.ship-modules/1",
        "source": {
            "modules": "Data/modules.json",
            "levels": "docs/module_stats.json#stats.<type>.B",
            "growth": "Modèle de croissance par type et par niveau.",
        },
        "variant": "B",
        "calculated": True,
        "warning": (
            "Niveau 1 de référence ; niveaux supérieurs calculés avec la variante B "
            "(arithmétique entière non signée) et à confirmer sur appareil."
        ),
        "grid": {"width": 9, "height": 5, "cellPixels": 50, "portSizeDefault": 13,
                 "portSizeMax": 45},
        "typeOrder": type_ids,
        "types": types,
    }
    OUTPUT_PATH.write_text(
        json.dumps(output, ensure_ascii=False, indent=1) + "\n",
        encoding="utf-8",
        newline="\n",
    )
    print(f"[ship-data] {len(type_ids)} types -> {OUTPUT_PATH.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
