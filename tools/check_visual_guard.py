#!/usr/bin/env python3
"""Garde-fou automatique du contrôle visuel.

Échoue si le rapport `docs/renders/compare/report.json` manque, vieillit,
ne couvre pas les scènes de `Data/render_screens.json`, ou si `ok` / `rawOk`
ne sont pas vrais partout. Recalcule les métriques depuis les images citées
(le JSON du rapport ne suffit pas) et contrôle les écarts connus : un écart
hors seuil doit être déclaré dans `knownDifferences` de
`Data/render_screens.json` et rester sous ses plafonds `maxMeanAbs` /
`maxPctOver16` ; la référence d'un écart connu ne peut pas être identique au
rendu. Contrôle enfin les zones portrait exclues :

- seuls hangar, mapScene, shop et level1 peuvent porter des zones ignorées ;
- ces zones doivent être exactement les rectangles connus ;
- leur surface cumulée reste sous 5 % de l'image (environ 4 % attendus).

Un rapport strict (aucune zone ignorée) est le cas nominal et passe si les
métriques brutes et masquées sont toutes sous les seuils.

Usage :
    python tools/check_visual_guard.py
    python tools/check_visual_guard.py --self-test
    python tools/check_visual_guard.py --max-age-hours 0.1
"""

from __future__ import annotations

import argparse
import json
import math
import shutil
import sys
import tempfile
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
TOOLS_DIR = Path(__file__).resolve().parent
if str(TOOLS_DIR) not in sys.path:
    sys.path.insert(0, str(TOOLS_DIR))
import compare_renders  # noqa: E402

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


def _metrics_pair(value: dict) -> tuple[float, float] | None:
    try:
        mean_abs = float(value["meanAbs"])
        pct_over16 = float(value["pctOver16"])
    except (KeyError, TypeError, ValueError):
        return None
    if not (math.isfinite(mean_abs) and math.isfinite(pct_over16)):
        return None
    if mean_abs < 0.0 or pct_over16 < 0.0:
        return None
    return mean_abs, pct_over16


def _within(pair: tuple[float, float], mean_limit: float,
            pct_limit: float) -> bool:
    return pair[0] <= mean_limit and pair[1] <= pct_limit


def _same_metrics(reported: tuple[float, float], computed: dict) -> bool:
    try:
        expected = (float(computed["meanAbs"]), float(computed["pctOver16"]))
    except (KeyError, TypeError, ValueError):
        return False
    return (abs(reported[0] - expected[0]) <= 0.0002
            and abs(reported[1] - expected[1]) <= 0.002)


