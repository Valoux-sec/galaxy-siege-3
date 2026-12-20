#!/usr/bin/env python3
"""Référence de parité entre ShipStats et balance_matrix.evaluate_ship.

Usage :
    python tools/ship_parity.py           # vérifie docs/ship-parity.json
    python tools/ship_parity.py --write   # régénère docs/ship-parity.json

Les cas couvrent la cadence réelle (plancher de 10 images, salves espacées de
10 images, CRAFTED multi-balles, CABIN_1), Feu concentré (+10 % dégâts et
-10 % délai, interactions), les autres synergies (Liaison réacteur, Bouclier
en réseau) et le laser chargé (seuil 6, faisceau prolongé 10/20, Feu concentré
et CABIN_1). Le JSON généré est lu par scripts/ship/ship_tests.gd pour
confronter les mêmes entrées à ShipStats.evaluate ; tools/check_docs.py
vérifie qu'il correspond toujours à tools/balance_matrix.py.
"""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

sys.dont_write_bytecode = True

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(Path(__file__).resolve().parent))

import balance_matrix  # noqa: E402

FIXTURE = ROOT / "docs" / "ship-parity.json"
VERSION = 1

CASES = [
    # Cadence réelle, armes et interactions de cadence.
    ("cadence", "rifle_l1", "RIFFLE niv. 1 seul : salve de 2 balles sur 100 images",
     [{"id": "r1", "type_id": 10, "level": 1, "cell": (0, 0)}]),
    ("cadence", "rifle_l10", "RIFFLE niv. 10 seul : recharge plancher 10 images",
     [{"id": "r10", "type_id": 10, "level": 10, "cell": (0, 0)}]),
    ("cadence", "rifle_l20", "RIFFLE niv. 20 seul : cadence maximale",
     [{"id": "r20", "type_id": 10, "level": 20, "cell": (0, 0)}]),
    ("cadence", "rocket_l10", "ROCKET niv. 10 seul : tir unique de 250 images",
     [{"id": "k10", "type_id": 30, "level": 10, "cell": (0, 0)}]),
    ("cadence", "scatter_l10", "SCATTER niv. 10 seul : multi-projectiles par salve",
     [{"id": "s10", "type_id": 61, "level": 10, "cell": (0, 0)}]),
    ("cadence", "tesla_l10", "TESLA niv. 10 seul : multiDps par chaîne",
     [{"id": "t10", "type_id": 62, "level": 10, "cell": (0, 0)}]),
    ("cadence", "crafted_r5g1b4", "CRAFTED R5 G1 B4 : 4 balles espacées de 10 images",
     [{"id": "c", "type_id": 50, "level": 1, "cell": (0, 0),
       "crafted": {"R": 5, "G": 1, "B": 4}}]),
    ("cadence", "crafted_saved_stats", "CRAFTED importé avec statistiques précalculées",
     [{"id": "cs", "type_id": 50, "level": 1, "cell": (0, 0),
       "crafted": {"price": 36, "HP": 23, "damage": 3, "range": 170,
                   "bulletsCount": 4, "engineersUsed": 9}}]),
    ("cadence", "crafted_level_hors_plafond", "CRAFTED niveau 39 hors plafond : ignoré",
     [{"id": "cx", "type_id": 50, "level": 39, "cell": (0, 0),
       "crafted": {"R": 5, "G": 1, "B": 4}}]),
    ("cadence", "cabin1_rifle_l1", "CABIN_1 + RIFFLE niv. 1 : bonus de cadence -25 %",
     [{"id": "r", "type_id": 10, "level": 1, "cell": (0, 0)},
      {"id": "c1", "type_id": 1, "level": 1, "cell": (1, 0)}]),
    ("cadence", "cabin1_rifle_l10", "CABIN_1 + RIFFLE niv. 10 : plancher puis cadence",
     [{"id": "r", "type_id": 10, "level": 10, "cell": (0, 0)},
      {"id": "c1", "type_id": 1, "level": 1, "cell": (1, 0)}]),
    # Feu concentré et autres synergies de placement.
    ("focused", "focused_rifle_pair_l10", "2 RIFFLE niv. 10 adjacents : Feu concentré",
     [{"id": "a", "type_id": 10, "level": 10, "cell": (0, 0)},
      {"id": "b", "type_id": 10, "level": 10, "cell": (1, 0)}]),
    ("focused", "rifle_pair_apart_l10", "2 RIFFLE niv. 10 espacés : aucune synergie",
     [{"id": "a", "type_id": 10, "level": 10, "cell": (0, 0)},
      {"id": "b", "type_id": 10, "level": 10, "cell": (2, 0)}]),
    ("focused", "focused_rifle_triple_l6", "3 RIFFLE niv. 6 en ligne : multiplicateur unique",
     [{"id": "r1", "type_id": 10, "level": 6, "cell": (0, 0)},
      {"id": "r2", "type_id": 10, "level": 6, "cell": (1, 0)},
      {"id": "r3", "type_id": 10, "level": 6, "cell": (2, 0)}]),
    ("focused", "focused_crafted_pair", "2 CRAFTED R5 G1 B4 adjacents : Feu concentré et plancher",
     [{"id": "ca", "type_id": 50, "level": 1, "cell": (0, 0),
       "crafted": {"R": 5, "G": 1, "B": 4}},
      {"id": "cb", "type_id": 50, "level": 1, "cell": (1, 0),
       "crafted": {"R": 5, "G": 1, "B": 4}}]),
    ("focused", "focused_rifle_pair_cabin1", "Feu concentré + CABIN_1 : remise puis cadence",
     [{"id": "a", "type_id": 10, "level": 10, "cell": (0, 0)},
      {"id": "b", "type_id": 10, "level": 10, "cell": (1, 0)},
      {"id": "c1", "type_id": 1, "level": 1, "cell": (2, 0)}]),
    ("focused", "reactor_link_laser_l1", "LASER niv. 1 + FUEL niv. 1 : Liaison réacteur",
     [{"id": "l", "type_id": 15, "level": 1, "cell": (0, 0)},
      {"id": "f", "type_id": 5, "level": 1, "cell": (1, 0)}]),
    ("focused", "shield_net_pair", "SHIELD niv. 4 + SHIELD2 niv. 1 : Bouclier en réseau",
     [{"id": "s1", "type_id": 20, "level": 4, "cell": (0, 0)},
      {"id": "s2", "type_id": 40, "level": 1, "cell": (1, 0)}]),
    ("focused", "defensive_balanced_profile", "Profil Défensif équilibré : trois synergies",
     [{"id": "s2", "type_id": 40, "level": 1, "cell": (0, 0)},
      {"id": "sh1", "type_id": 20, "level": 4, "cell": (1, 0)},
      {"id": "sh2", "type_id": 20, "level": 4, "cell": (0, 1)},
      {"id": "r1", "type_id": 10, "level": 3, "cell": (2, 0)},
      {"id": "r2", "type_id": 10, "level": 3, "cell": (3, 0)},
      {"id": "fuel", "type_id": 5, "level": 3, "cell": (2, 1)}]),
    # Laser chargé : seuil, prolongement du faisceau et synergies.
    ("laser", "laser_l5", "LASER niv. 5 : dernier niveau non chargé",
     [{"id": "l5", "type_id": 15, "level": 5, "cell": (0, 0)}]),
    ("laser", "laser_l6", "LASER niv. 6 : premier faisceau chargé (18 images)",
     [{"id": "l6", "type_id": 15, "level": 6, "cell": (0, 0)}]),
    ("laser", "laser_l10", "LASER niv. 10 : faisceau chargé de 42 images",
     [{"id": "l10", "type_id": 15, "level": 10, "cell": (0, 0)}]),
    ("laser", "laser_l20", "LASER niv. 20 : faisceau chargé de 102 images",
     [{"id": "l20", "type_id": 15, "level": 20, "cell": (0, 0)}]),
    ("laser", "focused_laser_pair_l15", "2 LASER niv. 15 adjacents : Feu concentré sur faisceau",
     [{"id": "la", "type_id": 15, "level": 15, "cell": (0, 0)},
      {"id": "lb", "type_id": 15, "level": 15, "cell": (1, 0)}]),
    ("laser", "cabin1_laser_l10", "CABIN_1 + LASER niv. 10 : cadence du faisceau chargé",
     [{"id": "l10", "type_id": 15, "level": 10, "cell": (0, 0)},
      {"id": "c1", "type_id": 1, "level": 1, "cell": (1, 0)}]),
]


