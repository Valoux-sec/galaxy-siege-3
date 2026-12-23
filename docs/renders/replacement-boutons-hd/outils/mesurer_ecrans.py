#!/usr/bin/env python3
"""Mesure les écarts pixel à pixel entre les rendus avant et après.

Écrit build/buttons-hd-plan/mesures.json, au format attendu par
assembler_livrables.py : pour chaque écran présent dans les deux dossiers,
pixels dont l'écart maximal par canal dépasse 16/255, pourcentage, moyenne des
écarts absolus et boîte englobante (x0, y0, x1, y1 inclusifs).
"""
from __future__ import annotations

import argparse
import json
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[4]
WORK = ROOT / "build" / "buttons-hd-plan"
THRESHOLD = 16


def measure(before_path: Path, after_path: Path) -> dict:
    with Image.open(before_path) as before_image, Image.open(after_path) as after_image:
        before = np.asarray(before_image.convert("RGB")).astype(np.int16)
        after = np.asarray(after_image.convert("RGB")).astype(np.int16)
    if before.shape != after.shape:
        raise ValueError(f"tailles différentes : {before_path.name}")
    diff = np.abs(before - after)
    mask = diff.max(axis=2) > THRESHOLD
    changed = int(mask.sum())
    height, width = mask.shape
    bbox = None
    if changed:
        ys, xs = np.where(mask)
        bbox = [int(xs.min()), int(ys.min()), int(xs.max()), int(ys.max())]
    return {
        "changedPixels": changed,
        "pctChanged": round(100.0 * changed / (width * height), 4),
        "meanAbs": round(float(diff.mean()), 4),
        "bbox": bbox,
    }


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__,
                                     formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--avant", type=Path, default=WORK / "avant")
    parser.add_argument("--apres", type=Path, default=WORK / "apres")
    parser.add_argument("--out", type=Path, default=WORK / "mesures.json")
    args = parser.parse_args()
    avant = args.avant if args.avant.is_absolute() else ROOT / args.avant
    apres = args.apres if args.apres.is_absolute() else ROOT / args.apres
    out = args.out if args.out.is_absolute() else ROOT / args.out
    metrics: dict[str, dict] = {}
    for path in sorted(avant.glob("*.png")):
        if (apres / path.name).is_file():
            metrics[path.stem] = measure(path, apres / path.name)
    if not metrics:
        raise SystemExit("ERREUR : aucune paire PNG avant/après")
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(json.dumps(metrics, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    for name, item in metrics.items():
        print(f"{name:10} {item['changedPixels']:6} px  {item['pctChanged']:.3f} %")
    print("Mesures écrites :", out)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
