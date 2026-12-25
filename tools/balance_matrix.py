#!/usr/bin/env python3
"""Matrice d'équilibrage des 128 niveaux, armes, boss et récompenses.

Usage : python tools/balance_matrix.py
Sources :
- docs/audit/levels.json (audit réel des 128 niveaux : contenu, boss, récompense) ;
- Data/levels.json (économie, formules de récompense documentées) ;
- Data/modules.json et Data/ship_modules.json (variante B, statistiques
  réellement chargées par ModuleCatalog, plancher de PV par niveau compris) ;
- scripts/progression/progress_rules.gd (formule de récompense réellement
  appliquée : 16 + RNG % 8 + niveau + niveau / 10 + supplément tardif, boost
  volontaire ×~1,6) ;
- scripts/ship/ship_state_base.gd (coûts des paliers cosmétiques du vaisseau) ;
- scripts/ship/ship_stats.gd (formules DPS réelles, synergies, laser chargé
  étendu 6-20, CABIN_1) reproduites ici pour les profils théoriques.

Écrit docs/balance-matrix.json, docs/balance-matrix.csv et docs/BALANCE-MATRIX.md.
Aucune donnée de jeu n'est modifiée. Le score de charge et les profils sont des
indicateurs de contenu : ils ne remplacent pas une session de jeu réelle.
"""
from __future__ import annotations

import csv
import json
import math
import re
import statistics
import sys
from datetime import date
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(Path(__file__).resolve().parent))
from balance_rules import (  # noqa: E402
    BALANCE_SOURCES, SIM_DIFFICULTY_REFERENCE_SECONDS, SIM_EASY_THRESHOLD,
    SIM_HARD_SCALE_FLOOR, SIM_HARD_THRESHOLD, SIM_LATE_START, difficulty,
    repetition_groups, source_fingerprint,
)
VARIANT = "B"
SHOOTER_TYPES = {10, 15, 30, 35, 36, 50, 60, 61, 62}
SHIELD_TYPES = {20, 40}
FUEL_TYPES = {5}
CHARGED_LASER_MIN_LEVEL = 6
CHARGED_LASER_CHARGE_FRAMES = 36
CHARGED_LASER_BEAM_BASE_FRAMES = 18
CHARGED_LASER_BEAM_STEP_FRAMES = 6
CHARGED_LASER_MAX_STEP = 14
CHARGED_LASER_TICK_FRAMES = 6
VOLLEY_DELAY = 10.0
MIN_COOLDOWN = 10.0
CRAFTED_DELAY = 90
CRAFTED_MAX_LEVEL = 38
ENGINE_BURN_PER_SECOND = 0.39
NEIGHBORS = ((1, 0), (-1, 0), (0, 1), (0, -1))
ALL_TYPES = [10, 15, 30, 35, 36, 50, 60, 61, 62, 20, 40, 5, 0, 1, 2, 3, 25, 55, 56, 57]
ROLE_IDS = ("fast", "tank", "ranged", "support")
ROLE_WEIGHTS = {"fast": 0.15, "tank": 0.70, "ranged": 0.25, "support": 0.35}
ROLE_FIELDS = {"fast": "roleFast", "tank": "roleTank",
               "ranged": "roleRanged", "support": "roleSupport"}
ROLE_LABELS = {"fast": "Rapide", "tank": "Résistant",
               "ranged": "À distance", "support": "Soutien"}
ROLE_PROFILES = {"fast": "alien_fast", "tank": "alien_tank",
                 "ranged": "alien_ranged", "support": "alien_support"}
ROLE_TELEGRAPHS = {
    "fast": "32 images (ruée)",
    "tank": "42 images (coup lourd)",
    "ranged": "42 images (visée)",
    "support": "48 images (soin)",
}
def parse_reward_late_rules() -> tuple[int, int]:
    text = (ROOT / "scripts/progression/progress_rules.gd").read_text(encoding="utf-8")
    start = re.search(r"const\s+REWARD_LATE_START\s*:=\s*(\d+)", text)
    step = re.search(r"const\s+REWARD_LATE_STEP\s*:=\s*(\d+)", text)
    if not start or not step:
        raise ValueError("progress_rules.gd : REWARD_LATE_START/STEP introuvables")
    return int(start.group(1)), int(step.group(1))


REWARD_LATE_START, REWARD_LATE_STEP = parse_reward_late_rules()



def read_json(rel: str):
    return json.loads((ROOT / rel).read_text(encoding="utf-8"))


def parse_ship_upgrade_costs() -> list[int]:
    text = (ROOT / "scripts/ship/ship_state_base.gd").read_text(encoding="utf-8")
    match = re.search(r"const\s+SHIP_UPGRADE_COSTS\s*:=\s*\[([^\]]+)\]", text)
    if not match:
        raise ValueError("ship_state_base.gd : SHIP_UPGRADE_COSTS introuvable")
    return [int(part.strip()) for part in match.group(1).split(",") if part.strip()]


def reward_late_bonus(level_index: int) -> int:
    return max(0, level_index - REWARD_LATE_START) // REWARD_LATE_STEP


def build_catalog_stats(ship: dict) -> dict[int, dict[int, dict]]:
    """Statistiques de ModuleCatalog.stats_for, plancher de PV compris.

    Les modules spéciaux 55/56/57 et le fabriqué 50 n'ont pas de niveaux dans
    Data/ship_modules.json (ils restent hors DPS soutenu dans la matrice).
    """
    result: dict[int, dict[int, dict]] = {}
    for type_key, entry in ship.get("types", {}).items():
        type_id = int(type_key)
        raw_levels = entry.get("levels", {}) or {}
        table: dict[int, dict] = {}
        special = entry.get("special") or {}
        if type_id == 55:
            for index, price in enumerate(special.get("priceByLevel", []), start=1):
                table[index] = {"price": int(price), "HP": int(special.get("HP", 20))}
        elif type_id == 56:
            table[1] = {"price": int(50.0 * (float(int(1)) / 2.0 + 1.0)),
                         "HP": int(special.get("HP", 15))}
        elif type_id == 57:
            for index, price in enumerate(special.get("priceByLevel", []), start=1):
                table[index] = {"price": int(price), "HP": 10 * index}
        for level_key, raw in raw_levels.items():
            values = dict(raw or {})
            if 0 <= type_id <= 3:
                values["control"] = 1
            if type_id == 25:
                values["delay"] = 30
            values.setdefault("fuel", 0)
            values.setdefault("capacity", 0)
            table[int(level_key)] = values
        if 1 in table and len(table) > 1 and "HP" in table[1]:
            base_hp = int(table[1].get("HP", 0))
            step = max(1, round_half_up(float(base_hp) * 0.1))
            previous_hp = base_hp
            for level in sorted(table.keys()):
                if level <= 1:
                    continue
                values = table[level]
                if "HP" not in values:
                    continue
                values["HP"] = max(int(values["HP"]), previous_hp + step)
                previous_hp = int(values["HP"])
        if table:
            result[type_id] = table
    return result


def stats_for(catalog: dict, type_id: int, level: int) -> dict:
    table = catalog.get(type_id, {})
    return table.get(level, {})


def reward_min_levels() -> dict[int, int]:
    """Niveau `minLimit` de chaque type dans `ProgressRules.AWARDS`."""
    text = (ROOT / "scripts" / "progression" / "progress_rules.gd").read_text(
        encoding="utf-8")
    constants: dict[str, int] = {}
    for name, value in re.findall(r"const\s+([A-Z0-9_]+)\s*:=\s*(-?\d+)", text):
        constants[name] = int(value)
    result: dict[int, int] = {}
    for match in re.finditer(
            r'\{"type":\s*([A-Z_]+|\d+),\s*"maxLevel":\s*([A-Z_]+|\d+),\s*"minLimit":\s*(-?\d+)',
            text):
        token = match.group(1)
        type_id = int(token) if token.isdigit() else constants.get(token, 0)
        result[type_id] = int(match.group(3))
    return result


def _cooldown_frames(base_delay: float, delay_scale: float, firerate: int) -> float:
    cooldown = max(MIN_COOLDOWN, base_delay)
    if delay_scale < 0.999:
        cooldown = max(1.0, math.floor(cooldown * delay_scale))
    if firerate > 0:
        cooldown = max(1.0, float(int(cooldown - cooldown / 4.0 * float(firerate))))
    return cooldown


def _volley_interval_frames(delay_scale: float, firerate: int) -> float:
    interval = VOLLEY_DELAY
    if delay_scale < 0.999:
        interval = max(1.0, math.floor(interval * delay_scale))
    if firerate > 0:
        interval = max(1.0, float(int(interval - interval / 4.0 * float(firerate))))
    return interval


def category_of(type_id: int) -> str:
    if type_id in (10, 15, 30, 35, 36, 50, 60, 61, 62):
        return "arme"
    if type_id in (20, 40):
        return "bouclier"
    if type_id in (0, 1, 2, 3):
        return "coque"
    if type_id == 5:
        return "carburant"
    if type_id == 25:
        return "utilitaire"
    if type_id in (55, 56, 57):
        return "spécial"
    return "utilitaire"


def round_half_up(value: float) -> int:
    # Arrondi GDScript roundf : demi vers le haut pour les valeurs positives.
    return int(math.floor(value + 0.5))


def crafted_stats(crafted: dict) -> dict:
    """Reproduit ModuleCatalog._crafted_stats (R/G/B ou stats importées)."""
    if not crafted:
        return {}
    delay = int(crafted.get("delay", CRAFTED_DELAY))
    delay = delay if delay > 0 else CRAFTED_DELAY
    if all(key in crafted for key in ("damage", "range", "bulletsCount")):
        return {
            "price": int(crafted.get("price", 0)),
            "HP": int(crafted.get("HP", 0)),
            "damage": int(crafted.get("damage", 0)),
            "range": int(crafted.get("range", 0)),
            "bulletsCount": int(crafted.get("bulletsCount", 0)),
            "delay": delay,
            "control": 0,
            "fuel": 0,
            "capacity": 0,
            "engineersUsed": int(crafted.get("engineersUsed", 0)),
        }
    red = int(crafted.get("R", 0))
    green = int(crafted.get("G", 0))
    blue = int(crafted.get("B", 0))
    total = red + green + blue
    if total <= 0:
        return {}
    return {
        "price": 4 * total,
        "HP": 5 + 2 * total,
        "damage": red + 1,
        "range": 95 + 25 * green,
        "bulletsCount": blue,
        "delay": delay,
        "control": 0,
        "fuel": 0,
        "capacity": 0,
        "engineersUsed": total,
    }