def build_reference() -> dict:
    ship = balance_matrix.read_json("Data/ship_modules.json")
    catalog = balance_matrix.build_catalog_stats(ship)
    cases = []
    for group, name, description, modules in CASES:
        normalized = []
        for module in modules:
            item = {
                "id": module["id"],
                "type_id": int(module["type_id"]),
                "level": int(module["level"]),
                "cell": [int(module["cell"][0]), int(module["cell"][1])],
            }
            if "crafted" in module:
                item["crafted"] = dict(module["crafted"])
            normalized.append(item)
        cases.append({
            "group": group,
            "name": name,
            "description": description,
            "modules": normalized,
            "expected": balance_matrix.evaluate_ship(normalized, catalog),
        })
    return {
        "version": VERSION,
        "generator": "tools/ship_parity.py",
        "reference": "tools/balance_matrix.py::evaluate_ship",
        "cases": cases,
    }


def serialize(reference: dict) -> str:
    return json.dumps(reference, ensure_ascii=False, indent=2) + "\n"


def check(errors: list[str]) -> None:
    relative = FIXTURE.relative_to(ROOT).as_posix()
    if not FIXTURE.is_file():
        errors.append(f"{relative}: fichier absent (relancer tools/ship_parity.py --write)")
        return
    try:
        current = json.loads(FIXTURE.read_text(encoding="utf-8"))
    except (OSError, ValueError) as exc:
        errors.append(f"{relative}: illisible ({exc})")
        return
    expected = build_reference()
    if current != expected:
        errors.append(
            f"{relative}: référence de parité périmée ou modifiée "
            "(relancer tools/ship_parity.py --write)"
        )


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--write", action="store_true")
    args = parser.parse_args()
    reference = build_reference()
    relative = FIXTURE.relative_to(ROOT).as_posix()
    if args.write:
        FIXTURE.write_bytes(serialize(reference).encode("utf-8"))
        print(f"écrit : {relative} ({len(reference['cases'])} cas)")
        return 0
    errors: list[str] = []
    check(errors)
    if errors:
        for error in errors:
            print(f"ÉCHEC : {error}", file=sys.stderr)
        return 1
    groups = sorted({case["group"] for case in reference["cases"]})
    print(f"OK : {relative} correspond à balance_matrix.evaluate_ship "
          f"({len(reference['cases'])} cas, groupes {', '.join(groups)}).")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