def _recompute_metrics(reference_path: Path, rendered_path: Path,
                       regions: tuple) -> dict | None:
    try:
        from PIL import Image
        with Image.open(reference_path) as ref_file:
            reference = ref_file.convert("RGB")
        with Image.open(rendered_path) as render_file:
            rendered = render_file.convert("RGB")
        if reference.size != rendered.size:
            return None
        return compare_renders.metrics(reference, rendered, regions)
    except Exception:
        return None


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
    known_differences, known_errors = compare_renders.load_known_differences(entries)
    for error in known_errors:
        errors.append(f"table des écarts connus : {error}")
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

    thresholds = report.get("thresholds")
    if not isinstance(thresholds, dict):
        errors.append("rapport : champ `thresholds` absent")
        threshold_pair = (2.0, 0.2)
    else:
        try:
            threshold_pair = (float(thresholds["meanAbs"]),
                              float(thresholds["pctOver16"]))
            if not all(math.isfinite(v) and v >= 0.0 for v in threshold_pair):
                raise ValueError
        except (KeyError, TypeError, ValueError):
            errors.append("rapport : seuils illisibles")
            threshold_pair = (2.0, 0.2)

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
        pair = _metrics_pair(value)
        raw_value = value.get("raw")
        raw_metrics = raw_value if isinstance(raw_value, dict) else value
        raw_pair = _metrics_pair(raw_metrics)
        if pair is None:
            errors.append(f"{name} : métriques absentes ou invalides")
        if raw_pair is None:
            errors.append(f"{name} : métriques `raw` absentes ou invalides")
        if pair is not None and raw_pair is not None:
            threshold_ok = (_within(pair, *threshold_pair)
                            and _within(raw_pair, *threshold_pair))
            known_reason = value.get("knownDifference")
            has_known_reason = False
            if known_reason not in (None, ""):
                if not isinstance(known_reason, str) or not known_reason.strip():
                    errors.append(f"{name} : `knownDifference` invalide")
                else:
                    has_known_reason = True
            if not threshold_ok and not has_known_reason:
                errors.append(
                    f"{name} : écart hors seuil sans écart connu déclaré "
                    f"({pair[0]:.3f} ; {pair[1]:.3f} %)"
                )
            if has_known_reason:
                limits = known_differences.get(name)
                if not isinstance(limits, dict):
                    errors.append(
                        f"{name} : écart connu non déclaré dans "
                        "Data/render_screens.json"
                    )
                else:
                    limit_pair = (float(limits["maxMeanAbs"]),
                                  float(limits["maxPctOver16"]))
                    if (not _within(pair, *limit_pair)
                            or not _within(raw_pair, *limit_pair)):
                        errors.append(
                            f"{name} : écart connu hors borne "
                            f"({pair[0]:.3f} ; {pair[1]:.3f} %) > "
                            f"({limit_pair[0]:.2f} ; {limit_pair[1]:.2f} %)"
                        )
                    reported_limits = value.get("knownDifferenceLimits")
                    expected_limits = {
                        "meanAbs": limits["maxMeanAbs"],
                        "pctOver16": limits["maxPctOver16"],
                    }
                    if (reported_limits is not None
                            and reported_limits != expected_limits):
                        errors.append(
                            f"{name} : limites d'écart connu publiées différentes"
                        )
        scene_paths: dict[str, Path] = {}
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
                scene_paths[kind] = path
                if path.stat().st_mtime > report_mtime + 0.001:
                    errors.append(
                        f"{name} : {kind} plus récent que le rapport ({raw})"
                    )
        recomputed_regions: tuple = ()
        raw_regions = value.get("ignoredRegions")
        if isinstance(raw_regions, list):
            try:
                recomputed_regions = tuple(
                    tuple(int(v) for v in region) for region in raw_regions
                )
            except (TypeError, ValueError):
                recomputed_regions = ()
        if len(scene_paths) == 2:
            computed = _recompute_metrics(scene_paths["reference"],
                                          scene_paths["rendered"],
                                          recomputed_regions)
            if computed is None:
                errors.append(f"{name} : métriques impossibles à recalculer")
            else:
                if pair is not None and not _same_metrics(pair, computed):
                    errors.append(
                        f"{name} : métriques publiées différentes du recalcul "
                        f"({pair[0]:.4f} ; {pair[1]:.3f} %)"
                    )
                computed_raw = computed.get("raw", computed)
                if (isinstance(raw_value, dict) and raw_pair is not None
                        and not _same_metrics(raw_pair, computed_raw)):
                    errors.append(
                        f"{name} : métriques `raw` publiées différentes du recalcul"
                    )
                if name in known_differences:
                    try:
                        identical = (float(computed_raw["meanAbs"]) <= 0.0
                                     and float(computed_raw["pctOver16"]) <= 0.0)
                    except (KeyError, TypeError, ValueError):
                        identical = False
                    if identical:
                        errors.append(
                            f"{name} : référence identique au rendu pour un écart "
                            "connu (restaurer une vraie référence)"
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


def run_self_test(report_path: Path) -> list[str]:
    """Tests négatifs reproductibles, sans modifier le rapport publié."""
    errors: list[str] = []
    if not report_path.is_file():
        return [f"rapport absent pour l'auto-test : {_rel(report_path)}"]
    base = json.loads(report_path.read_text(encoding="utf-8"))
    with tempfile.TemporaryDirectory(prefix="gs3-visual-guard-") as temp_dir:
        temp = Path(temp_dir)

        def write_report(name: str, data: dict) -> Path:
            path = temp / name
            path.write_text(json.dumps(data, ensure_ascii=False), encoding="utf-8")
            return path

        valid_report = write_report("valid.json", base)
        if check(valid_report, 24.0):
            errors.append("auto-test : le rapport valide est refusé")

        over_cap = json.loads(json.dumps(base))
        # Dépassement calculé depuis les plafonds publiés dans le rapport :
        # un plafond relevé dans Data/render_screens.json ne rend pas
        # l'auto-test caduc.
        hangar_limits = base["scenes"]["hangar"].get("knownDifferenceLimits") or {}
        over_cap["scenes"]["hangar"]["meanAbs"] = float(
            hangar_limits.get("meanAbs", 3.5)) + 0.5
        over_cap["scenes"]["hangar"]["pctOver16"] = float(
            hangar_limits.get("pctOver16", 5.9)) + 1.0
        messages = check(write_report("over-cap.json", over_cap), 24.0)
        if not any("hors borne" in message for message in messages):
            errors.append("auto-test : un écart connu hors plafond n'est pas refusé")

        undeclared = json.loads(json.dumps(base))
        undeclared["scenes"]["mainMenu"].pop("knownDifference", None)
        undeclared["scenes"]["mainMenu"].pop("knownDifferenceLimits", None)
        messages = check(write_report("undeclared.json", undeclared), 24.0)
        if not any("sans écart connu déclaré" in message for message in messages):
            errors.append("auto-test : un écart hors seuil non déclaré n'est pas refusé")

        tampered = json.loads(json.dumps(base))
        tampered["scenes"]["hangar"]["meanAbs"] = 0.1
        tampered["scenes"]["hangar"]["pctOver16"] = 0.1
        messages = check(write_report("tampered.json", tampered), 24.0)
        if not any("différentes du recalcul" in message for message in messages):
            errors.append("auto-test : des métriques falsifiées ne sont pas refusées")

        identical_ref = temp / "mainMenu_fake.png"
        rendered_path = ROOT / "docs" / "renders" / "screens" / "main_menu.png"
        shutil.copyfile(rendered_path, identical_ref)
        identical = json.loads(json.dumps(base))
        entry = identical["scenes"]["mainMenu"]
        entry["reference"] = str(identical_ref)
        entry["meanAbs"] = 0.0
        entry["pctOver8"] = 0.0
        entry["pctOver16"] = 0.0
        entry["maxChannel"] = 0
        entry.pop("knownDifference", None)
        entry.pop("knownDifferenceLimits", None)
        messages = check(write_report("identical.json", identical), 24.0)
        if not any("référence identique au rendu" in message for message in messages):
            errors.append("auto-test : une référence identique au rendu n'est pas refusée")
    return errors


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--report", default=str(REPORT_PATH))
    parser.add_argument("--max-age-hours", type=float,
                        default=DEFAULT_MAX_AGE_HOURS)
    parser.add_argument("--self-test", action="store_true",
                        help="lance les tests négatifs reproductibles du garde-fou")
    args = parser.parse_args()
    report_path = _resolve_report_path(args.report)
    if args.self_test:
        test_errors = run_self_test(report_path)
        if test_errors:
            print("Auto-test du garde-fou visuel en échec :", file=sys.stderr)
            for error in test_errors:
                print(f"  - {error}", file=sys.stderr)
            return 1
        print("OK: auto-test du garde-fou visuel (4 tests négatifs).")
        return 0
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