def _module_stats(module: dict, catalog: dict) -> dict:
    """Statistiques résolues comme ShipStats._resolve_stats/ModuleCatalog."""
    raw = module.get("stats")
    if isinstance(raw, dict) and raw:
        return raw
    type_id = int(module["type_id"])
    if type_id == 50:
        level = int(module["level"])
        if level < 1 or level > CRAFTED_MAX_LEVEL:
            return {}
        return crafted_stats(module.get("crafted") or {})
    return stats_for(catalog, type_id, int(module["level"]))


def evaluate_ship(modules: list[dict], catalog: dict) -> dict:
    """Reproduit ShipStats.evaluate pour des modules posés sur la grille.

    Chaque module : {id, type_id, level, cell: (x, y), crafted ou stats
    optionnels}. Le DPS suit la cadence réelle : recharge minimale 10 images,
    balles d'une salve espacées de 10 images, dégâts de synergie arrondis à
    l'entier, remise Feu concentré après le plancher, bonus de cadence CABIN_1
    et faisceau chargé du Laser prolongé jusqu'au niveau 20. Les synergies
    suivent ShipStats.synergy_bonuses.
    """
    resolved: list[tuple[dict, dict]] = []
    for m in modules:
        st = _module_stats(m, catalog)
        if st:
            resolved.append((m, st))
    by_cell = {(m["cell"][0], m["cell"][1]): m for m, _ in resolved}
    by_id: dict[str, dict] = {}
    active: dict[str, set[str]] = {}
    for m, _ in resolved:
        entry = by_id.setdefault(m["id"], {"damage": 1.0, "delay": 1.0, "range": 1.0, "hp": 1.0})
        cx, cy = m["cell"]
        if m["type_id"] in SHOOTER_TYPES:
            same = False
            fuel = False
            for dx, dy in NEIGHBORS:
                other = by_cell.get((cx + dx, cy + dy))
                if not other:
                    continue
                if other["type_id"] == m["type_id"]:
                    same = True
                    active.setdefault("focused_fire", set()).update({m["id"], other["id"]})
                if other["type_id"] in FUEL_TYPES:
                    fuel = True
                    active.setdefault("reactor_link", set()).update({m["id"], other["id"]})
            if same:
                entry["damage"] *= 1.10
                entry["delay"] *= 0.90
            if fuel:
                entry["range"] *= 1.15
        elif m["type_id"] in SHIELD_TYPES:
            shield_partner = False
            for dx, dy in NEIGHBORS:
                other = by_cell.get((cx + dx, cy + dy))
                if other and other["type_id"] in SHIELD_TYPES:
                    shield_partner = True
                    active.setdefault("shield_net", set()).update({m["id"], other["id"]})
            if shield_partner:
                entry["hp"] *= 1.15

    dps = 0.0
    multi_dps = 0.0
    burst = 0.0
    hull = 0.0
    shield_hp = 0.0
    shield_count = 0
    fuel_units = 0.0
    shield_reduction = 0.0
    speed_mult = 1.0
    cost = 0
    range_max = 0.0
    firerate = sum(1 for m, _ in resolved if m["type_id"] == 1)
    for m, st in resolved:
        bonus = by_id.get(m["id"], {"damage": 1.0, "delay": 1.0, "range": 1.0, "hp": 1.0})
        hp = int(math.ceil(float(st.get("HP", 0)) * bonus["hp"]))
        hull += hp
        cost += int(st.get("price", 0) or 0)
        tid = m["type_id"]
        if tid in SHIELD_TYPES:
            shield_hp += hp
            shield_count += 1
            range_max = max(range_max, float(st.get("range", 0)) * bonus["range"])
        if tid == 2:
            shield_reduction += 0.25
        elif tid == 3:
            speed_mult *= 1.3
        fuel_units += float(st.get("fuel", 0) or 0)
        if tid in SHOOTER_TYPES:
            base_damage = float(st.get("damage", 0) or 0)
            if base_damage <= 0:
                continue
            damage_value = max(1.0, float(round_half_up(base_damage * bonus["damage"])))
            base_delay = float(st.get("delay", 90))
            delay_scale = bonus["delay"]
            range_max = max(range_max, float(st.get("range", 0)) * bonus["range"])
            bullets = max(1, int(st.get("bulletsCount", 1)))
            pellets = max(1, int(st.get("pellets", 1)))
            chain = max(1, int(st.get("chain", 1)))
            cooldown = _cooldown_frames(base_delay, delay_scale, firerate)
            if tid == 15 and m["level"] >= CHARGED_LASER_MIN_LEVEL:
                step = max(0, min(CHARGED_LASER_MAX_STEP, m["level"] - CHARGED_LASER_MIN_LEVEL))
                beam_frames = CHARGED_LASER_BEAM_BASE_FRAMES + step * CHARGED_LASER_BEAM_STEP_FRAMES
                ticks = int(math.ceil(beam_frames / CHARGED_LASER_TICK_FRAMES))
                beam_damage = max(1.0, float(round_half_up(damage_value * 0.5)))
                cycle = (CHARGED_LASER_CHARGE_FRAMES + beam_frames + cooldown) / 60.0
                weapon_dps = beam_damage * ticks / max(cycle, 0.01)
                dps += weapon_dps
                multi_dps += weapon_dps
                burst += beam_damage * ticks
                continue
            interval = _volley_interval_frames(delay_scale, firerate)
            cycle_frames = cooldown + (bullets - 1) * interval
            volley = damage_value * bullets * pellets
            weapon_dps = volley / max(cycle_frames / 60.0, 0.001)
            dps += weapon_dps
            multi_dps += weapon_dps * (chain if tid == 62 else 1.0)
            burst += volley
    shield_reduction = min(0.75, shield_reduction)
    return {
        "dps": round(dps, 2),
        "multiDps": round(multi_dps, 2),
        "burst": round(burst, 2),
        "power": int(round(dps * 10.0 + burst * 2.0)),
        "hull": int(round(hull)),
        "shield": int(round(shield_hp)),
        "resistance": int(round(hull)),
        "shieldReductionPercent": int(round(shield_reduction * 100)),
        "speedPercent": int(round(speed_mult * 100)),
        "fuelEndurance": round(fuel_units / ENGINE_BURN_PER_SECOND, 1),
        "range": round(range_max, 2),
        "shieldRange": round(range_max, 2) if shield_count > 0 else 0.0,
        "cost": cost,
        "synergies": sorted(active.keys()),
        "modules": len(resolved),
    }


def tier_profile(name: str, description: str, modules: list[dict]) -> dict:
    return {"name": name, "description": description, "modules": modules}


def build_profiles() -> list[dict]:
    return [
        tier_profile(
            "Défensif équilibré",
            "1 SHIELD2 niv. 1 et 2 SHIELD niv. 4 en réseau (Bouclier en réseau), "
            "2 RIFFLE niv. 3 adjacents (Feu concentré), 1 FUEL niv. 3",
            [
                {"id": "s2", "type_id": 40, "level": 1, "cell": (0, 0)},
                {"id": "sh1", "type_id": 20, "level": 4, "cell": (1, 0)},
                {"id": "sh2", "type_id": 20, "level": 4, "cell": (0, 1)},
                {"id": "r1", "type_id": 10, "level": 3, "cell": (2, 0)},
                {"id": "r2", "type_id": 10, "level": 3, "cell": (3, 0)},
                {"id": "fuel", "type_id": 5, "level": 3, "cell": (2, 1)},
            ]),
        tier_profile(
            "Offensif verre-canon",
            "3 RIFFLE niv. 6 adjacents (Feu concentré), 1 SCATTER niv. 6, 1 FUEL niv. 1",
            [
                {"id": "r1", "type_id": 10, "level": 6, "cell": (0, 0)},
                {"id": "r2", "type_id": 10, "level": 6, "cell": (1, 0)},
                {"id": "r3", "type_id": 10, "level": 6, "cell": (2, 0)},
                {"id": "scatter", "type_id": 61, "level": 6, "cell": (4, 0)},
                {"id": "fuel", "type_id": 5, "level": 1, "cell": (4, 1)},
            ]),
        tier_profile(
            "Feu concentré + réseau",
            "3 RIFFLE niv. 6 en ligne (Feu concentré), 2 SHIELD niv. 6 adjacents "
            "(Bouclier en réseau), 1 FUEL niv. 6 adjacent au dernier RIFFLE",
            [
                {"id": "r1", "type_id": 10, "level": 6, "cell": (0, 0)},
                {"id": "r2", "type_id": 10, "level": 6, "cell": (1, 0)},
                {"id": "r3", "type_id": 10, "level": 6, "cell": (2, 0)},
                {"id": "s1", "type_id": 20, "level": 6, "cell": (0, 1)},
                {"id": "s2", "type_id": 20, "level": 6, "cell": (1, 1)},
                {"id": "fuel", "type_id": 5, "level": 6, "cell": (2, 1)},
            ]),
    ]


def module_rows(catalog: dict, ship: dict, modules_data: dict) -> list[dict]:
    rows = []
    for tid in ALL_TYPES:
        entry = ship.get("types", {}).get(str(tid), {})
        name = str(entry.get("nameKey", str(tid)))
        s1 = stats_for(catalog, tid, 1)
        s10 = stats_for(catalog, tid, 10)
        crafted = tid == 50
        special = bool(entry.get("special")) or (not s1 and not crafted)
        premium = bool(modules_data.get("types", {}).get(str(tid), {}).get("premium", False))
        row = {
            "type": tid,
            "name": name,
            "category": category_of(tid),
            "premium": premium,
            "special": special,
            "crafted": crafted,
            "priceL1": int(s1["price"]) if s1 and "price" in s1 else None,
            "priceL10": int(s10["price"]) if s10 and "price" in s10 else None,
            "hpL1": int(s1["HP"]) if s1 and "HP" in s1 else None,
            "hpL10": int(s10["HP"]) if s10 and "HP" in s10 else None,
            "rangeL10": float(s10["range"]) if s10 and "range" in s10 else None,
            "chainL1": int(s1.get("chain", 1)) if s1 else None,
        }
        if tid in SHOOTER_TYPES and s1 and s10 and not crafted:
            d1 = evaluate_ship([{"id": "w", "type_id": tid, "level": 1, "cell": (0, 0)}], catalog)
            d10 = evaluate_ship([{"id": "w", "type_id": tid, "level": 10, "cell": (0, 0)}], catalog)
            row["dpsL1"] = d1["dps"]
            row["dpsL10"] = d10["dps"]
            row["multiDpsL10"] = d10["multiDps"]
            row["dpsPerPriceL10"] = round(d10["dps"] / max(row["priceL10"], 1), 2)
        else:
            row["dpsL1"] = None
            row["dpsL10"] = None
            row["multiDpsL10"] = None
            row["dpsPerPriceL10"] = None
        if tid in SHIELD_TYPES and s10 and row["priceL10"]:
            row["hpPerPriceL10"] = round(row["hpL10"] / max(row["priceL10"], 1), 2)
        else:
            row["hpPerPriceL10"] = None
        if tid in FUEL_TYPES and s10:
            row["fuelL10"] = float(s10.get("fuel", 0) or 0)
            row["enduranceL10"] = round(row["fuelL10"] / ENGINE_BURN_PER_SECOND, 1)
        else:
            row["fuelL10"] = None
            row["enduranceL10"] = None
        rows.append(row)
    return rows


