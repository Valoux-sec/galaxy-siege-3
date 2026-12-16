#!/usr/bin/env python3
"""Garde-fou automatique du contrôle visuel.

Échoue si le rapport `docs/renders/compare/report.json` manque, vieillit,
ne couvre pas les scènes de `Data/render_screens.json`, ou si `ok` / `rawOk`
ne sont pas vrais partout. Contrôle aussi les zones portrait exclues :

- seuls hangar, mapScene, shop et level1 peuvent porter des zones ignorées ;
- ces zones doivent être exactement les rectangles connus ;
- leur surface cumulée reste sous 5 % de l'image (environ 4 % attendus).

Un rapport strict (aucune zone ignorée) est le cas nominal et passe si les
métriques brutes et masquées sont toutes sous les seuils.

Usage :
    python tools/check_visual_guard.py
    python tools/check_visual_guard.py --max-age-hours 0.1
"""

from __future__ import annotations

import argparse
import json
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
REPORT_PATH = ROOT / "docs" / "renders" / "compare" / "report.json"
TABLE_PATH = ROOT / "Data" / "render_screens.json"
SCENES_PATH = ROOT / "Data" / "scenes.json"
TOOL_PATH = ROOT / "tools" / "compare_renders.py"

# Zones portrait recomposées de l'ancien jeu viewer. Elles restent autorisées
# uniquement sur les quatre scènes concernées, dans cette limite de 5 %.
PORTRAIT_EXCLUSIONS = {
    "hangar": ((12, 380, 164, 480),),
    "mapScene": ((0, 380, 164, 480),),
    "shop": ((0, 380, 164, 480),),
    "level1": ((236, 172, 388, 292),),
}
MAX_PORTRAIT_EXCLUDED_PCT = 5.0
DEFAULT_MAX_AGE_HOURS = 24.0


def _rel(path: Path) -> str:
    try:
        return path.resolve().relative_to(ROOT).as_posix()
    except ValueError:
        return path.as_posix()


def _resolve_report_path(value: str) -> Path:
    path = Path(value)
    return path if path.is_absolute() else (ROOT / path)


def _scene_area_pct(regions: list, width: int, height: int) -> float:
    mask = bytearray(width * height)
    for region in regions:
        left, top, right, bottom = region
        for y in range(max(0, top), min(height, bottom)):
            start = y * width
            for x in range(max(0, left), min(width, right)):
                mask[start + x] = 1
    return 100.0 * sum(mask) / float(width * height)


