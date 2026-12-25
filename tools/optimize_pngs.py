#!/usr/bin/env python3
"""Ré-encode les PNG sans perte (pixels identiques, fichiers plus petits).

Usage :
    python tools/optimize_pngs.py [dossier | fichier ...] [--workers N]

Par défaut, traite tout `assets/`. Chaque fichier n'est remplacé que si :
- le nouvel encodage est strictement plus petit ;
- la réouverture donne exactement les mêmes dimensions, mode, palette,
  transparence et pixels décodés (comparaison octet par octet du RGBA).
Les PNG animés (APNG) et les fichiers en erreur sont ignorés sans modification.
"""
from __future__ import annotations

import argparse
import io
import os
import sys
import tempfile
from concurrent.futures import ProcessPoolExecutor, as_completed
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]


def _signature(im: Image.Image):
    """Signature sémantique : mode, taille, transparence, pixels RGBA."""
    im.load()
    rgba = im.convert("RGBA").tobytes()
    transparency = im.info.get("transparency")
    return (im.mode, im.size, transparency, rgba)


def optimize_one(path_str: str) -> dict:
    path = Path(path_str)
    result = {
        "path": path_str,
        "before": 0,
        "after": 0,
        "status": "skipped",
        "error": "",
    }
    try:
        before = path.stat().st_size
        result["before"] = before
        with Image.open(path) as src:
            if getattr(src, "n_frames", 1) > 1:
                result["error"] = "png animé"
                result["after"] = before
                return result
            src.load()
            mode = src.mode
            ref = _signature(src)
            palette = src.getpalette() if mode == "P" else None
            kwargs = {"format": "PNG", "optimize": True, "compress_level": 9}
            if "transparency" in src.info:
                kwargs["transparency"] = src.info["transparency"]
            if "icc_profile" in src.info:
                kwargs["icc_profile"] = src.info["icc_profile"]
            # Copie pour éviter toute altération de la source pendant l'encodage.
            work = src.copy() if mode != "P" else src
            if mode == "P":
                # copy() perd parfois l'info de transparence : on encode l'original.
                work = src
            buffer = io.BytesIO()
            work.save(buffer, **kwargs)
            data = buffer.getvalue()
        result["after"] = before
        if len(data) >= before:
            return result
        with Image.open(io.BytesIO(data)) as check:
            if getattr(check, "n_frames", 1) > 1:
                result["error"] = "png animé après encodage"
                return result
            check.load()
            same = _signature(check) == ref and check.mode == mode
            if mode == "P":
                same = same and check.getpalette() == palette
            if not same:
                result["error"] = "pixels différents après encodage"
                return result
        fd, tmp_name = tempfile.mkstemp(
            prefix=path.name + ".", suffix=".tmp", dir=str(path.parent)
        )
        try:
            with os.fdopen(fd, "wb") as tmp:
                tmp.write(data)
            os.replace(tmp_name, path)
        finally:
            if os.path.exists(tmp_name):
                os.unlink(tmp_name)
        result["after"] = len(data)
        result["status"] = "optimized"
        return result
    except Exception as exc:  # noqa: BLE001 - un fichier illisible ne doit pas arrêter le lot
        result["error"] = f"{type(exc).__name__}: {exc}"
        return result


def collect(targets: list[str]) -> list[Path]:
    files: list[Path] = []
    for target in targets:
        path = Path(target)
        if not path.is_absolute():
            path = ROOT / path
        if path.is_dir():
            files.extend(sorted(p for p in path.rglob("*.png") if p.is_file()))
        elif path.is_file() and path.suffix.lower() == ".png":
            files.append(path)
    # dédoublonne en conservant l'ordre
    seen: set[str] = set()
    unique: list[Path] = []
    for path in files:
        key = str(path.resolve())
        if key not in seen:
            seen.add(key)
            unique.append(path)
    return unique


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("targets", nargs="*", default=["assets"])
    parser.add_argument("--workers", type=int, default=min(8, os.cpu_count() or 4))
    args = parser.parse_args(argv)
    files = collect(args.targets)
    if not files:
        print("Aucun PNG trouvé.")
        return 1
    workers = max(1, args.workers)
    results: list[dict] = []
    if workers == 1 or len(files) == 1:
        for path in files:
            results.append(optimize_one(str(path)))
    else:
        with ProcessPoolExecutor(max_workers=workers) as pool:
            futures = {pool.submit(optimize_one, str(path)): path for path in files}
            for index, future in enumerate(as_completed(futures), 1):
                results.append(future.result())
                if index % 100 == 0 or index == len(futures):
                    print(f"  {index}/{len(futures)} fichiers traités", flush=True)

    optimized = [r for r in results if r["status"] == "optimized"]
    skipped = [r for r in results if r["status"] != "optimized"]
    before_total = sum(r["before"] for r in results)
    after_total = sum(r["after"] for r in results)
    saved = before_total - after_total
    print()
    print(f"PNG traités : {len(results)} (optimisés : {len(optimized)}, inchangés/ignorés : {len(skipped)})")
    print(f"Taille avant : {before_total} octets ({before_total / 1048576:.2f} Mio)")
    print(f"Taille après : {after_total} octets ({after_total / 1048576:.2f} Mio)")
    print(f"Gain        : {saved} octets ({saved / 1048576:.2f} Mio, {saved * 100 / before_total:.1f} %)")
    errors = [r for r in skipped if r["error"]]
    if errors:
        print(f"Fichiers avec exception/refus : {len(errors)}")
        for r in errors[:20]:
            print(f"  - {Path(r['path']).relative_to(ROOT) if Path(r['path']).is_relative_to(ROOT) else r['path']}: {r['error']}")
    top = sorted(optimized, key=lambda r: r["before"] - r["after"], reverse=True)[:10]
    if top:
        print("Top 10 des gains :")
        for r in top:
            rel = Path(r["path"]).relative_to(ROOT) if Path(r["path"]).is_relative_to(ROOT) else r["path"]
            print(f"  {r['before'] - r['after']:>9} o  {r['before']:>9} -> {r['after']:>9}  {rel}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
