"""Règles partagées d'équilibrage des 128 niveaux (phase 4).

Ce module est la source unique des seuils, des sources suivies par l'empreinte
de la matrice et du calcul reproductible des overrides de `Data/levels.json`.
Il est utilisé par `tools/balance_overrides.py`, `tools/balance_matrix.py` et
`tools/check_docs.py`.
"""

import collections
import hashlib
import json
import math
import statistics
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

BALANCE_SOURCES = (
    "docs/audit/levels.json",
    "docs/balance-simulations.json",
    "Data/levels.json",
    "Data/modules.json",
    "Data/ship_modules.json",
    "scripts/audit/balance_simulation.gd",
    "scripts/progression/progress_rules.gd",
    "scripts/ship/ship_state.gd",
    "scripts/ship/ship_state_base.gd",
    "scripts/ship/ship_state_progress.gd",
    "scripts/ship/ship_state_save.gd",
    "scripts/ship/ship_stats.gd",
    "scripts/game/level_manager.gd",
    "scripts/game/enemy_level_config.gd",
    "scripts/game/enemy_system.gd",
    "scripts/game/boss_controller.gd",
    "scripts/game/enemy_alien.gd",
    "tools/balance_rules.py",
    "tools/balance_matrix.py",
)

LEVEL_COUNT = 128
SIM_HARD_THRESHOLD = 5.5
SIM_HARD_TARGET = 4.2
## Plancher abaissé de 0,45 à 0,30 après la correction de « RÉSIST. »
## (coque seule) : les niveaux 21 et 22 restaient sinon au-dessus de 5,5.
SIM_HARD_SCALE_FLOOR = 0.30
SIM_HARD_SCALE_CAP = 0.92
# L'arrondi ceil() par ennemi rend les petites unités peu sensibles aux
# réductions ; l'exposant est renforcé pour garder D <= 5,5 après arrondi.
SIM_HARD_SCALE_EXPONENT = 0.87
SIM_EASY_THRESHOLD = 0.20
SIM_EASY_TARGET_RATIO = 0.365
SIM_EASY_HP_SCALE = 1.15
SIM_EASY_DAMAGE_CAP = 4.0
SIM_VARIATION_HP_SCALE = 0.94
SIM_VARIATION_DAMAGE_SCALE = 1.08
SIM_LATE_START = 60
SIM_DIFFICULTY_REFERENCE_SECONDS = 120.0
VALID_TAGS = ("difficile", "facile", "variation")
ALLOWED_OVERRIDE_KEYS = ("enemyHpScale", "enemyDamageScale", "bossHpScale", "tags")


def difficulty(pressure: float, clear_seconds: float) -> float:
    return pressure * math.sqrt(
        max(float(clear_seconds), 1.0) / SIM_DIFFICULTY_REFERENCE_SECONDS)


def baseline_difficulties(sim_doc: dict) -> dict[int, float]:
    ids = [str(item["id"]) for item in sim_doc["strategies"]]
    result: dict[int, float] = {}
    for item in sim_doc["levels"]:
        strategies = item["baselineStrategies"]
        pressures = [float(strategies[sid]["pressure"]) for sid in ids]
        clears = [float(strategies[sid]["clearSeconds"]) for sid in ids]
        result[int(item["level"])] = difficulty(
            statistics.median(pressures), statistics.median(clears))
    return result


def repetition_groups(sim_doc: dict) -> tuple[list[dict], list[dict]]:
    """Retourne (groupes répétés >= 3 fois, paires partagées)."""
    grouped: dict[str, list[int]] = collections.defaultdict(list)
    for item in sorted(sim_doc["levels"], key=lambda row: int(row["level"])):
        grouped[str(item.get("patternKey", ""))].append(int(item["level"]))
    triples: list[dict] = []
    pairs: list[dict] = []
    for pattern, levels in sorted(grouped.items(), key=lambda pair: (
            pair[1][0], pair[0])):
        if len(levels) >= 3:
            triples.append({"pattern": pattern, "levels": levels})
        elif len(levels) == 2:
            pairs.append({"pattern": pattern, "levels": levels})
    return triples, pairs


