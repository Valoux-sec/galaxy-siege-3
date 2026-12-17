"""Validation indépendante des PNG produits par --render-generators.

Ce script ne génère rien : il contrôle le manifeste et les images écrites par
Godot. Il complète --verify-generators (test GDScript de reproductibilité) par
une lecture Pillow des dimensions, de l'alpha et des boîtes visibles.
"""
from __future__ import annotations

import argparse
import hashlib
import json
from collections import Counter, defaultdict
from pathlib import Path

from PIL import Image

from check_counters import display_path, report_root

ROOT = Path(__file__).resolve().parent.parent
VALIDATION = ROOT / "docs" / "renders" / "generators" / "validation"
MANIFEST = VALIDATION / "manifest.json"
OUTPUT = ROOT / "docs" / "renders" / "generators" / "validation-report.json"
EXPECTED_COUNTS = {"gun": 12, "module": 12, "rocket": 12, "alien": 36}
EXPECTED_SIZES = {"gun": (64, 64), "module": (64, 64), "rocket": (64, 32)}


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for block in iter(lambda: stream.read(65536), b""):
            digest.update(block)
    return digest.hexdigest()


def expected_size(entry: dict) -> tuple[int, int]:
    if entry["category"] == "alien":
        return (64, 64) if entry["size"] == 2 else (128, 128)
    return EXPECTED_SIZES[entry["category"]]


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--report-dir", default=None,
                        help="racine des rapports (défaut : GS3_REPORT_DIR ou build/reports)")
    args = parser.parse_args()
    verify_path = report_root(args.report_dir) / "generators" / "verify-report.json"
    if not MANIFEST.exists():
        raise SystemExit(f"manifeste absent : {MANIFEST} (lancer --render-generators)")
    data = json.loads(MANIFEST.read_text(encoding="utf-8"))
    entries = data["files"]
    failures: list[str] = []
    category_counts = Counter(entry["category"] for entry in entries)
    if category_counts != EXPECTED_COUNTS:
        failures.append(f"répartition inattendue : {dict(category_counts)}")
    if len(entries) != 72:
        failures.append(f"72 entrées attendues, {len(entries)} présentes")

    seeds_by_category: dict[str, set[int]] = defaultdict(set)
    hashes_by_category: dict[str, set[str]] = defaultdict(set)
    stats: dict[str, dict] = {}
    for category in EXPECTED_COUNTS:
        subset = [entry for entry in entries if entry["category"] == category]
        seeds_by_category[category] = {int(entry["seed"]) for entry in subset}
        coverages = []
        colors = []
        bboxes = []
        for entry in subset:
            path = ROOT / entry["path"]
            if not path.exists():
                failures.append(f"PNG absent : {entry['path']}")
                continue
            size = expected_size(entry)
            image = Image.open(path).convert("RGBA")
            if image.size != size:
                failures.append(f"{path.name}: {image.size} au lieu de {size}")
            alpha = image.getchannel("A")
            if alpha.getbbox() is None:
                failures.append(f"{path.name}: image entièrement transparente")
            coverage = sum(1 for value in alpha.getdata() if value > 8) / (image.width * image.height)
            if coverage < 0.002:
                failures.append(f"{path.name}: couverture alpha trop faible ({coverage:.4f})")
            coverages.append(coverage)
            colors.append(len(set(image.getdata())))
            bboxes.append(alpha.getbbox())
            hashes_by_category[category].add(sha256(path))
        stats[category] = {
            "entries": len(subset),
            "seeds": sorted(seeds_by_category[category]),
            "distinctSeedCount": len(seeds_by_category[category]),
            "distinctImages": len(hashes_by_category[category]),
            "coverageMin": round(min(coverages), 4) if coverages else None,
            "coverageMax": round(max(coverages), 4) if coverages else None,
            "colorsMin": min(colors) if colors else None,
            "colorsMax": max(colors) if colors else None,
            "bboxUnion": [min(b[0] for b in bboxes), min(b[1] for b in bboxes),
                          max(b[2] for b in bboxes), max(b[3] for b in bboxes)] if bboxes else None,
        }
        if len(seeds_by_category[category]) < 10:
            failures.append(f"{category}: moins de 10 seeds distinctes")
        if len(hashes_by_category[category]) < 2:
            failures.append(f"{category}: aucune variation entre seeds")

    verify = json.loads(verify_path.read_text(encoding="utf-8")) if verify_path.exists() else None
    if verify is None:
        failures.append("verify-report.json absent (lancer --verify-generators)")
    elif not verify.get("ok"):
        failures.append("--verify-generators n'est pas OK")

    report = {
        "ok": not failures,
        "generator": "tools/validate_generators.py",
        "manifest": str(MANIFEST.relative_to(ROOT)),
        "entries": len(entries),
        "categoryCounts": dict(category_counts),
        "seedCountPerCategory": {key: len(value) for key, value in seeds_by_category.items()},
        "categories": stats,
        "verifyReport": display_path(verify_path) if verify else None,
        "seedSensitivity": verify.get("seedSensitivity") if verify else None,
        "failures": failures,
        "notes": [
            "Les PNG sont lus tels quels ; aucune texture n'est réassemblée ici.",
            "Les captures de l'original ne fournissent pas d'image par seed : "
            "la comparaison reste structurelle et visuelle, pas pixel à pixel.",
        ],
    }
    OUTPUT.write_text(json.dumps(report, indent=2, ensure_ascii=False), encoding="utf-8")
    print(json.dumps({"ok": report["ok"], "entries": len(entries),
                      "failures": failures, "output": str(OUTPUT)}, ensure_ascii=False, indent=2))
    raise SystemExit(0 if report["ok"] else 1)


if __name__ == "__main__":
    main()