def build_level_rows(audit: list[dict]) -> list[dict]:
    rows = []
    for item in audit:
        presence = item.get("presence", {})
        role_counts = item.get("roleCounts", {}) or {}
        roles = {role: max(0, int(role_counts.get(role, 0) or 0))
                 for role in ROLE_IDS}
        role_total = sum(roles.values())
        role_load = sum(roles[role] * ROLE_WEIGHTS[role] for role in ROLE_IDS)
        load = (
            int(item.get("plannedEnemies", 0) or 0) * 0.35
            + int(item.get("waveCount", 0) or 0) * 1.5
            + int(item.get("initialSpies", 0) or 0) * 2.0
            + (5.0 if presence.get("big") else 0.0)
            + (2.0 if presence.get("middle") else 0.0)
            + (1.0 if presence.get("small") else 0.0)
            + int(item.get("bossParts", 0) or 0) * 1.5
            + int(item.get("bossSideParts", 0) or 0) * 0.8
            + int(item.get("beamCount", 0) or 0) * 0.6
            + int(item.get("rayCount", 0) or 0) * 0.8
            + (6.0 if int(item.get("bossParts", 0) or 0) > 0 else 0.0)
            + role_load
        )
        level_index = int(item.get("level", 0))
        reward = int(item.get("reward", 0) or 0)
        boss_reward_bonus = int(item.get("bossRewardBonus", 0) or 0)
        effective_reward = reward + boss_reward_bonus
        late_bonus = reward_late_bonus(level_index)
        rows.append({
            "level": level_index,
            "y": int(item["y"]),
            "number": level_index + 1,
            "seed": item.get("seed", 0),
            "terrainFingerprint": item.get("terrainFingerprint", 0),
            "reward": reward,
            "waves": int(item.get("waveCount", 0) or 0),
            "plannedEnemies": int(item.get("plannedEnemies", 0) or 0),
            "spies": int(item.get("initialSpies", 0) or 0),
            "roleFast": roles["fast"],
            "roleTank": roles["tank"],
            "roleRanged": roles["ranged"],
            "roleSupport": roles["support"],
            "roleTotal": role_total,
            "roleLoad": round(role_load, 2),
            "small": bool(presence.get("small")),
            "middle": bool(presence.get("middle")),
            "big": bool(presence.get("big")),
            "bossParts": int(item.get("bossParts", 0) or 0),
            "bossSideParts": int(item.get("bossSideParts", 0) or 0),
            "hasBoss": int(item.get("bossParts", 0) or 0) > 0,
            "beams": int(item.get("beamCount", 0) or 0),
            "rays": int(item.get("rayCount", 0) or 0),
            "bossStages": int(item.get("bossStages", 0) or 0),
            "bossStageReached": int(item.get("bossStageReached", 0) or 0),
            "bossTelegraphFrames": int(item.get("bossTelegraphFrames", 0) or 0),
            "bossStrikeCount": int(item.get("bossStrikeCount", 0) or 0),
            "bossVulnerabilityFrames": int(item.get("bossVulnerabilityFrames", 0) or 0),
            "bossRewardBonus": boss_reward_bonus,
            "bossRewardGranted": int(item.get("bossRewardGranted", 0) or 0),
            "effectiveReward": effective_reward,
            "rolesAssigned": bool(item.get("rolesAssigned", False)),
            "bossPhases": bool(item.get("bossPhases", False)),
            "bossTelegraphs": bool(item.get("bossTelegraphs", False)),
            "bossVulnerability": bool(item.get("bossVulnerability", False)),
            "bossRewards": bool(item.get("bossRewards", False)),
            "resources": int(item.get("resourceCount", 0) or 0),
            "auditOk": bool(item.get("ok", False)),
            "rewardInExpectedRange": bool(
                16 + level_index + level_index // 10 + late_bonus <= reward
                <= 23 + level_index + level_index // 10 + late_bonus),
            "loadScore": round(load, 2),
            "rewardPerLoad": round(effective_reward / max(load, 1.0), 3),
        })
    return rows


def simulation_aggregate(strategy_map: dict, ids: list[str]) -> dict:
    pressures = [float(strategy_map[i]["pressure"]) for i in ids]
    clears = [float(strategy_map[i]["clearSeconds"]) for i in ids]
    margins = [float(strategy_map[i]["margin"]) for i in ids]
    pressure = statistics.median(pressures)
    clear = statistics.median(clears)
    margin = statistics.median(margins)
    return {
        "pressure": round(pressure, 3),
        "clearSeconds": round(clear, 1),
        "margin": round(margin, 3),
        "difficulty": round(difficulty(pressure, clear), 3),
        "pressureMin": round(min(pressures), 3),
        "pressureMax": round(max(pressures), 3),
        "spread": round(max(pressures) / max(min(pressures), 0.001), 2),
    }


def enrich_simulation_rows(levels: list[dict], sim_doc: dict,
                           overrides: dict) -> list[dict]:
    sim_levels = {int(item["level"]): item for item in sim_doc["levels"]}
    ids = [str(item["id"]) for item in sim_doc["strategies"]]
    if len(sim_levels) != len(levels) or len(set(ids)) != 4:
        raise ValueError(
            "docs/balance-simulations.json : 128 niveaux et 4 stratégies attendus")
    for row in levels:
        item = sim_levels.get(row["level"])
        if item is None:
            raise ValueError(f"simulation absente pour le niveau {row['level']}")
        current = simulation_aggregate(item["strategies"], ids)
        baseline = simulation_aggregate(item["baselineStrategies"], ids)
        override = overrides.get(str(row["level"]), {})
        tags = list(override.get("tags", []))
        row.update({
            "simEnvironment": item.get("environment", ""),
            "simTotalHp": int(round(float(item.get("totalHp", 0.0)))),
            "simBaselineDifficulty": round(baseline["difficulty"], 2),
            "simDifficulty": round(current["difficulty"], 2),
            "simPressure": current["pressure"],
            "simClearSeconds": current["clearSeconds"],
            "simMargin": current["margin"],
            "balanceTags": ";".join(tags),
            "simPressureByStrategy": {
                sid: round(float(item["strategies"][sid]["pressure"]), 3)
                for sid in ids},
            "simClearByStrategy": {
                sid: round(float(item["strategies"][sid]["clearSeconds"]), 1)
                for sid in ids},
            "simMetrics": current,
            "simBaselineMetrics": baseline,
        })
    return levels


def build_simulation_summary(sim_doc: dict, levels: list[dict],
                             overrides: dict) -> dict:
    ids = [str(item["id"]) for item in sim_doc["strategies"]]
    sim_by_level = {int(item["level"]): item for item in sim_doc["levels"]}
    before = [float(r["simBaselineMetrics"]["difficulty"]) for r in levels]
    after = [float(r["simMetrics"]["difficulty"]) for r in levels]
    hard_before = [r["number"] for r in levels
                   if float(r["simBaselineMetrics"]["difficulty"]) > SIM_HARD_THRESHOLD]
    hard_after = [r["number"] for r in levels
                  if float(r["simMetrics"]["difficulty"]) > SIM_HARD_THRESHOLD]
    easy_before = [r["number"] for r in levels
                   if r["level"] >= SIM_LATE_START
                   and float(r["simBaselineMetrics"]["difficulty"]) < SIM_EASY_THRESHOLD]
    easy_after = [r["number"] for r in levels
                  if r["level"] >= SIM_LATE_START
                  and float(r["simMetrics"]["difficulty"]) < SIM_EASY_THRESHOLD]
    tags_by_number = {r["number"]: str(r.get("balanceTags", "")) for r in levels}
    triples_raw, pairs_raw = repetition_groups(sim_doc)
    repeated = [
        {"pattern": group["pattern"],
         "levels": [index + 1 for index in group["levels"]],
         "variations": [index + 1 for index in group["levels"][1:]
                        if "variation" in tags_by_number.get(index + 1, "")]}
        for group in triples_raw]
    variation_levels = [r["number"] for r in levels
                        if "variation" in tags_by_number[r["number"]]]
    repeated_numbers = {n for group in repeated for n in group["levels"][1:]}
    repetitive_pairs = [
        {"pattern": group["pattern"],
         "levels": [int(index) + 1 for index in group["levels"]]}
        for group in pairs_raw]
    unresolved_repetitive = [
        r["number"] for r in levels if r["number"] in repeated_numbers
        and "variation" not in tags_by_number[r["number"]]]
    corrections = []
    for key in sorted(overrides, key=lambda value: int(value)):
        level_index = int(key)
        override = overrides[key]
        row = next(r for r in levels if r["level"] == level_index)
        corrections.append({
            "level": level_index,
            "number": level_index + 1,
            "enemyHpScale": float(override.get("enemyHpScale", 1.0)),
            "enemyDamageScale": float(override.get("enemyDamageScale", 1.0)),
            "bossHpScale": float(override.get("bossHpScale", 1.0)),
            "tags": list(override.get("tags", [])),
            "baselineDifficulty": row["simBaselineMetrics"]["difficulty"],
            "difficulty": row["simMetrics"]["difficulty"],
            "baselinePressure": row["simBaselineMetrics"]["pressure"],
            "pressure": row["simPressure"],
            "baselineClearSeconds": row["simBaselineMetrics"]["clearSeconds"],
            "clearSeconds": row["simClearSeconds"],
        })
    strategy_medians = {}
    for sid in ids:
        strategy_medians[sid] = {
            "tier": round(statistics.median(
                float(sim_by_level[r["level"]]["strategies"][sid]["tier"])
                for r in levels), 2),
            "dps": round(statistics.median(
                float(sim_by_level[r["level"]]["strategies"][sid]["dps"])
                for r in levels), 2),
            "resistance": int(round(statistics.median(
                float(sim_by_level[r["level"]]["strategies"][sid]["resistance"])
                for r in levels))),
            "pressure": round(statistics.median(
                float(sim_by_level[r["level"]]["strategies"][sid]["pressure"])
                for r in levels), 3),
            "clearSeconds": round(statistics.median(
                float(sim_by_level[r["level"]]["strategies"][sid]["clearSeconds"])
                for r in levels), 1),
            "margin": round(statistics.median(
                float(sim_by_level[r["level"]]["strategies"][sid]["margin"])
                for r in levels), 3),
        }
    compact_levels = []
    for row in levels:
        compact_levels.append({
            "level": row["level"],
            "y": row["y"],
            "number": row["number"],
            "environment": row["simEnvironment"],
            "baselineDifficulty": row["simBaselineDifficulty"],
            "difficulty": row["simDifficulty"],
            "pressure": row["simPressure"],
            "clearSeconds": row["simClearSeconds"],
            "margin": row["simMargin"],
            "tags": [tag for tag in str(row.get("balanceTags", "")).split(";")
                     if tag],
            "strategyPressure": row["simPressureByStrategy"],
            "strategyClearSeconds": row["simClearByStrategy"],
        })
    return {
        "strategies": sim_doc["strategies"],
        "model": sim_doc.get("model", {}),
        "source": "docs/balance-simulations.json",
        "thresholds": {
            "hard": SIM_HARD_THRESHOLD,
            "easy": SIM_EASY_THRESHOLD,
            "lateStartLevel": SIM_LATE_START,
            "referenceSeconds": SIM_DIFFICULTY_REFERENCE_SECONDS,
        },
        "baselineStats": {
            "min": round(min(before), 2),
            "median": round(statistics.median(before), 2),
            "max": round(max(before), 2),
        },
        "currentStats": {
            "min": round(min(after), 2),
            "median": round(statistics.median(after), 2),
            "max": round(max(after), 2),
        },
        "tooHardBefore": hard_before,
        "tooHardAfter": hard_after,
        "tooEasyBefore": easy_before,
        "tooEasyAfter": easy_after,
        "repetitiveGroups": repeated,
        "repetitivePairs": repetitive_pairs,
        "repetitivePairCount": len(repetitive_pairs),
        "repetitiveDefinition": (
            "Les groupes de 3 occurrences ou plus (même archétype tous les 30 niveaux) "
            "sont traités comme répétition excessive et variés ; les paires partagées "
            "sont des résiduelles documentées, non comptées comme répétitions triples."
        ),
        "variationLevels": variation_levels,
        "unresolvedRepetitive": unresolved_repetitive,
        "corrections": corrections,
        "strategyMedians": strategy_medians,
        "levels": compact_levels,
    }


def main() -> int:
    audit_doc = read_json("docs/audit/levels.json")
    levels_data = read_json("Data/levels.json")
    ship = read_json("Data/ship_modules.json")
    catalog = build_catalog_stats(ship)
    modules_data = read_json("Data/modules.json")
    levels = build_level_rows(audit_doc["levels"])
    sim_doc = read_json("docs/balance-simulations.json")
    balance_overrides = (levels_data.get("balance") or {}).get("overrides") or {}
    levels = enrich_simulation_rows(levels, sim_doc, balance_overrides)
    sim_summary = build_simulation_summary(sim_doc, levels, balance_overrides)
    hard_corrections = [c for c in sim_summary["corrections"] if "difficile" in c["tags"]]
    easy_corrections = [c for c in sim_summary["corrections"] if "facile" in c["tags"]]
    variation_corrections = [c for c in sim_summary["corrections"]
                             if "variation" in c["tags"]]
    hard_numbers = [int(c["number"]) for c in hard_corrections]
    hard_peaks = ", ".join(str(c["number"]) for c in sorted(
        hard_corrections,
        key=lambda c: (-float(c["baselineDifficulty"]), int(c["number"])))[:3]) or "aucun"
    hard_range = f"{min(hard_numbers)} à {max(hard_numbers)}" if hard_numbers else "aucun"
    hard_floor = str(SIM_HARD_SCALE_FLOOR).replace(".", ",")
    easy_levels_text = ", ".join(str(c["number"]) for c in sorted(
        easy_corrections, key=lambda c: int(c["number"]))) or "aucun"
    modules = module_rows(catalog, ship, modules_data)
    profiles = build_profiles()
    cumulative = []
    cumulative_base = []
    running = int(levels_data.get("economy", {}).get("startCrystals", 0))
    running_base = running
    for row in levels:
        running += row["effectiveReward"]
        running_base += row["reward"]
        cumulative.append(running)
        cumulative_base.append(running_base)
    raw_stage_specs = audit_doc.get("bossStageSpecs", [])
    if not raw_stage_specs:
        raise ValueError("docs/audit/levels.json : bossStageSpecs absent")
    boss_stages = []
    for raw_spec in raw_stage_specs:
        spec = dict(raw_spec or {})
        boss_stages.append({
            "stage": int(spec.get("stage", 0)),
            "name": str(spec.get("name", "")),
            "kind": str(spec.get("kind", "")),
            "threshold": float(spec.get("threshold", 0.0)),
            "strikes": int(spec.get("strikeCount", spec.get("strikes", 0))),
            "radius": float(spec.get("strikeRadius", spec.get("radius", 0.0))),
            "telegraphFrames": int(spec.get("telegraphFrames", 0)),
            "impactFrames": int(spec.get("impactFrames", 0)),
            "vulnerabilityFrames": int(spec.get("vulnerabilityFrames", 0)),
            "vulnerabilityBonus": float(spec.get("vulnerabilityBonus", 0.0)),
            "cooldown": int(spec.get("cooldown", 0)),
            "damageScale": float(spec.get("damageScale", 0.0)),
        })
    reward_min = reward_min_levels()
    for profile in profiles:
        raw_modules = profile["modules"]
        spaced = [{**m, "cell": (index * 2, 0)} for index, m in enumerate(raw_modules)]
        profile["baseDps"] = evaluate_ship(spaced, catalog)["dps"]
        profile.update(evaluate_ship(raw_modules, catalog))
        affordable = next((i + 1 for i, budget in enumerate(cumulative)
                           if budget >= profile["cost"]), None)
        unlock_level = max([max(0, reward_min.get(m["type_id"], 0))
                            for m in raw_modules] or [0])
        profile["affordableFromLevel"] = affordable
        profile["unlockMinLevel"] = unlock_level
        profile["minLevel"] = max(affordable or 128, unlock_level)
        profile["dpsPer100Crystals"] = round(
            profile["dps"] / max(profile["cost"], 1) * 100.0, 2)
        profile["hullPer100Crystals"] = round(
            profile["resistance"] / max(profile["cost"], 1) * 100.0, 2)
        del profile["modules"]

    budgets = []
    for target in (1, 16, 32, 48, 64, 80, 96, 112, 128):
        level_row = levels[target - 1]
        budgets.append({
            "throughLevel": target,
            "cumulativeRewards": cumulative[target - 1],
            "cumulativeLevelRewards": cumulative_base[target - 1],
            "levelLoad": level_row["loadScore"],
            "levelReward": level_row["reward"],
            "levelBossBonus": level_row["bossRewardBonus"],
            "levelEffectiveReward": level_row["effectiveReward"],
        })

    loads = [r["loadScore"] for r in levels]
    median = statistics.median(loads)
    by_load = sorted(levels, key=lambda r: r["loadScore"])
    easiest = by_load[:12]
    hardest = list(reversed(by_load[-12:]))
    low_reward = sorted(levels, key=lambda r: r["rewardPerLoad"])[:10]
    high_reward = sorted(levels, key=lambda r: r["rewardPerLoad"], reverse=True)[:10]
    boss_levels = [r for r in levels if r["hasBoss"]]
    no_boss = [r["number"] for r in levels if not r["hasBoss"]]
    role_totals = {role: sum(r[ROLE_FIELDS[role]] for r in levels)
                   for role in ROLE_IDS}
    role_level_counts = {role: sum(1 for r in levels if r[ROLE_FIELDS[role]] > 0)
                         for role in ROLE_IDS}
    role_first_levels = {
        role: next((r["number"] for r in levels if r[ROLE_FIELDS[role]] > 0), None)
        for role in ROLE_IDS}
    levels_without_role = [r["number"] for r in levels if r["roleTotal"] == 0]
    levels_with_all_roles = sum(
        1 for r in levels if all(r[ROLE_FIELDS[role]] > 0 for role in ROLE_IDS))
    role_heavy_levels = sorted(levels, key=lambda r: r["roleLoad"], reverse=True)[:10]
    role_load_total = round(sum(r["roleLoad"] for r in levels), 2)
    easy_threshold = round(median * 0.7, 2)
    hard_threshold = round(median * 1.45, 2)
    flagged_easy = [r["number"] for r in levels if r["loadScore"] < easy_threshold]
    flagged_hard = [r["number"] for r in levels if r["loadScore"] > hard_threshold]
    audit_errors = [r["number"] for r in levels if not r["auditOk"]]
    reward_out_of_range = [r["number"] for r in levels if not r["rewardInExpectedRange"]]
    weapons = [m for m in modules if m["category"] == "arme" and not m["premium"]
               and not m["crafted"] and m["dpsPerPriceL10"] is not None]
    best_eff = max(weapons, key=lambda m: m["dpsPerPriceL10"]) if weapons else None
    worst_eff = min(weapons, key=lambda m: m["dpsPerPriceL10"]) if weapons else None
    laser = next((m for m in modules if m["type"] == 15), None)
    laser20 = evaluate_ship([{"id": "w", "type_id": 15, "level": 20, "cell": (0, 0)}], catalog)
    best_shield = max((m for m in modules if m["category"] == "bouclier"
                       and not m["premium"] and m["hpPerPriceL10"] is not None),
                      key=lambda m: m["hpPerPriceL10"], default=None)
    effective_total = sum(r["effectiveReward"] for r in levels)
    reward_total = sum(r["reward"] for r in levels)
    late_bonus_total = sum(reward_late_bonus(r["level"]) for r in levels)
    base_total = reward_total - late_bonus_total
    upgrade_costs = parse_ship_upgrade_costs()
    upgrade_total = sum(upgrade_costs)
    upgrade_share = round(upgrade_total * 100.0 / max(effective_total, 1), 1)
    economy = {
        "startCrystals": int(levels_data.get("economy", {}).get("startCrystals", 0)),
        "baseRewardTotal": base_total,
        "rewardTotalWithLate": reward_total,
        "bossRewardBonusTotal": sum(r["bossRewardBonus"] for r in levels),
        "lateRewardBonusStart": REWARD_LATE_START,
        "lateRewardBonusStep": REWARD_LATE_STEP,
        "lateRewardBonusTotal": late_bonus_total,
        "effectiveRewardTotal": effective_total,
        "shipUpgradeCosts": upgrade_costs,
        "shipUpgradeTotal": upgrade_total,
        "shipUpgradeSharePercent": upgrade_share,
        "premiumExcluded": True,
        "nukeLevel3Reachable": True,
        "tailAwardReachability": (
            "corrigée : roll_award étale le tirage quadratique sur n² valeurs ; "
            "HEAL (56), CALL (57) et NUKE (55) sont tirables"
        ),
    }
    summary = {
        "generated": date.today().isoformat(),
        "sourceFingerprint": source_fingerprint(),
        "sources": list(BALANCE_SOURCES),
        "variant": VARIANT,
        "levelCount": len(levels),
        "auditErrors": audit_errors,
        "rewardOutOfExpectedRange": reward_out_of_range,
        "loadMedian": round(median, 2),
        "loadMin": min(loads),
        "loadMax": max(loads),
        "flaggedEasy": flagged_easy,
        "flaggedHard": flagged_hard,
        "easiest": easiest,
        "hardest": hardest,
        "lowRewardPerLoad": low_reward,
        "highRewardPerLoad": high_reward,
        "bossLevelCount": len(boss_levels),
        "noBossLevels": no_boss,
        "levelsWithSideParts": sum(1 for r in levels if r["bossSideParts"] > 0),
        "levelsRolesAssigned": sum(1 for r in levels if r["rolesAssigned"]),
        "levelsBossPhases": sum(1 for r in levels if r["bossPhases"]),
        "levelsBossTelegraphs": sum(1 for r in levels if r["bossTelegraphs"]),
        "levelsBossVulnerability": sum(1 for r in levels if r["bossVulnerability"]),
        "levelsBossRewards": sum(1 for r in levels if r["bossRewards"]),
        "bossStages": boss_stages,
        "bossRewardBonusTotal": sum(r["bossRewardBonus"] for r in levels),
        "bossRewardBonusMax": max((r["bossRewardBonus"] for r in levels), default=0),
        "effectiveRewardTotal": effective_total,
        "economy": economy,
        "roleWeights": ROLE_WEIGHTS,
        "roleTotals": role_totals,
        "roleLevelCounts": role_level_counts,
        "roleFirstLevels": role_first_levels,
        "levelsWithAnyRole": sum(1 for r in levels if r["roleTotal"] > 0),
        "levelsWithAllRoles": levels_with_all_roles,
        "levelsWithoutRole": levels_without_role,
        "roleLoadTotal": role_load_total,
        "roleHeavyLevels": role_heavy_levels,
        "budgets": budgets,
        "modules": modules,
        "profiles": profiles,
        "simulation": sim_summary,
        "rewardFormula": {
            "documentedInDataLevels": levels_data.get("rewards", {}).get("crystals"),
            "appliedInProgressRules": (
                "16 + rng.g() % 8 + level + level / 10 + max(0, (level - 63) / 4)"
            ),
            "lateBonusStart": REWARD_LATE_START,
            "lateBonusStep": REWARD_LATE_STEP,
            "lateBonusTotal": late_bonus_total,
            "boostNote": "ProgressRules.level_reward applique un boost volontaire ×~1,6 "
                         "par rapport à la formule d'origine documentée, plus un "
                         "supplément tardif de fin de campagne (+496 cristaux).",
        },
    }
    (ROOT / "docs" / "balance-matrix.json").write_text(
        json.dumps(summary, ensure_ascii=False, indent=2) + "\n", encoding="utf-8", newline="\n")
    fields = ["level", "y", "number", "seed", "terrainFingerprint", "reward", "waves",
              "plannedEnemies", "spies", "roleFast", "roleTank", "roleRanged",
              "roleSupport", "roleTotal", "roleLoad", "small", "middle", "big",
              "bossParts", "bossSideParts", "hasBoss", "beams", "rays",
              "bossStages", "bossStageReached", "bossTelegraphFrames", "bossStrikeCount",
              "bossVulnerabilityFrames", "bossRewardBonus", "bossRewardGranted",
              "effectiveReward", "rolesAssigned", "bossPhases", "bossTelegraphs",
              "bossVulnerability", "bossRewards", "resources", "auditOk",
              "rewardInExpectedRange", "loadScore", "rewardPerLoad",
              "simEnvironment", "simTotalHp", "simBaselineDifficulty",
              "simDifficulty", "simPressure", "simClearSeconds", "simMargin",
              "balanceTags"]
    with (ROOT / "docs" / "balance-matrix.csv").open("w", encoding="utf-8", newline="") as handle:
        writer = csv.DictWriter(handle, fieldnames=fields, extrasaction="ignore")
        writer.writeheader()
        writer.writerows(levels)

    lines = [
        "# Matrice d'équilibrage — Galaxy Siege: Reborn",
        "",
        f"Générée le {summary['generated']} par `python tools/balance_matrix.py`. "
        f"Empreinte des sources : `{summary['sourceFingerprint']}`. "
        "Sources réelles lues : `docs/audit/levels.json` (128 niveaux audités), "
        "`docs/balance-simulations.json` (simulation analytique 128 niveaux × 4 stratégies), "
        "`Data/levels.json` (économie, formules et corrections ciblées `balance.overrides`), "
        "`Data/modules.json`, `Data/ship_modules.json` (variante B, statistiques du jeu), "
        "`scripts/audit/balance_simulation.gd` (moteur de simulation), "
        "`scripts/progression/progress_rules.gd`, `scripts/ship/ship_stats.gd` "
        "(formules de combat et synergies reproduites), `scripts/game/level_manager.gd`, "
        "`scripts/game/enemy_level_config.gd` (assignation déterministe des rôles et échelles), "
        "`scripts/game/enemy_system.gd` et `scripts/game/boss_controller.gd` "
        "(application runtime des échelles) et `scripts/game/enemy_alien.gd` "
        "(télégraphes, statistiques et effets des rôles).",
        "",
        "## 1. Méthode et limites",
        "",
        "- **Coordonnées** : chaque niveau X est chargé à sa rangée réelle sur la carte "
        "(`MapModel.level_center_y`, `Data/levels.json > yBand`), jamais à y = 0 par défaut ; "
        "`y` est publié dans le JSON et le CSV. Graine = `X × 17 + y × 1825 + 266226`.",
        "- **Score de charge** : `ennemis prévus × 0,35 + vagues × 1,5 + espions × 2 + "
        "présence petite/moyenne/grande × 1/2/5 + pièces du boss × 1,5 + pièces "
        "latérales × 0,8 + faisceaux × 0,6 + rayons × 0,8 + bonus boss 6 + "
        "rôle rapide × 0,15 + rôle résistant × 0,70 + rôle à distance × 0,25 + "
        "rôle soutien × 0,35`. Les aliens à rôle remplacent un alien de leur taille : "
        "les 0,35 par ennemi prévu s'appliquent déjà à eux, le poids de rôle est un supplément.",
        "- **Portée** : indice de contenu, pas une simulation de combat complète. Les profils "
        "sont des constructions théoriques évaluées avec les formules exactes de `ShipStats` "
        "sur les statistiques réellement chargées (`Data/ship_modules.json`, variante B, "
        "plancher de PV du catalogue compris) et la cadence réelle (recharge minimale 10 "
        "images, balles d'une salve espacées de 10 images) ; la viabilité réelle en jeu "
        "reste à confirmer manuellement.",
        "- **Simulation multi-stratégies (phase 4)** : `scripts/audit/balance_simulation.gd` "
        "rejoue chaque niveau avec les vagues, PV, dégâts, rôles, boss et environnements "
        "réels de `LevelManager` / `EnemyLevelConfig` / `LevelEnvironment`, et quatre "
        "archétypes évalués avec le catalogue réel (`ShipStats.evaluate`). Hypothèses de "
        "modélisation explicites : 25 crédits d'amorçage (le budget réel de départ est 0), "
        "plafond de module `1 + niveau/3` (les déblocages réels passent par les "
        "récompenses), budget cumulé des récompenses, arrondi `ceil()` par ennemi "
        "(PV et dégâts avant rôle) et par partie du boss comme au runtime ; espions "
        "et cœur non mis à l'échelle. Un plafond de 130 unités par vague "
        "(`ENEMY_CAP`) ramène les échelles de menace (`threat`, `baseThreat`) au "
        "prorata `130 / effectif` quand la vague le dépasse ; les PV ne sont pas "
        "plafonnés. Modèle analytique déterministe (pas image par image) : "
        "il sert à repérer les écarts relatifs, pas à garantir une victoire en main.",
        f"- **Repères** : charge médiane **{median:.2f}**, minimum **{min(loads):.2f}**, "
        f"maximum **{max(loads):.2f}** ; {len(levels)} niveaux, "
        f"{len(audit_errors)} erreur(s) d'audit, "
        f"{len(reward_out_of_range)} récompense(s) hors plage attendue.",
        "- **Économie** : `Data/levels.json` documente la formule d'origine "
        "`10 + rand(7) + niveau/2 + niveau/10`, mais le code applique "
        f"`{summary['rewardFormula']['appliedInProgressRules']}` (boost volontaire ×~1,6 "
        "et supplément tardif). "
        "La matrice vérifie la plage réelle `16 + niveau + niveau/10` à "
        "`23 + niveau + niveau/10`, plus `max(0, (niveau - 63) // 4)`, et somme "
        "les récompenses effectives auditées "
        "(récompense de base + bonus de boss garanti `bossRewardBonus`), à partir de "
        f"`startCrystals = {int(levels_data.get('economy', {}).get('startCrystals', 0))}`. "
        "Les 0 à 2 cristaux des paliers franchis s'ajoutent en jeu et ne sont pas "
        "comptés dans ces budgets minimaux ; le ratio récompense/charge utilise la "
        "récompense effective garantie.",
        "",
        "## 2. Niveaux repérés",
        "",
        f"- **Sous la charge d'alerte basse ({easy_threshold})** : "
        f"{len(flagged_easy)} niveaux — {', '.join(map(str, flagged_easy)) or 'aucun'}.",
        f"- **Au-dessus de la charge d'alerte haute ({hard_threshold})** : "
        f"{len(flagged_hard)} niveaux — {', '.join(map(str, flagged_hard)) or 'aucun'}.",
        f"- **Boss complet (`bossParts > 0`)** : {len(boss_levels)} niveaux ; "
        f"sans boss : {', '.join(map(str, no_boss)) or 'aucun'}. "
        f"Pièces latérales présentes sur {summary['levelsWithSideParts']} niveaux.",
        f"- **Récompenses hors plage attendue** : "
        f"{', '.join(map(str, reward_out_of_range)) or 'aucune'}.",
        "",
        "### 12 niveaux les plus légers",
        "",
        "| Niveau | Vagues | Ennemis prévus | Espions | Pièces boss | Charge | Récompense |",
        "| ---: | ---: | ---: | ---: | ---: | ---: | ---: |",
    ]
    for r in easiest:
        lines.append(f"| {r['number']} | {r['waves']} | {r['plannedEnemies']} | {r['spies']} | "
                     f"{r['bossParts']} | {r['loadScore']:.2f} | {r['reward']} |")
    lines += ["", "### 12 niveaux les plus chargés", "",
              "| Niveau | Vagues | Ennemis prévus | Espions | Pièces boss | Charge | Récompense |",
              "| ---: | ---: | ---: | ---: | ---: | ---: | ---: |"]
    for r in hardest:
        lines.append(f"| {r['number']} | {r['waves']} | {r['plannedEnemies']} | {r['spies']} | "
                     f"{r['bossParts']} | {r['loadScore']:.2f} | {r['reward']} |")
    lines += ["", "### Récompenses par rapport à la charge", "",
              "- Plus faibles ratios récompense/charge : "
              + ", ".join(f"niveau {r['number']} ({r['reward']} cristaux, ratio {r['rewardPerLoad']:.2f})"
                         for r in low_reward) + ".",
              "- Plus forts ratios : "
              + ", ".join(f"niveau {r['number']} ({r['reward']} cristaux, ratio {r['rewardPerLoad']:.2f})"
                         for r in high_reward) + ".",
              "- Lecture : un faible ratio signale un niveau plus exigeant que sa récompense ; "
              "il ne faut pas y concentrer les pics de difficulté sans contrepartie.",
              "", "## 3. Budget cumulé réel (cristaux audités)", "",
              "| Jusqu'au niveau | Récompenses cumulées (base + boss) | Récompenses de niveau cumulées (hors boss, supplément inclus) | Charge du niveau | Récompense du niveau | Bonus boss |",
              "| ---: | ---: | ---: | ---: | ---: | ---: |"]
    for b in budgets:
        lines.append(f"| {b['throughLevel']} | {b['cumulativeRewards']} | "
                     f"{b['cumulativeLevelRewards']} | {b['levelLoad']:.2f} | "
                     f"{b['levelReward']} | {b['levelBossBonus']} |")
    lines += ["", "## 3 bis. Économie : coûts, récompenses et déblocages", "",
              f"- **Budget de campagne effectif** : {economy['effectiveRewardTotal']} cristaux "
              f"(base {economy['baseRewardTotal']}, supplément tardif "
              f"{economy['lateRewardBonusTotal']}, bonus de boss "
              f"{economy['bossRewardBonusTotal']} ; total des récompenses de niveau "
              f"{economy['rewardTotalWithLate']}).",
              f"- **Améliorations cosmétiques du vaisseau** : paliers payants 2 à 10 "
              f"`{economy['shipUpgradeCosts'][2:]}` → total "
              f"**{economy['shipUpgradeTotal']} cristaux**, soit "
              f"**{economy['shipUpgradeSharePercent']} %** du budget effectif "
              "(contre 5 250 cristaux = 40,5 % avant cette passe ; les paliers 80 et "
              "140 sont inchangés).",
              "- **Blocage corrigé — tirages de récompense** : l'ancien "
              "`round((g % n / n)^2 * n)` n'atteignait jamais l'index maximal et "
              "sautait plusieurs index hauts ; HEAL (56), dernier candidat trié, "
              "n'était jamais proposé, CALL (57) et NUKE (55) non plus en fin de "
              "liste. Le nouveau tirage conserve un seul `rng.g()`, étale la courbe "
              "quadratique sur n² valeurs et donne une probabilité non nulle à "
              "chaque candidat, tout en favorisant les petites fortunes.",
              "- **Blocage corrigé — NUKE niveau 3** : `AWARDS` plafonnait le NUKE "
              "(55) au niveau 2 alors que `ModuleCatalog.MAX_LEVELS` et le prix "
              "catalogue (100/300/600) prévoient le niveau 3 : il passe à maxLevel 3 "
              "et devient récompensable puis achetable à 600 cristaux.",
              "- **Modules premium exclus** : PLASMA (36) et cabines 1 à 3 restent "
              "hors des propositions et des achats en cristaux (IAP absent) ; aucun "
              "coût en cristaux ne les rend accessibles.",
              "", "## 4. Profils de vaisseaux simulés (formules ShipStats)", "",
              "| Profil | Construction | DPS de base | DPS avec synergies | DPS / 100 cristaux | "
              "Coque | Bouclier | Résistance | Carburant | Coût | "
              "Niveau minimal (budget et déblocage) |",
              "| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |"]
    for p in profiles:
        lines.append(
            f"| {p['name']} | {p['description']} | {p['baseDps']:.2f} | {p['dps']:.2f} | "
            f"{p['dpsPer100Crystals']:.2f} | {p['hull']} | {p['shield']} | {p['resistance']} | "
            f"{p['fuelEndurance']} s | {p['cost']} | {p['minLevel']} |")
    lines += ["", "Synergies actives et lecture :", ""]
    for p in profiles:
        lines.append(
            f"- **{p['name']}** : synergies {', '.join(p['synergies']) or 'aucune'} ; "
            f"réduction des dégâts {p['shieldReductionPercent']} %, vitesse {p['speedPercent']} %, "
            f"autonomie {p['fuelEndurance']} s, résistance par 100 cristaux "
            f"{p['hullPer100Crystals']:.2f}.")
    lines += ["", "- **Niveau minimal** : maximum entre le niveau où le budget cumulé couvre le coût "
              "et le `minLimit` de `progress_rules.gd` du module le plus tardif (SHIELD2 40, "
              "ALIENGUN 20, RAILGUN 60, SCATTER 80, TESLA 100).", ""]
    lines += ["Ces chiffres mesurent le rendement théorique, pas la victoire : les trois profils "
              "sont comparés à budget voisin (138 à 161 cristaux) et aucun ne domine les deux "
              "autres ; le profil offensif concentre les dégâts mais son autonomie et son "
              "bouclier limitent les longs niveaux ; "
              "le défensif absorbe davantage mais frappe moins fort ; la synergie Feu concentré "
              "(+10 % dégâts, recharge −10 % appliquée après le plancher de 10 images et espacement "
              "de salve à 9 images) récompense le placement adjacent sans rendre les autres armes "
              "inutiles ; son gain réel dépend de la cadence de l'arme. Une validation en partie "
              "réelle reste nécessaire.",
              "", "## 5. Modules, armes et rôles", "",
              "| Type | Nom | Catégorie | Statut | DPS niv. 1 | DPS niv. 10 | "
              "DPS/prix niv. 10 | PV niv. 1 | PV niv. 10 | Portée niv. 10 | Prix niv. 1 | Prix niv. 10 |",
              "| ---: | --- | --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |"]

    def fmt_num(value, digits: int = 0) -> str:
        if value is None:
            return "—"
        return f"{value:.{digits}f}" if digits else str(int(value))

    for m in modules:
        if m["premium"]:
            status = "premium (IAP absent)"
        elif m["crafted"]:
            status = "fabriqué (R/G/B)"
        elif m["special"]:
            status = "spécial (bouton unique)"
        else:
            status = "accessible"
        lines.append(
            f"| {m['type']} | {m['name']} | {m['category']} | {status} | "
            f"{fmt_num(m['dpsL1'], 2)} | {fmt_num(m['dpsL10'], 2)} | "
            f"{fmt_num(m['dpsPerPriceL10'], 2)} | {fmt_num(m['hpL1'])} | "
            f"{fmt_num(m['hpL10'])} | {fmt_num(m['rangeL10'])} | "
            f"{fmt_num(m['priceL1'])} | {fmt_num(m['priceL10'])} |")
    if best_eff and worst_eff:
        lines += ["", f"- Meilleur rendement DPS/prix accessible au niveau 10 : **{best_eff['name']}** "
                  f"({best_eff['dpsPerPriceL10']:.2f}).",
                  f"- Rendement accessible le plus faible : **{worst_eff['name']}** "
                  f"({worst_eff['dpsPerPriceL10']:.2f})."]
    if laser:
        lines.append(f"- **LASER chargé** : avec la cadence réelle (charge 36 images, tick de 6 images, "
                     f"recharge minimale 10 images), le niveau 10 (faisceau 42 images) donne "
                     f"**{laser['dpsL10']:.2f} DPS soutenu** et le niveau 20 (faisceau prolongé à "
                     f"102 images) **{laser20['dps']:.2f} DPS** ; ses PV très bas et sa portée "
                     "(630 px au niveau 20) restent ses contre-avantages.")
    if best_shield:
        lines.append(f"- **Bouclier** : meilleur rendement PV/prix au niveau 10 pour "
                     f"**{best_shield['name']}** ({best_shield['hpPerPriceL10']:.2f} PV par cristal).")
    lines += ["- Les modules premium (PLASMA 36, CABIN_1/2/3) restent visibles mais ne sont pas "
              "obtenables sans achat IAP ; ils sont exclus des classements de rendement jouable.",
              "- Les modules spéciaux 55/56/57 ont un prix et des PV réels par niveau (NUKE "
              "100/300/600 PV 20, HEAL 75 PV 15, CALL 100/300/600 PV 10×niveau) ; sans niveau 10 "
              "ni DPS soutenu, leurs colonnes hors niveau 1 valent `—`.",
              "- CRAFTED (type 50) est fabriqué : prix 4(R+G+B), PV 5+2(R+G+B), dégâts R+1, portée "
              "95+25G, balles B, recharge fixe 90 images, plafond 38 ingénieurs ; exemple testé "
              "R5 G1 B4 : prix 40, PV 23, dégâts 6, portée 120, 4 balles. Ses colonnes fixes valent `—`.",
              "- Les armes spécialisées (ROCKET mono-cible lourde, RAILGUN perforant, SCATTER en "
              "éventail, TESLA en chaîne) ne se comparent pas au seul DPS mono-cible ; la colonne "
              "`multiDpsL10` reste disponible dans le JSON.",
              "", "### Identité réelle des armes (combat actuel)", "",
              "| Type | Nom | Identité en jeu | Contre-avantage |",
              "| ---: | --- | --- | --- |",
              "| 10 | RIFFLE | Salves de 2 à 8 balles guidées, recharge 90→8 images (plancher 10), "
              "portée 135→225 px, cible la plus proche ; coût très faible, PV corrects. | "
              "Balles d'une salve espacées de 10 images : le DPS réel plafonne à 126 au niveau 20 "
              "(contre 1260 avec l'ancien calcul naïf) ; portée courte. |",
              "| 15 | LASER | Balle guidée rapide (vitesse ×2, étirée) aux niveaux 1-5, puis faisceau "
              "chargé perforant aux niveaux 6-20 (36 images de charge + 18→102 images de faisceau, "
              "moitié des dégâts par tick de 6 images), portée 210→630 px, cible les tireurs en premier. | "
              "PV très bas (5→55), DPS/prix faible aux bas niveaux, exige une cible maintenue pendant "
              "la charge ; la recharge de 8 images est plafonnée à 10. |",
              "| 30 | ROCKET | Roquette guidée lente (2,5→8) à très gros dégâts par tir (6→2040), recharge "
              "250→195 images, 4 redirections, cible le plus gros ennemi, portée 150→330 px. | "
              "Mono-cible sans dégâts de zone, lent contre les rapides, surpuissance perdue sur les "
              "petits ennemis ; c'est l'arme anti-boss lourde. |",
              "| 35 | ALIENGUN | Canon alien à balles rouges guidées, 2 à 9 projectiles par salve, dégâts "
              "par balle 2→122, portée 180→210 px, PV moyens ; récompense à partir du niveau 20 "
              "(auparavant absent de tous les déblocages). | Prix élevé (14→905), salves étalées de "
              "10 images par balle, portée moyenne, pas de ciblage particulier. |",
              "| 36 | PLASMA | Premium (achat IAP absent du remake) : 2 à 4 orbes par salve, dégâts très "
              "élevés par balle (10→612), portée 220→520 px, recharge 70→30 images. | Inaccessible sans "
              "IAP ; hors comparaison d'équilibrage jouable. |",
              "| 50 | CRAFTED | Statistiques R/G/B : dégâts R+1, projectiles B, portée 95+25G, PV 5+2(R+G+B), "
              "prix 4(R+G+B), recharge fixe 90 images, plafond 40 ingénieurs (niveau 38). | Ingénieurs "
              "limités (3 au départ, +1 par caisse d'ingénieur), salves étalées si B est élevé, PV bas. |",
              "| 60 | RAILGUN | Trait perforant rapide (vitesse 18, largeur 4) qui touche une fois chaque "
              "cible alignée jusqu'à sa portée (260→350 px), dégâts 8→972, recharge 160→50 images, "
              "récompense à partir du niveau 60. | Efficacité conditionnée à l'alignement ; DPS/prix "
              "faible avant les hauts niveaux, récompense tardive. |",
              "| 61 | SCATTER | Éventail de 3-4 plombs non guidés (dispersion 0,18 rad) à courte portée "
              "(110→230 px), 3-4× dégâts par tir (3→65), recharge 120→8 images, récompense niveau 80. | "
              "Exige le contact ou une grande cible pour placer tous les plombs, aucune poursuite ; "
              "le DPS affiché suppose tous les plombs au but. |",
              "| 62 | TESLA | Éclair instantané en chaîne (2 cibles, 3 dès le niveau 13, saut de 140 px), "
              "sans temps de vol, recharge 110→8 images, portée 170→290 px, dégâts 4→87, récompense "
              "niveau 100. | DPS mono-cible faible (522 au niveau 20 pour 1293 cristaux), la chaîne "
              "exige des cibles groupées ; récompense la plus tardive. |",
              "", "### Synergies effectives en jeu", "",
              "- **Feu concentré** (deux armes du même type adjacentes) : +10 % dégâts (arrondis à "
              "l'entier comme sur le module runtime) et −10 % de recharge appliquée après le plancher "
              "de 10 images ; l'espacement des balles d'une salve passe de 10 à 9 images. Le gain "
              "réel va d'environ 0 % (dégâts trop faibles pour changer après arrondi) à +22 % pour "
              "les armes lentes mono-tir.",
              "- **Liaison réacteur** (arme adjacente à un réservoir) : +15 % de portée réelle sur "
              "l'arme ; le réservoir ne reçoit aucun bonus.",
              "- **Bouclier en réseau** (deux boucliers adjacents, types 20/40 mélangeables) : +15 % PV "
              "sur les deux, retiré immédiatement si un partenaire meurt (`ShipController.recalc_stats`).",
              "- Les trois synergies sont appliquées aux modules vivants en jeu avec les mêmes "
              "multiplicateurs que `ShipStats` ; les configurations de départ et de démonstration "
              "n'en déclenchent aucune.",
              "", "## 6. Ennemis et boss", "",
              "- Présence dans les 128 niveaux : "
              f"petits {sum(1 for r in levels if r['small'])} niveaux, "
              f"moyens {sum(1 for r in levels if r['middle'])} niveaux, "
              f"grands {sum(1 for r in levels if r['big'])} niveaux, "
              f"espions {sum(r['spies'] for r in levels)} apparitions initiales.",
              f"- Boss complet : {len(boss_levels)} niveaux ; pièces latérales : "
              f"{summary['levelsWithSideParts']} niveaux ; "
              f"{sum(1 for r in levels if r['beams'] > 0)} avec faisceaux, "
              f"{sum(1 for r in levels if r['rays'] > 0)} avec rayons.",
              "- Boss les plus chargés (volume de pièces + faisceaux + rayons) : "
              + ", ".join(str(r["number"]) for r in sorted(
                  boss_levels, key=lambda r: r["loadScore"], reverse=True)[:10]) + ".",
              f"- Niveaux sans pièce de boss centrale : {', '.join(map(str, no_boss)) or 'aucun'} ; "
              "ils conservent des pièces latérales et doivent être rejoués pour confirmer "
              "qu'ils restent lisibles comme niveaux d'introduction.",
              "", "### Rôles d'ennemis (extension déterministe)", "",
              "Chaque vague remplace une partie de ses petits, moyens et grands aliens par "
              "un rôle de même taille, sans tirage RNG supplémentaire ; le niveau 0 reste "
              "sans rôle. Toutes les attaques de rôle sont précédées d'un télégraphe visuel.",
              "",
              "| Rôle | Profil | Premier niveau | Télégraphe | Ennemis prévus | Niveaux concernés | Poids de charge |",
              "| --- | --- | ---: | --- | ---: | ---: | ---: |"]
    for role in ROLE_IDS:
        first_level = role_first_levels[role]
        lines.append(
            f"| {ROLE_LABELS[role]} | `{ROLE_PROFILES[role]}` | "
            f"{first_level if first_level is not None else '—'} | "
            f"{ROLE_TELEGRAPHS[role]} | {role_totals[role]} | "
            f"{role_level_counts[role]} / 128 | {ROLE_WEIGHTS[role]:.2f} |")
    lines += [
        "",
        f"- Charge cumulée des rôles sur les 128 niveaux : **{role_load_total:.2f}** ; "
        f"{summary['levelsWithAnyRole']} niveaux avec au moins un rôle, "
        f"{levels_with_all_roles} avec les quatre rôles.",
        "- Niveaux sans aucun rôle : "
        + (", ".join(map(str, levels_without_role)) or "aucun") + ".",
                      "- Le rôle rapide (ruée télégraphiée de 32 images) punit l'immobilité et "
              "devient exposé (+25 % de dégâts subis) après une ruée manquée ; le "
              "résistant (42 images, blindage 20 %) résiste aux tirs faibles et entre en "
              "fureur sous 50 % de ses PV ; le rôle à distance (visée télégraphiée de "
              "42 images) tire à 150–280 px et préfère la cible la plus éloignée encore "
              "à portée ; le soutien (pulsation télégraphiée de 48 images) soigne 20 % "
              "des PV maximaux dans 170 px et surcharge les alliés soignés (+15 % de "
              "vitesse et de cadence pendant 90 images).",
              "", "### Paliers du boss, télégraphes, vulnérabilité et récompense (phase 3)", "",
              "- Trois paliers de combat par les PV du cœur : **assaut** (> 66 %), "
              "**pression** (≤ 66 %), **dernier souffle** (≤ 33 %). Chaque palier lance "
              "une vague d'attaques de zone télégraphiées (1, 2 puis 3 zones), d'une "
              "durée lisible de 54, 50 puis 46 images, avant un impact de zone.",
              "- Après chaque impact, le boss ouvre une fenêtre de vulnérabilité (120, 96 "
              "puis 72 images) : faisceaux, parties, rayons et bras sont suspendus et le "
              "cœur subit +50 %, +75 % puis +100 % de dégâts.",
              "- Récompense adaptée : bonus de base `4 + niveau / 8 + 1 si ≥ 4 faisceaux "
              "+ 1 si rayons` (commun à tous les niveaux), auquel s'ajoute +1 cristal par "
              "palier de combat franchi (0 à 2), crédité à la victoire.",
              "",
              "| Palier | Seuil PV | Zones | Rayon | Télégraphe | Vulnérabilité | Bonus cœur | "
              "Recharge après vulnérabilité | Dégâts (× dégâts de base) |",
              "| ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |"]
    for stage in boss_stages:
        lines.append(
            f"| {stage['stage']} {stage['name']} | ≤ {stage['threshold'] * 100:.0f} % | "
            f"{stage['strikes']} | {stage['radius']:.0f} px | "
            f"{stage['telegraphFrames']} images | {stage['vulnerabilityFrames']} images | "
            f"+{stage['vulnerabilityBonus'] * 100:.0f} % | {stage['cooldown']} images | "
            f"×{stage['damageScale']:.2f} |")
    lines += [
              "",
              f"- Audit comportemental des 128 niveaux : rôles assignés "
              f"{summary['levelsRolesAssigned']}/128, paliers franchis "
              f"{summary['levelsBossPhases']}/128, télégraphes → impacts "
              f"{summary['levelsBossTelegraphs']}/128, vulnérabilité avec armes figées "
              f"{summary['levelsBossVulnerability']}/128, récompenses de boss créditées "
              f"{summary['levelsBossRewards']}/128. Bonus de base cumulé : "
              f"**{summary['bossRewardBonusTotal']} cristaux** (maximum "
              f"{summary['bossRewardBonusMax']} par niveau, hors paliers franchis) ; "
              f"récompenses effectives garanties cumulées : "
              f"**{summary['effectiveRewardTotal']} cristaux** sur les 128 niveaux, "
              "auxquelles s'ajoutent 0 à 2 cristaux par niveau selon les paliers "
              "réellement franchis.",
        "", "### Niveaux à charge de rôles la plus élevée", "",
        "| Niveau | Rapide | Résistant | À distance | Soutien | Charge rôles | Charge totale |",
        "| ---: | ---: | ---: | ---: | ---: | ---: | ---: |"]
    for r in role_heavy_levels:
        lines.append(
            f"| {r['number']} | {r['roleFast']} | {r['roleTank']} | {r['roleRanged']} | "
            f"{r['roleSupport']} | {r['roleLoad']:.2f} | {r['loadScore']:.2f} |")
    lines += ["", "## 7. Recommandations d'équilibrage (à valider en jeu)", "",
              "1. Les niveaux signalés « légers » peuvent accueillir un objectif secondaire "
              "ou une vague renforcée plutôt qu'une hausse globale des PV.",
              "2. Les niveaux signalés « chargés » doivent garder des télégraphes lisibles "
              "et une récompense au moins dans la moyenne.",
              "3. Les récompenses par charge les plus faibles sont à surveiller en priorité ; "
              "les corrections de la phase 4 passent uniquement par `Data/levels.json` "
              "(`balance.overrides`), sans modifier les formules ni les récompenses.",
              "4. Valider en jeu le LASER chargé prolongé (niveaux 11-20), l'ALIENGUN rendu "
              "disponible à partir du niveau 20 et les boss sans pièce centrale.",
              "5. Conserver la diversité des constructions : le placement adjacent, les "
              "boucliers en réseau et le carburant ont chacun un coût et un bénéfice distincts ; "
              "aucune arme n'est universellement supérieure (ROCKET domine le mono-cible lourd mais "
              "cible le plus gros et perd en surpuissance sur les petits, RAILGUN dépend de "
              "l'alignement, SCATTER de la distance, TESLA du groupement).",
              "6. Télégraphes des quatre rôles vérifiés sur captures 20:9 et 21:9 le 19 "
              "décembre 2026 ; confirmer en main aux premiers niveaux concernés (rapide au "
              "niveau 2, distance au niveau 3, résistant au niveau 5, soutien au niveau 6) ; "
              "le soutien prolonge les combats et le "
              "résistant réduit l'efficacité des armes à petits dégâts.",
              "7. Phase 3 : vérifier en main la lisibilité des zones télégraphiées des "
              "trois paliers du boss et le tempo attaque → vulnérabilité ; le bonus de "
              "récompense de boss (base + paliers franchis) est déjà couvert par l'audit "
              "des 128 niveaux et les simulations headless.",
              "8. Économie : le supplément tardif (+496 cristaux) et la baisse des paliers "
              "cosmétiques (3 800 au lieu de 5 250) libèrent du budget pour les modules ; "
              "vérifier en main que les niveaux 64 à 128 ne deviennent pas trop généreux "
              "et que HEAL, CALL et NUKE restent des récompenses rares (tirables, non garanties).",
              f"9. Phase 4 : les {len(sim_summary['tooHardBefore'])} niveaux trop difficiles "
              f"(D > {SIM_HARD_THRESHOLD}), les {len(easy_corrections)} niveaux tardifs trop faciles "
              f"(D < {SIM_EASY_THRESHOLD:.2f} après le niveau {SIM_LATE_START}) et les "
              f"{len(variation_corrections)} répétitions des archétypes triples reçoivent des "
              "échelles ciblées ; vérifier en main "
              f"les niveaux {hard_range} corrigés (plancher ×{hard_floor}, surtout {hard_peaks}) "
              f"et les niveaux {easy_levels_text} renforcés."]
    sim = sim_summary
    assumptions = (sim.get("model") or {}).get("assumptions") or {}
    lines += ["", "## 8. Simulation multi-stratégies des 128 niveaux", "",
              f"- **Source** : `{sim['source']}` produit par "
              "`godot --headless --path . -- --balance-sim` ; "
              f"{len(sim['levels'])} niveaux × {len(sim['strategies'])} stratégies.",
              "- **Stratégies** : " + " ; ".join(
                  f"`{s['id']}` ({s['name']})" for s in sim["strategies"]) + ".",
              "- **Hypothèses** : crédits d'amorçage **25** (budget réel de départ 0), "
              "plafond de module `1 + niveau/3` (déblocage réel par récompenses), coût "
              "cumulé des récompenses ; arrondi `ceil()` par ennemi et par partie du boss "
              "modélisé comme au runtime (espions et cœur non mis à l'échelle).",
              "- **Indice de difficulté** : `D = P50(pression) × sqrt(P50(temps de "
              "destruction) / 120 s)`, où la pression est le rapport dégâts subis "
              "estimés / résistance du vaisseau. `D` est calculé avant (`baseline`) "
              "puis après application des échelles.",
              f"- **Avant corrections** : D min **{sim['baselineStats']['min']:.2f}**, "
              f"médiane **{sim['baselineStats']['median']:.2f}**, max "
              f"**{sim['baselineStats']['max']:.2f}**.",
              f"- **Après corrections ciblées** : D min **{sim['currentStats']['min']:.2f}**, "
              f"médiane **{sim['currentStats']['median']:.2f}**, max "
              f"**{sim['currentStats']['max']:.2f}**.",
              f"- **Trop difficiles (D > {sim['thresholds']['hard']})** : "
              f"avant {len(sim['tooHardBefore'])} niveaux "
              f"({', '.join(map(str, sim['tooHardBefore'])) or 'aucun'}) ; "
              f"après {len(sim['tooHardAfter'])} "
              f"({', '.join(map(str, sim['tooHardAfter'])) or 'aucun'}).",
              f"- **Trop faciles en fin de campagne (niveau ≥ "
              f"{sim['thresholds']['lateStartLevel'] + 1}, D < {sim['thresholds']['easy']})** : "
              f"avant {len(sim['tooEasyBefore'])} niveaux "
              f"({', '.join(map(str, sim['tooEasyBefore'])) or 'aucun'}) ; "
              f"après {len(sim['tooEasyAfter'])} "
              f"({', '.join(map(str, sim['tooEasyAfter'])) or 'aucun'}).",
              "", "### 12 pics de difficulté simulés (après corrections)", "",
              "| Niveau | Environnement | PV ennemis + boss | Pression | Temps (s) | Marge | D avant → après |",
              "| ---: | --- | ---: | ---: | ---: | ---: | --- |"]
    peak_rows = sorted(levels, key=lambda r: (-float(r["simDifficulty"]), r["number"]))[:12]
    for r in peak_rows:
        lines.append(
            f"| {r['number']} | {r['simEnvironment']} | {r['simTotalHp']} | "
            f"{r['simPressure']:.2f} | {r['simClearSeconds']:.1f} | "
            f"{r['simMargin']:.2f} | {r['simBaselineDifficulty']:.2f} → "
            f"{r['simDifficulty']:.2f} |")
    lines += ["", "### Stratégies (médianes sur 128 niveaux, après corrections)", "",
              "| Stratégie | Palier moyen | DPS | Résistance | Pression | Temps (s) | Marge |",
              "| --- | ---: | ---: | ---: | ---: | ---: | ---: |"]
    labels = {str(s["id"]): str(s["name"]) for s in sim["strategies"]}
    for sid, values in sim["strategyMedians"].items():
        lines.append(
            f"| {labels.get(sid, sid)} (`{sid}`) | {values['tier']:.1f} | "
            f"{values['dps']:.1f} | {values['resistance']} | {values['pressure']:.2f} | "
            f"{values['clearSeconds']:.1f} | {values['margin']:.2f} |")
    lines += ["", "## 9. Répétitivité et corrections ciblées", "",
              f"- **Groupes d'archétypes répétés 3 fois** : {len(sim['repetitiveGroups'])} "
              "groupes (même clé de vagues, présence, environnement et boss tous les 30 "
              "niveaux) ; les occurrences 2 et 3 reçoivent une légère variation "
              "(`enemyHpScale × 0,94`, `enemyDamageScale × 1,08`, `bossHpScale × 0,94`).",
              f"- **Répétitions triples non variées** : "
              f"{', '.join(map(str, sim['unresolvedRepetitive'])) or 'aucune'}.",
              f"- **Paires d'archétypes partagées (résiduelles, non comptées comme "
              f"répétitions triples)** : {sim['repetitivePairCount']} paires — "
              + ", ".join(
                  f"{p['levels'][0]}/{p['levels'][1]}"
                  for p in sim.get("repetitivePairs", [])) + ".",
              f"- **Variations appliquées** : {len(sim['variationLevels'])} niveaux "
              f"({', '.join(map(str, sim['variationLevels'])) or 'aucun'}).",
              f"- **Corrections `Data/levels.json > balance.overrides`** : "
              f"{len(sim['corrections'])} niveaux ; échelles appliquées au spawn "
              "(`EnemyAlien.setup_alien` avant `_apply_role`, `EnemySystem`) et aux parties "
              "du boss (`BossController.setup`), bornées à [0,25 ; 4,0].", "",
              "### Groupes répétitifs", "",
              "| Archétype (patternKey) | Niveaux | Variations |",
              "| --- | --- | --- |"]
    for group in sim["repetitiveGroups"]:
        lines.append(
            f"| `{group['pattern']}` | {', '.join(map(str, group['levels']))} | "
            f"{', '.join(map(str, group['variations'])) or 'aucune'} |")
    lines += ["", "### Table des corrections (avant → après)", "",
              "| Niveau | PV ennemis | Dégâts ennemis | PV boss | Tags | D avant | D après | Pression avant → après | Temps avant → après (s) |",
              "| ---: | ---: | ---: | ---: | --- | ---: | ---: | --- | --- |"]
    for c in sim["corrections"]:
        lines.append(
            f"| {c['number']} | {c['enemyHpScale']:.3f} | "
            f"{c['enemyDamageScale']:.3f} | {c['bossHpScale']:.3f} | "
            f"{', '.join(c['tags'])} | {c['baselineDifficulty']:.3f} | "
            f"{c['difficulty']:.3f} | {c['baselinePressure']:.2f} → "
            f"{c['pressure']:.2f} | {c['baselineClearSeconds']:.1f} → "
            f"{c['clearSeconds']:.1f} |")
    lines += ["", "### Limites de la simulation", "",
              "- Modèle analytique déterministe : pas de collisions, de projectiles ni de "
              "positionnement réels ; les dégâts subis sont une estimation agrégée par "
              "vague, rôle, boss et environnement.",
              "- Hypothèses de progression : 25 crédits d'amorçage, plafond de module "
              "`1 + niveau/3` et déblocages abstraits ; le budget réel de départ est 0 et "
              "les déblocages réels passent par les récompenses (`ProgressRules`). Les "
              "échelles d'overrides sont appliquées comme au runtime (`ceil()` par ennemi "
              "et par partie du boss ; espions et cœur non mis à l'échelle).",
              "- Plafond de population : `ENEMY_CAP = 130` unités par vague ; au-delà, "
              "les scores de menace `threat` et `baseThreat` sont multipliés par "
              "`130 / effectif` (les PV restent ceux de la vague complète) et "
              "`enemyCap` est exporté dans `docs/balance-simulations.json`.",
              "- Les corrections sont des échelles de PV et de dégâts, pas des changements "
              "de composition ; la validation finale reste un test en main des niveaux "
              "corrigés et des stratégies défensive, offensive, équilibrée et longue portée."]
    (ROOT / "docs" / "BALANCE-MATRIX.md").write_text(
        "\n".join(lines) + "\n", encoding="utf-8", newline="\n")
    print(f"Matrice écrite : {len(levels)} niveaux, médiane {median:.2f}, "
          f"{len(flagged_easy)} légers, {len(flagged_hard)} chargés, "
          f"{len(boss_levels)} boss complets, {len(profiles)} profils, "
          f"rôles {role_totals}, charge rôles {role_load_total:.2f}, "
          f"simulation D max {sim_summary['baselineStats']['max']:.2f} → "
          f"{sim_summary['currentStats']['max']:.2f}, "
          f"{len(sim_summary['corrections'])} corrections.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
