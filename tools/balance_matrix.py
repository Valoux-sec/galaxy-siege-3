#!/usr/bin/env python3
"""Matrice d'équilibrage des 128 niveaux, armes, boss et récompenses.

Usage : python tools/balance_matrix.py
Sources :
- docs/audit/levels.json (audit réel des 128 niveaux : contenu, boss, récompense) ;
- Data/levels.json (économie, formules de récompense documentées) ;
- Data/modules.json et docs/module_stats.json (variante A, prix, statistiques) ;
- scripts/progression/progress_rules.gd (formule de récompense réellement
  appliquée : 16 + RNG % 8 + niveau + niveau / 10, boost volontaire ×~1,6) ;
- scripts/ship/ship_stats.gd (formules DPS, synergies, laser chargé) reproduites
  ici à l'identique pour les profils théoriques.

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
from datetime import date
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
VARIANT = "A"
SHOOTER_TYPES = {10, 15, 30, 35, 36, 50, 60, 61, 62}
SHIELD_TYPES = {20, 40}
FUEL_TYPES = {5}
CHARGED_LASER_MIN_LEVEL = 6
CHARGED_LASER_CHARGE_FRAMES = 36
CHARGED_LASER_BEAM_BASE_FRAMES = 18
CHARGED_LASER_BEAM_STEP_FRAMES = 6
CHARGED_LASER_TICK_FRAMES = 6
ENGINE_BURN_PER_SECOND = 0.39
NEIGHBORS = ((1, 0), (-1, 0), (0, 1), (0, -1))
ALL_TYPES = [10, 15, 30, 35, 36, 50, 60, 61, 62, 20, 40, 5, 0, 1, 2, 3, 25, 55, 56, 57]


def read_json(rel: str):
    return json.loads((ROOT / rel).read_text(encoding="utf-8"))


def stats_for(ms: dict, type_id: int, level: int) -> dict:
    table = ms.get("stats", {}).get(str(type_id), {}).get(VARIANT, {})
    return table.get(str(level), {}) if isinstance(table, dict) else {}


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


def evaluate_ship(modules: list[dict], ms: dict) -> dict:
    """Reproduit ShipStats.evaluate pour des modules posés sur la grille.

    Chaque module : {id, type_id, level, cell: (x, y)}. Les synergies suivent
    ShipStats.synergy_bonuses : Feu concentré (+10 % dégâts, ×0,9 délai),
    Liaison réacteur (+15 % portée), Bouclier en réseau (+15 % PV bouclier).
    """
    by_cell = {(m["cell"][0], m["cell"][1]): m for m in modules}
    by_id: dict[str, dict] = {}
    active: dict[str, set[str]] = {}
    for m in modules:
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
            for dx, dy in NEIGHBORS:
                other = by_cell.get((cx + dx, cy + dy))
                if other and other["type_id"] in SHIELD_TYPES:
                    entry["hp"] *= 1.15
                    active.setdefault("shield_net", set()).update({m["id"], other["id"]})

    dps = 0.0
    multi_dps = 0.0
    burst = 0.0
    hull = 0.0
    shield_hp = 0.0
    fuel_units = 0.0
    shield_reduction = 0.0
    speed_mult = 1.0
    cost = 0
    range_max = 0.0
    for m in modules:
        st = stats_for(ms, m["type_id"], m["level"])
        if not st:
            continue
        bonus = by_id.get(m["id"], {"damage": 1.0, "delay": 1.0, "range": 1.0, "hp": 1.0})
        hp = int(math.ceil(float(st.get("HP", 0)) * bonus["hp"]))
        hull += hp
        cost += int(st.get("price", 0) or 0)
        tid = m["type_id"]
        if tid in SHIELD_TYPES:
            shield_hp += hp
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
            damage_value = base_damage * bonus["damage"]
            delay_frames = max(1.0, float(math.floor(float(st.get("delay", 90)) * bonus["delay"])))
            range_max = max(range_max, float(st.get("range", 0)) * bonus["range"])
            bullets = max(1, int(st.get("bulletsCount", 1)))
            pellets = max(1, int(st.get("pellets", 1)))
            chain = max(1, int(st.get("chain", 1)))
            if tid == 15 and m["level"] >= CHARGED_LASER_MIN_LEVEL:
                step = max(0, min(4, m["level"] - CHARGED_LASER_MIN_LEVEL))
                beam_frames = CHARGED_LASER_BEAM_BASE_FRAMES + step * CHARGED_LASER_BEAM_STEP_FRAMES
                ticks = int(math.ceil(beam_frames / CHARGED_LASER_TICK_FRAMES))
                beam_damage = max(1.0, float(round_half_up(damage_value * 0.5)))
                cycle = (CHARGED_LASER_CHARGE_FRAMES + beam_frames + delay_frames) / 60.0
                weapon_dps = beam_damage * ticks / max(cycle, 0.01)
                dps += weapon_dps
                multi_dps += weapon_dps
                burst += beam_damage * ticks
                continue
            volley = damage_value * bullets * pellets
            weapon_dps = volley / max(delay_frames / 60.0, 0.001)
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
        "resistance": int(round(hull + shield_hp)),
        "shieldReductionPercent": int(round(shield_reduction * 100)),
        "speedPercent": int(round(speed_mult * 100)),
        "fuelEndurance": round(fuel_units / ENGINE_BURN_PER_SECOND, 1),
        "cost": cost,
        "synergies": sorted(active.keys()),
        "modules": len(modules),
    }


def tier_profile(name: str, description: str, modules: list[dict]) -> dict:
    return {"name": name, "description": description, "modules": modules}


def build_profiles() -> list[dict]:
    return [
        tier_profile(
            "Défensif équilibré",
            "2 RIFFLE niv. 3 adjacents, 1 LASER niv. 3, 2 SHIELD niv. 3 adjacents, "
            "1 FUEL niv. 3, 1 CABIN_2 niv. 3",
            [
                {"id": "r1", "type_id": 10, "level": 3, "cell": (0, 0)},
                {"id": "r2", "type_id": 10, "level": 3, "cell": (1, 0)},
                {"id": "laser", "type_id": 15, "level": 3, "cell": (2, 0)},
                {"id": "s1", "type_id": 20, "level": 3, "cell": (0, 1)},
                {"id": "s2", "type_id": 20, "level": 3, "cell": (1, 1)},
                {"id": "fuel", "type_id": 5, "level": 3, "cell": (2, 1)},
                {"id": "cab", "type_id": 2, "level": 3, "cell": (3, 0)},
            ]),
        tier_profile(
            "Offensif verre-canon",
            "3 LASER niv. 6 adjacents, 1 ROCKET niv. 6, 1 SHIELD niv. 2, 1 FUEL niv. 2",
            [
                {"id": "l1", "type_id": 15, "level": 6, "cell": (0, 0)},
                {"id": "l2", "type_id": 15, "level": 6, "cell": (1, 0)},
                {"id": "l3", "type_id": 15, "level": 6, "cell": (2, 0)},
                {"id": "rocket", "type_id": 30, "level": 6, "cell": (3, 0)},
                {"id": "shield", "type_id": 20, "level": 2, "cell": (0, 1)},
                {"id": "fuel", "type_id": 5, "level": 2, "cell": (1, 1)},
            ]),
        tier_profile(
            "Feu concentré + réseau",
            "4 RIFFLE niv. 4 en ligne (Feu concentré), 2 SHIELD niv. 4 adjacents "
            "(Bouclier en réseau), 1 FUEL niv. 4 adjacent au dernier RIFFLE",
            [
                {"id": "r1", "type_id": 10, "level": 4, "cell": (0, 0)},
                {"id": "r2", "type_id": 10, "level": 4, "cell": (1, 0)},
                {"id": "r3", "type_id": 10, "level": 4, "cell": (2, 0)},
                {"id": "r4", "type_id": 10, "level": 4, "cell": (3, 0)},
                {"id": "s1", "type_id": 20, "level": 4, "cell": (0, 1)},
                {"id": "s2", "type_id": 20, "level": 4, "cell": (1, 1)},
                {"id": "fuel", "type_id": 5, "level": 4, "cell": (4, 0)},
            ]),
    ]


def module_rows(ms: dict, modules_data: dict) -> list[dict]:
    rows = []
    for tid in ALL_TYPES:
        name = ms.get("names", {}).get(str(tid), str(tid))
        s1 = stats_for(ms, tid, 1)
        s10 = stats_for(ms, tid, 10)
        special = not s1 and not s10
        row = {
            "type": tid,
            "name": name,
            "category": category_of(tid),
            "premium": bool(modules_data.get("types", {}).get(str(tid), {}).get("premium", False)),
            "special": special,
            "priceL1": int(s1.get("price", 0) or 0),
            "priceL10": int(s10.get("price", 0) or 0),
            "hpL1": int(s1.get("HP", 0) or 0),
            "hpL10": int(s10.get("HP", 0) or 0),
            "rangeL10": float(s10.get("range", 0) or 0),
            "chainL1": int(s1.get("chain", 1) or 1),
        }
        if tid in SHOOTER_TYPES and s1 and s10:
            d1 = evaluate_ship([{"id": "w", "type_id": tid, "level": 1, "cell": (0, 0)}], ms)
            d10 = evaluate_ship([{"id": "w", "type_id": tid, "level": 10, "cell": (0, 0)}], ms)
            row["dpsL1"] = d1["dps"]
            row["dpsL10"] = d10["dps"]
            row["multiDpsL10"] = d10["multiDps"]
            row["dpsPerPriceL10"] = round(d10["dps"] / max(row["priceL10"], 1), 2)
        else:
            row["dpsL1"] = 0.0
            row["dpsL10"] = 0.0
            row["multiDpsL10"] = 0.0
            row["dpsPerPriceL10"] = 0.0
        if tid in SHIELD_TYPES and s10:
            row["hpPerPriceL10"] = round(row["hpL10"] / max(row["priceL10"], 1), 2)
        else:
            row["hpPerPriceL10"] = 0.0
        if tid in FUEL_TYPES and s10:
            row["fuelL10"] = float(s10.get("fuel", 0) or 0)
            row["enduranceL10"] = round(row["fuelL10"] / ENGINE_BURN_PER_SECOND, 1)
        else:
            row["fuelL10"] = 0.0
            row["enduranceL10"] = 0.0
        rows.append(row)
    return rows


def build_level_rows(audit: list[dict]) -> list[dict]:
    rows = []
    for item in audit:
        presence = item.get("presence", {})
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
        )
        level_index = int(item.get("level", 0))
        reward = int(item.get("reward", 0) or 0)
        rows.append({
            "level": level_index,
            "number": level_index + 1,
            "seed": item.get("seed", 0),
            "terrainFingerprint": item.get("terrainFingerprint", 0),
            "reward": reward,
            "waves": int(item.get("waveCount", 0) or 0),
            "plannedEnemies": int(item.get("plannedEnemies", 0) or 0),
            "spies": int(item.get("initialSpies", 0) or 0),
            "small": bool(presence.get("small")),
            "middle": bool(presence.get("middle")),
            "big": bool(presence.get("big")),
            "bossParts": int(item.get("bossParts", 0) or 0),
            "bossSideParts": int(item.get("bossSideParts", 0) or 0),
            "hasBoss": int(item.get("bossParts", 0) or 0) > 0,
            "beams": int(item.get("beamCount", 0) or 0),
            "rays": int(item.get("rayCount", 0) or 0),
            "resources": int(item.get("resourceCount", 0) or 0),
            "auditOk": bool(item.get("ok", False)),
            "rewardInExpectedRange": bool(
                16 + level_index + level_index // 10 <= reward
                <= 23 + level_index + level_index // 10),
            "loadScore": round(load, 2),
            "rewardPerLoad": round(reward / max(load, 1.0), 3),
        })
    return rows


def source_fingerprint() -> str:
    import hashlib
    digest = hashlib.sha256()
    for rel in ("docs/audit/levels.json", "Data/levels.json", "Data/modules.json",
                "docs/module_stats.json", "scripts/progression/progress_rules.gd",
                "scripts/ship/ship_stats.gd"):
        digest.update(rel.encode("utf-8"))
        digest.update(b"\0")
        digest.update((ROOT / rel).read_bytes())
        digest.update(b"\0")
    return digest.hexdigest()[:16]


def main() -> int:
    audit_doc = read_json("docs/audit/levels.json")
    levels_data = read_json("Data/levels.json")
    ms = read_json("docs/module_stats.json")
    modules_data = read_json("Data/modules.json")
    levels = build_level_rows(audit_doc["levels"])
    modules = module_rows(ms, modules_data)
    profiles = build_profiles()
    cumulative = []
    running = int(levels_data.get("economy", {}).get("startCrystals", 0))
    for row in levels:
        running += row["reward"]
        cumulative.append(running)
    for profile in profiles:
        raw_modules = profile["modules"]
        spaced = [{**m, "cell": (index * 2, 0)} for index, m in enumerate(raw_modules)]
        profile["baseDps"] = evaluate_ship(spaced, ms)["dps"]
        profile.update(evaluate_ship(raw_modules, ms))
        affordable = next((i + 1 for i, budget in enumerate(cumulative)
                           if budget >= profile["cost"]), None)
        profile["affordableFromLevel"] = affordable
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
            "levelLoad": level_row["loadScore"],
            "levelReward": level_row["reward"],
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
    easy_threshold = round(median * 0.7, 2)
    hard_threshold = round(median * 1.45, 2)
    flagged_easy = [r["number"] for r in levels if r["loadScore"] < easy_threshold]
    flagged_hard = [r["number"] for r in levels if r["loadScore"] > hard_threshold]
    audit_errors = [r["number"] for r in levels if not r["auditOk"]]
    reward_out_of_range = [r["number"] for r in levels if not r["rewardInExpectedRange"]]
    weapons = [m for m in modules if m["category"] == "arme" and m["priceL10"] > 0]
    best_eff = max(weapons, key=lambda m: m["dpsPerPriceL10"]) if weapons else None
    worst_eff = min(weapons, key=lambda m: m["dpsPerPriceL10"]) if weapons else None
    laser = next((m for m in modules if m["type"] == 15), None)
    best_shield = max((m for m in modules if m["category"] == "bouclier"),
                      key=lambda m: m["hpPerPriceL10"], default=None)
    summary = {
        "generated": date.today().isoformat(),
        "sourceFingerprint": source_fingerprint(),
        "sources": [
            "docs/audit/levels.json",
            "Data/levels.json",
            "Data/modules.json",
            "docs/module_stats.json",
            "scripts/progression/progress_rules.gd",
            "scripts/ship/ship_stats.gd",
        ],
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
        "budgets": budgets,
        "modules": modules,
        "profiles": profiles,
        "rewardFormula": {
            "documentedInDataLevels": levels_data.get("rewards", {}).get("crystals"),
            "appliedInProgressRules": "16 + rng.g() % 8 + level + level / 10",
            "boostNote": "ProgressRules.level_reward applique un boost volontaire ×~1,6 "
                         "par rapport à la formule d'origine documentée.",
        },
    }
    (ROOT / "docs" / "balance-matrix.json").write_text(
        json.dumps(summary, ensure_ascii=False, indent=2) + "\n", encoding="utf-8", newline="\n")
    fields = ["level", "number", "seed", "terrainFingerprint", "reward", "waves",
              "plannedEnemies", "spies", "small", "middle", "big", "bossParts",
              "bossSideParts", "hasBoss", "beams", "rays", "resources", "auditOk",
              "rewardInExpectedRange", "loadScore", "rewardPerLoad"]
    with (ROOT / "docs" / "balance-matrix.csv").open("w", encoding="utf-8", newline="") as handle:
        writer = csv.DictWriter(handle, fieldnames=fields)
        writer.writeheader()
        writer.writerows(levels)

    lines = [
        "# Matrice d'équilibrage — Galaxy Siege 3",
        "",
        f"Générée le {summary['generated']} par `python tools/balance_matrix.py`. "
        f"Empreinte des sources : `{summary['sourceFingerprint']}`. "
        "Sources réelles lues : `docs/audit/levels.json` (128 niveaux audités), "
        "`Data/levels.json` (économie et formules), `Data/modules.json`, "
        "`docs/module_stats.json` (variante A), `scripts/progression/progress_rules.gd` et "
        "`scripts/ship/ship_stats.gd` (formules de combat et synergies reproduites).",
        "",
        "## 1. Méthode et limites",
        "",
        "- **Score de charge** : `ennemis prévus × 0,35 + vagues × 1,5 + espions × 2 + "
        "présence petite/moyenne/grande × 1/2/5 + pièces du boss × 1,5 + pièces "
        "latérales × 0,8 + faisceaux × 0,6 + rayons × 0,8 + bonus boss 6`.",
        "- **Portée** : indice de contenu, pas une simulation de combat complète. Les profils "
        "sont des constructions théoriques évaluées avec les formules exactes de `ShipStats` "
        "(variante A, car la variante B du RNG AS3 n'est pas validée) ; la viabilité réelle "
        "en jeu reste à confirmer manuellement.",
        f"- **Repères** : charge médiane **{median:.2f}**, minimum **{min(loads):.2f}**, "
        f"maximum **{max(loads):.2f}** ; {len(levels)} niveaux, "
        f"{len(audit_errors)} erreur(s) d'audit, "
        f"{len(reward_out_of_range)} récompense(s) hors plage attendue.",
        "- **Économie** : `Data/levels.json` documente la formule d'origine "
        "`10 + rand(7) + niveau/2 + niveau/10`, mais le code applique "
        f"`{summary['rewardFormula']['appliedInProgressRules']}` (boost volontaire ×~1,6). "
        "La matrice vérifie la plage réelle `16 + niveau + niveau/10` à "
        "`23 + niveau + niveau/10` et somme les récompenses auditées à partir de "
        f"`startCrystals = {int(levels_data.get('economy', {}).get('startCrystals', 0))}`.",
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
              "| Jusqu'au niveau | Récompenses cumulées | Charge du niveau | Récompense du niveau |",
              "| ---: | ---: | ---: | ---: |"]
    for b in budgets:
        lines.append(f"| {b['throughLevel']} | {b['cumulativeRewards']} | "
                     f"{b['levelLoad']:.2f} | {b['levelReward']} |")
    lines += ["", "## 4. Profils de vaisseaux simulés (formules ShipStats)", "",
              "| Profil | Construction | DPS de base | DPS avec synergies | DPS / 100 cristaux | "
              "Coque | Bouclier | Résistance | Carburant | Coût | Niveau d'accessibilité |",
              "| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |"]
    for p in profiles:
        lines.append(
            f"| {p['name']} | {p['description']} | {p['baseDps']:.2f} | {p['dps']:.2f} | "
            f"{p['dpsPer100Crystals']:.2f} | {p['hull']} | {p['shield']} | {p['resistance']} | "
            f"{p['fuelEndurance']} s | {p['cost']} | "
            f"{p['affordableFromLevel'] if p['affordableFromLevel'] else '—'} |")
    lines += ["", "Synergies actives et lecture :", ""]
    for p in profiles:
        lines.append(
            f"- **{p['name']}** : synergies {', '.join(p['synergies']) or 'aucune'} ; "
            f"réduction des dégâts {p['shieldReductionPercent']} %, vitesse {p['speedPercent']} %, "
            f"autonomie {p['fuelEndurance']} s, résistance par 100 cristaux "
            f"{p['hullPer100Crystals']:.2f}.")
    lines += ["", "Ces chiffres mesurent le rendement théorique, pas la victoire : le profil offensif "
              "concentre les dégâts mais son autonomie et son bouclier limitent les longs niveaux ; "
              "le défensif absorbe davantage mais frappe moins fort ; la synergie Feu concentré "
              "(+10 % dégâts et ×0,9 délai) récompense le placement adjacent sans rendre les autres "
              "armes inutiles. Une validation en partie réelle reste nécessaire.",
              "", "## 5. Modules, armes et rôles", "",
              "| Type | Nom | Catégorie | DPS niv. 1 | DPS niv. 10 | DPS/prix niv. 10 | "
              "PV niv. 1 | PV niv. 10 | Portée niv. 10 | Prix niv. 1 | Prix niv. 10 |",
              "| ---: | --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |"]
    for m in modules:
        if m["special"]:
            dps1 = dps10 = efficiency = "—"
        else:
            dps1 = f"{m['dpsL1']:.2f}"
            dps10 = f"{m['dpsL10']:.2f}"
            efficiency = f"{m['dpsPerPriceL10']:.2f}"
        lines.append(
            f"| {m['type']} | {m['name']} | {m['category']} | {dps1} | {dps10} | "
            f"{efficiency} | {m['hpL1']} | {m['hpL10']} | {m['rangeL10']:.0f} | "
            f"{m['priceL1']} | {m['priceL10']} |")
    if best_eff and worst_eff:
        lines += ["", f"- Meilleur rendement DPS/prix au niveau 10 : **{best_eff['name']}** "
                  f"({best_eff['dpsPerPriceL10']:.2f}).",
                  f"- Rendement le plus faible : **{worst_eff['name']}** "
                  f"({worst_eff['dpsPerPriceL10']:.2f})."]
    if laser:
        lines.append(f"- **LASER chargé** : au niveau 10, la formule exacte de `ShipStats` "
                     f"(charge 36 images + faisceau 42 images + délai) donne "
                     f"**{laser['dpsL10']:.2f} DPS soutenu**, plus bas que sa cadence "
                     "théorique ; c'est un point d'équilibrage à vérifier en jeu.")
    if best_shield:
        lines.append(f"- **Bouclier** : meilleur rendement PV/prix au niveau 10 pour "
                     f"**{best_shield['name']}** ({best_shield['hpPerPriceL10']:.2f} PV par cristal).")
    lines += ["- Les valeurs `—` correspondent aux modules spéciaux (NUKE, HEAL, CALL, CRAFTED) "
              "sans statistiques par niveau dans `docs/module_stats.json` ; leur effet est "
              "à usage unique, hors DPS soutenu.",
              "- Les armes à dégâts de zone (NUKE, ROCKET) et à chaîne (TESLA) ne se comparent "
              "pas au seul DPS mono-cible ; la colonne `multiDpsL10` reste disponible dans le JSON.",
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
              "", "## 7. Recommandations d'équilibrage (à valider en jeu)", "",
              "1. Les niveaux signalés « légers » peuvent accueillir un objectif secondaire "
              "ou une vague renforcée plutôt qu'une hausse globale des PV.",
              "2. Les niveaux signalés « chargés » doivent garder des télégraphes lisibles "
              "et une récompense au moins dans la moyenne.",
              "3. Les récompenses par charge les plus faibles sont à surveiller en priorité ; "
              "aucune valeur de niveau n'a été modifiée dans cette passe.",
              "4. Vérifier en jeu le LASER chargé, les modules défensifs et les boss sans "
              "pièce centrale avant tout rééquilibrage.",
              "5. Conserver la diversité des constructions : le placement adjacent, les "
              "boucliers en réseau et le carburant ont chacun un coût et un bénéfice distincts."]
    (ROOT / "docs" / "BALANCE-MATRIX.md").write_text(
        "\n".join(lines) + "\n", encoding="utf-8", newline="\n")
    print(f"Matrice écrite : {len(levels)} niveaux, médiane {median:.2f}, "
          f"{len(flagged_easy)} légers, {len(flagged_hard)} chargés, "
          f"{len(boss_levels)} boss complets, {len(profiles)} profils.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