def compute_overrides(sim_doc: dict) -> dict[str, dict]:
    """Recalcule les overrides ciblés depuis le baseline de simulation."""
    base = baseline_difficulties(sim_doc)
    overrides: dict[int, dict] = {}

    def multiply(index: int, hp: float = 1.0, damage: float = 1.0,
                 boss: float = 1.0, tag: str = "") -> None:
        entry = overrides.setdefault(index, {
            "enemyHpScale": 1.0, "enemyDamageScale": 1.0,
            "bossHpScale": 1.0, "tags": set(),
        })
        entry["enemyHpScale"] *= hp
        entry["enemyDamageScale"] *= damage
        entry["bossHpScale"] *= boss
        if tag:
            entry["tags"].add(tag)

    for index in range(LEVEL_COUNT):
        value = base.get(index, 0.0)
        if value > SIM_HARD_THRESHOLD:
            scale = max(SIM_HARD_SCALE_FLOOR, min(
                SIM_HARD_SCALE_CAP,
                (SIM_HARD_TARGET / value) ** SIM_HARD_SCALE_EXPONENT))
            multiply(index, scale, scale, scale, "difficile")
    for index in range(SIM_LATE_START, LEVEL_COUNT):
        value = base.get(index, 0.0)
        if value < SIM_EASY_THRESHOLD and value > 0.0:
            damage = max(1.0, min(
                SIM_EASY_DAMAGE_CAP, SIM_EASY_TARGET_RATIO / value))
            multiply(index, SIM_EASY_HP_SCALE, damage, SIM_EASY_HP_SCALE, "facile")
    triples, _pairs = repetition_groups(sim_doc)
    for group in triples:
        for index in group["levels"][1:]:
            multiply(index, SIM_VARIATION_HP_SCALE, SIM_VARIATION_DAMAGE_SCALE,
                     SIM_VARIATION_HP_SCALE, "variation")

    result: dict[str, dict] = {}
    for index in sorted(overrides):
        entry = overrides[index]
        result[str(index)] = {
            "enemyHpScale": round(max(0.25, min(4.0, entry["enemyHpScale"])), 3),
            "enemyDamageScale": round(max(0.25, min(4.0, entry["enemyDamageScale"])), 3),
            "bossHpScale": round(max(0.25, min(4.0, entry["bossHpScale"])), 3),
            "tags": sorted(entry["tags"]),
        }
    return result


def balance_section(overrides: dict[str, dict]) -> dict:
    return {
        "version": 1,
        "model": "Simulation d'équilibrage du projet et calcul reproductible des modificateurs.",
        "indexBase": 0,
        "note": (
            "Modificateurs ciblés appliqués à l'apparition des ennemis et aux parties du boss, "
            "arrondis par excès (espions et cœur non mis à l'échelle) ; 1,0 = règles de base. "
            "Difficulté = P50(pression) × racine(P50(temps de destruction) / 120 s). "
            "Seuils : D > 5,5 (difficile), D < 0,20 après le niveau 60 (facile), "
            "occurrences 2 et 3 des groupes d'archétypes répétés 3 fois (variation)."
        ),
        "overrides": {key: overrides[key] for key in sorted(overrides, key=int)},
    }


def source_fingerprint(sources: tuple[str, ...] = BALANCE_SOURCES) -> str:
    digest = hashlib.sha256()
    for rel in sources:
        digest.update(rel.encode("utf-8"))
        digest.update(b"\0")
        # Normalise les fins de ligne : un checkout Windows (CRLF) doit donner
        # la même empreinte que la CI Linux (LF).
        digest.update((ROOT / rel).read_bytes().replace(b"\r\n", b"\n"))
        digest.update(b"\0")
    return digest.hexdigest()[:16]


def load_json(relative: str) -> dict:
    return json.loads((ROOT / relative).read_text(encoding="utf-8"))