def check(report_path: Path, max_age_hours: float, now: float | None = None) -> list[str]:
    errors: list[str] = []
    if not report_path.is_file():
        return [f"rapport absent : {_rel(report_path)} (lancer tools/compare_renders.py)"]
    try:
        report = json.loads(report_path.read_text(encoding="utf-8"))
    except (OSError, ValueError) as exc:
        return [f"rapport illisible : {exc}"]
    if not isinstance(report, dict):
        return ["rapport : objet JSON attendu"]

    if now is None:
        now = time.time()
    age_hours = max(0.0, (now - report_path.stat().st_mtime) / 3600.0)
    if age_hours > max_age_hours:
        errors.append(
            f"rapport périmé : {age_hours:.2f} h > {max_age_hours:.2f} h "
            "(régénérer la comparaison)"
        )

    if report.get("ok") is not True:
        errors.append("rapport : ok ≠ true")
    if report.get("rawOk") is not True:
        errors.append("rapport : rawOk ≠ true")
    for key in ("errors", "tableErrors"):
        value = report.get(key, [])
        if isinstance(value, list) and value:
            errors.append(f"rapport : {key} non vide ({len(value)})")

    # Table de référence : chaque écran comparé doit être présent dans le rapport.
    try:
        table = json.loads(TABLE_PATH.read_text(encoding="utf-8"))
        entries = table.get("screens", []) if isinstance(table, dict) else []
        scenes_data = json.loads(SCENES_PATH.read_text(encoding="utf-8"))
        scenes = scenes_data.get("scenes", scenes_data) if isinstance(scenes_data, dict) else {}
    except (OSError, ValueError) as exc:
        errors.append(f"tables illisibles : {exc}")
        entries, scenes = [], {}

    refs = {str(e["ref"]): e for e in entries
            if isinstance(e, dict) and e.get("ref")}
    if not refs:
        errors.append("aucune scène de référence lue dans Data/render_screens.json")
    if isinstance(scenes, dict):
        missing_scene = sorted(set(scenes) - set(refs))
        if missing_scene:
            errors.append("scènes sans référence : " + ", ".join(missing_scene))

    reported = report.get("scenes")
    if not isinstance(reported, dict) or not reported:
        errors.append("rapport : champ `scenes` absent ou vide")
        reported = {}
    for name in sorted(set(refs) - set(reported)):
        errors.append(f"scène absente du rapport : {name}")
    for name in sorted(set(reported) - set(refs)):
        errors.append(f"scène inconnue dans le rapport : {name}")

    # Fraîcheur par rapport aux entrées : références, rendus cités, tables, outil.
    inputs: list[Path] = [TABLE_PATH, SCENES_PATH, TOOL_PATH]
    report_mtime = report_path.stat().st_mtime
    for name, value in sorted(reported.items()):
        if not isinstance(value, dict):
            errors.append(f"{name} : entrée invalide")
            continue
        if value.get("ok") is not True:
            errors.append(f"{name} : ok ≠ true")
        if value.get("rawOk") is not True:
            errors.append(f"{name} : rawOk ≠ true")
        for kind in ("reference", "rendered"):
            raw = value.get(kind)
            if not isinstance(raw, str) or not raw:
                errors.append(f"{name} : chemin `{kind}` absent")
                continue
            path = (ROOT / raw) if not Path(raw).is_absolute() else Path(raw)
            if not path.is_file():
                errors.append(f"{name} : {kind} absent ({raw})")
            else:
                inputs.append(path)
                if path.stat().st_mtime > report_mtime + 0.001:
                    errors.append(
                        f"{name} : {kind} plus récent que le rapport ({raw})"
                    )
        regions = value.get("ignoredRegions")
        if regions:
            if name not in PORTRAIT_EXCLUSIONS:
                errors.append(f"{name} : zones ignorées interdites hors portrait")
                continue
            try:
                normalized = [tuple(int(v) for v in region) for region in regions]
            except (TypeError, ValueError):
                errors.append(f"{name} : zones ignorées illisibles")
                continue
            expected = list(PORTRAIT_EXCLUSIONS[name])
            if sorted(normalized) != sorted(expected):
                errors.append(
                    f"{name} : zones ignorées inattendues {normalized} "
                    f"(attendu {expected})"
                )
            ref_path = value.get("reference")
            width, height = 820, 480
            try:
                from PIL import Image
                ref_file = (ROOT / ref_path) if isinstance(ref_path, str) else None
                if ref_file is not None and ref_file.is_file():
                    with Image.open(ref_file) as image:
                        width, height = image.size
            except Exception:
                pass
            pct = _scene_area_pct(normalized, width, height)
            if pct > MAX_PORTRAIT_EXCLUDED_PCT:
                errors.append(
                    f"{name} : zones ignorées {pct:.2f} % > "
                    f"{MAX_PORTRAIT_EXCLUDED_PCT:.2f} %"
                )
            if value.get("raw") is not None:
                raw = value["raw"] if isinstance(value["raw"], dict) else {}
                # `rawOk` a déjà été contrôlé ; on vérifie aussi la présence
                # des métriques brutes quand des zones sont masquées.
                if "meanAbs" not in raw or "pctOver16" not in raw:
                    errors.append(f"{name} : métriques `raw` incomplètes")

    for path in inputs:
        if path.is_file() and path.stat().st_mtime > report_mtime + 0.001:
            errors.append(f"entrée plus récente que le rapport : {_rel(path)}")

    return errors


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--report", default=str(REPORT_PATH))
    parser.add_argument("--max-age-hours", type=float,
                        default=DEFAULT_MAX_AGE_HOURS)
    args = parser.parse_args()
    report_path = _resolve_report_path(args.report)
    errors = check(report_path, max(0.0, args.max_age_hours))
    if errors:
        print("Garde-fou visuel en échec :", file=sys.stderr)
        for error in errors:
            print(f"  - {error}", file=sys.stderr)
        return 1
    report = json.loads(report_path.read_text(encoding="utf-8"))
    ignored = sum(len(v.get("ignoredRegions", []))
                  for v in report.get("scenes", {}).values()
                  if isinstance(v, dict))
    print(
        f"OK: garde-fou visuel — {len(report.get('scenes', {}))} scènes, "
        f"ok/rawOk vrais, {ignored} scène(s) avec zones portrait bornées."
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
