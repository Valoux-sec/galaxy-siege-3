#!/usr/bin/env python3
"""Compare les rendus Godot aux captures de référence du viewer HTML.

Références : docs/renders/reference/<scene>.png  (820 x 480, viewer HTML)
Rendus     : docs/renders/godot/<scene>.png      (820 x 480, SubViewport Godot)

Écrit docs/renders/compare/report.json et une image d'écart amplifiée par scène.
Code de sortie 1 si une scène manque, si les tailles diffèrent ou si les seuils
de tolérance sont dépassés.

Usage :
    python tools/compare_renders.py
    python tools/compare_renders.py --threshold-mean 1.5 --threshold-pct 1.0
"""
from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageStat

ROOT = Path(__file__).resolve().parents[1]
REFERENCE_DIR = ROOT / "docs" / "renders" / "reference"
GODOT_DIR = ROOT / "docs" / "renders" / "godot"
OUTPUT_DIR = ROOT / "docs" / "renders" / "compare"

HARD_THRESHOLD = 16       # écart maximal par canal considéré comme visible
SOFT_THRESHOLD = 8


def metrics(reference: Image.Image, rendered: Image.Image) -> dict:
    difference = ImageChops.difference(reference, rendered)
    stats = ImageStat.Stat(difference)
    mean = sum(stats.mean) / 3.0
    pixels = list(difference.getdata())
    total = len(pixels)
    over_soft = sum(1 for pixel in pixels if max(pixel) > SOFT_THRESHOLD)
    over_hard = sum(1 for pixel in pixels if max(pixel) > HARD_THRESHOLD)
    return {
        "meanAbs": round(mean, 4),
        "pctOver8": round(100.0 * over_soft / total, 3),
        "pctOver16": round(100.0 * over_hard / total, 3),
        "maxChannel": int(stats.extrema and max(band[1] for band in stats.extrema)),
    }


def amplified_difference(reference: Image.Image, rendered: Image.Image) -> Image.Image:
    difference = ImageChops.difference(reference, rendered)
    return difference.point(lambda value: min(255, value * 8))


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--threshold-mean", type=float, default=2.0,
                        help="écart absolu moyen maximal (0-255), défaut 2.0")
    parser.add_argument("--threshold-pct", type=float, default=1.5,
                        help="%% maximal de pixels au-delà de 16, défaut 1.5")
    parser.add_argument("--references", type=Path, default=REFERENCE_DIR)
    parser.add_argument("--godot", type=Path, default=GODOT_DIR)
    args = parser.parse_args()

    if not args.references.is_dir():
        print(f"Répertoire de références absent : {args.references}", file=sys.stderr)
        return 1
    if not args.godot.is_dir():
        print(f"Répertoire de rendus Godot absent : {args.godot}", file=sys.stderr)
        return 1

    scenes = json.loads((ROOT / "Data" / "scenes.json").read_text(encoding="utf-8"))["scenes"]
    scene_names = list(scenes.keys())

    OUTPUT_DIR.mkdir(parents=True, exist_ok=True)
    report = {
        "thresholds": {"meanAbs": args.threshold_mean, "pctOver16": args.threshold_pct},
        "referenceDir": str(args.references.relative_to(ROOT)),
        "godotDir": str(args.godot.relative_to(ROOT)),
        "scenes": {},
        "ok": True,
        "errors": [],
    }

    print(f"{'scène':14} {'moy.':>7} {'>8':>7} {'>16':>7} {'max':>5}  état")
    for scene_name in scene_names:
        reference_path = args.references / f"{scene_name}.png"
        rendered_path = args.godot / f"{scene_name}.png"
        if not reference_path.exists() or not rendered_path.exists():
            missing = []
            if not reference_path.exists():
                missing.append(str(reference_path))
            if not rendered_path.exists():
                missing.append(str(rendered_path))
            report["errors"].append({"scene": scene_name, "missing": missing})
            report["ok"] = False
            print(f"{scene_name:14} {'-':>7} {'-':>7} {'-':>7} {'-':>5}  MANQUANT")
            continue

        reference = Image.open(reference_path).convert("RGB")
        rendered = Image.open(rendered_path).convert("RGB")
        if reference.size != rendered.size:
            report["errors"].append({
                "scene": scene_name,
                "sizeMismatch": [list(reference.size), list(rendered.size)],
            })
            report["ok"] = False
            print(f"{scene_name:14} tailles différentes {reference.size} / {rendered.size}")
            continue

        values = metrics(reference, rendered)
        values["reference"] = str(reference_path.relative_to(ROOT))
        values["rendered"] = str(rendered_path.relative_to(ROOT))
        values["ok"] = (values["meanAbs"] <= args.threshold_mean
                        and values["pctOver16"] <= args.threshold_pct)
        report["scenes"][scene_name] = values
        if not values["ok"]:
            report["ok"] = False

        amplified_difference(reference, rendered).save(OUTPUT_DIR / f"{scene_name}.diff.png")
        status = "OK" if values["ok"] else "ÉCART"
        print(f"{scene_name:14} {values['meanAbs']:7.3f} {values['pctOver8']:6.2f}% "
              f"{values['pctOver16']:6.2f}% {values['maxChannel']:5d}  {status}")

    (OUTPUT_DIR / "report.json").write_text(
        json.dumps(report, indent=1, ensure_ascii=False) + "\n", encoding="utf-8")
    print(f"\nRapport : {(OUTPUT_DIR / 'report.json').relative_to(ROOT)}")
    if report["errors"]:
        for error in report["errors"]:
            print(f"  erreur : {error}", file=sys.stderr)
    print("Résultat :", "OK" if report["ok"] else "ÉCHEC")
    return 0 if report["ok"] else 1


if __name__ == "__main__":
    raise SystemExit(main())
