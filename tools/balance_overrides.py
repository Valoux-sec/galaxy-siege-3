#!/usr/bin/env python3
"""Génère ou vérifie les overrides d'équilibrage de Data/levels.json.

Usage :
    python tools/balance_overrides.py           # vérifie la cohérence
    python tools/balance_overrides.py --write   # réécrit Data/levels.json
"""

import argparse
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import balance_rules  # noqa: E402

LEVELS_PATH = balance_rules.ROOT / "Data" / "levels.json"


def counts(overrides: dict) -> dict[str, int]:
    result = {tag: 0 for tag in balance_rules.VALID_TAGS}
    for entry in overrides.values():
        for tag in entry.get("tags", []):
            result[tag] = result.get(tag, 0) + 1
    return result


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--write", action="store_true")
    args = parser.parse_args()
    sim_doc = balance_rules.load_json("docs/balance-simulations.json")
    expected = balance_rules.compute_overrides(sim_doc)
    levels = json.loads(LEVELS_PATH.read_text(encoding="utf-8"))
    triples, pairs = balance_rules.repetition_groups(sim_doc)
    print(f"overrides calculés : {len(expected)} {counts(expected)} ; "
          f"groupes triples {len(triples)}, paires résiduelles {len(pairs)}")
    if args.write:
        levels["balance"] = balance_rules.balance_section(expected)
        text = json.dumps(levels, ensure_ascii=False, indent=1) + "\n"
        LEVELS_PATH.write_bytes(text.replace("\n", "\r\n").encode("utf-8"))
        print(f"écrit : {LEVELS_PATH.relative_to(balance_rules.ROOT)}")
        return 0
    current = (levels.get("balance") or {}).get("overrides") or {}
    if current == expected:
        print("OK : Data/levels.json > balance.overrides correspond au calcul reproductible.")
        return 0
    missing = sorted(set(expected) - set(current), key=int)
    extra = sorted(set(current) - set(expected), key=int)
    changed = sorted((key for key in set(expected) & set(current)
                      if expected[key] != current[key]), key=int)
    print(f"ÉCART : manquants={missing} superflus={extra} modifiés={changed}")
    return 1


if __name__ == "__main__":
    raise SystemExit(main())
