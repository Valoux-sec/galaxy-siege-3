#!/usr/bin/env python3
"""Fabrique les planètes de carte régénérées par IA (sources hors dépôt).

Entrées : sept images générées (1024 x 1024, sphère sur fond noir),
`p1.jpg` à `p7.jpg` dans `docs/art-sources/`.

Sorties : `assets/sprites/hd/DefineSprite_568_Pic_mapStar/1.png` à `7.png`,
499 x 499 RGBA, disque de 482 px centré comme les frames d'origine, alpha
circulaire adouci et couleurs de bord prolongées hors du disque. Met à jour
l'entrée `space:96` de `assets/sprites/hd/manifest.json`.

Usage :
    py -3 tools/build_ai_assets.py [--sources <dossier>] [--dry-run]
"""

from __future__ import annotations

import argparse
import hashlib
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
TARGET_DIR = ROOT / "assets" / "sprites" / "hd" / "DefineSprite_568_Pic_mapStar"
MANIFEST = ROOT / "assets" / "sprites" / "hd" / "manifest.json"

SIZE = 499
RADIUS = 241.0
CENTER = SIZE / 2.0
SUPERSAMPLE = 8
BLEED_PX = 6

# Source -> (centre x, centre y, diamètre de la sphère) mesurés sur l'image
# générée. Chaque planète est recadrée sur son disque puis ramenée au disque
# de 482 px des frames d'origine.
SOURCES = {
    1: ("p1.jpg", 509.5, 509.5, 738.0),
    2: ("p2.jpg", 505.5, 503.5, 892.0),
    3: ("p3.jpg", 496.5, 490.0, 722.0),
    4: ("p4.jpg", 505.5, 503.0, 842.0),
    5: ("p5.jpg", 503.5, 503.5, 828.0),
    6: ("p6.jpg", 510.5, 505.0, 790.0),
    7: ("p7.jpg", 497.5, 505.0, 714.0),
}

PROMPT_NOTE = (
    "Planètes Pic_mapStar 1 à 7 régénérées par IA le 19 décembre 2026 "
    "(prompts et inspiration : docs/ART-INSPIRATION-APK.md) ; images "
    "originales, aucun pixel repris des APK. Cadrage, taille et masque "
    "circulaire normalisés par tools/build_ai_assets.py."
)


def circle_mask() -> np.ndarray:
    """Masque alpha 499 x 499, disque de rayon 241 px centré, bord adouci."""
    n = SIZE * SUPERSAMPLE
    coords = (np.arange(n, dtype=np.float32) + 0.5) / SUPERSAMPLE
    dx = coords[None, :] - CENTER
    dy = coords[:, None] - CENTER
    inside = (dx * dx + dy * dy) <= RADIUS * RADIUS
    alpha = inside.reshape(SIZE, SUPERSAMPLE, SIZE, SUPERSAMPLE).mean(axis=(1, 3))
    return (alpha * 255.0 + 0.5).astype(np.uint8)


def bleed_rgb(rgb: np.ndarray, alpha: np.ndarray, passes: int = BLEED_PX) -> np.ndarray:
    """Prolonge les couleurs des pixels pleins vers les pixels transparents."""
    out = rgb.astype(np.float32).copy()
    solid = alpha > 8
    filled = solid.copy()
    for _ in range(passes):
        acc = np.zeros_like(out)
        count = np.zeros(solid.shape, dtype=np.float32)
        for dy, dx in ((-1, 0), (1, 0), (0, -1), (0, 1)):
            shifted_f = np.roll(filled, (dy, dx), axis=(0, 1))
            shifted_c = np.roll(out, (dy, dx), axis=(0, 1))
            acc += shifted_c * shifted_f[..., None]
            count += shifted_f
        grow = (~filled) & (count > 0)
        out[grow] = acc[grow] / count[grow, None]
        filled |= grow
    return np.clip(out, 0, 255).astype(np.uint8)


def build_frame(source: Path, cx: float, cy: float, diameter: float) -> Image.Image:
    image = Image.open(source).convert("RGB")
    half = diameter * (SIZE / (RADIUS * 2.0)) / 2.0
    box = (cx - half, cy - half, cx + half, cy + half)
    crop = image.crop(tuple(round(v) for v in box)).resize((SIZE, SIZE), Image.Resampling.LANCZOS)
    rgb = np.array(crop)
    alpha = circle_mask()
    rgb = bleed_rgb(rgb, alpha)
    out = np.dstack([rgb, alpha])
    return Image.fromarray(out, "RGBA")


def update_manifest(frames: list[Path]) -> None:
    if not MANIFEST.is_file():
        return
    data = json.loads(MANIFEST.read_text(encoding="utf-8"))
    records = data.get("records", {})
    entries = records.get("space:96")
    if not entries:
        raise SystemExit("manifest.json : entrée space:96 absente")
    entry = entries[0]
    for frame in entry.get("frames", []):
        path = TARGET_DIR / frame["file"]
        frame["size"] = list(Image.open(path).size)
    entry["sha256"] = hashlib.sha256((TARGET_DIR / "1.png").read_bytes()).hexdigest()
    entry["source"] = "ia"
    entry["note"] = PROMPT_NOTE
    record = {
        "dir": entry["dir"],
        "frames": [{"file": p.name, "size": list(Image.open(p).size), "sha256": hashlib.sha256(p.read_bytes()).hexdigest()}
                   for p in frames],
        "zoom": 8,
        "source": "ia",
        "note": PROMPT_NOTE,
    }
    records["space:96"] = [record]
    data["note"] = (
        "Corps 33/36/38 : upscale 8x de l'art HD du dépôt. Pièces et membres : "
        "ré-export vectoriel FFDec à 8x. Planètes de fond Space_p1/p2/p3 : images "
        "originales générées par IA le 20 décembre 2026 (inspiration Space Arena, voir "
        "docs/ART-INSPIRATION-APK.md), détourées et normalisées par "
        "tools/build_background_planets.py (images 4x/8x). Pic_mapStar : planètes "
        "régénérées par IA, cadrage normalisé "
        "(tools/build_ai_assets.py, docs/ART-INSPIRATION-APK.md). Les images HD se "
        "dessinent à la taille logique de la frame d'origine."
    )
    MANIFEST.write_text(json.dumps(data, indent=1, ensure_ascii=False) + "\n", encoding="utf-8")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--sources", default=str(ROOT / "docs" / "art-sources"),
                        help="dossier des images p1.jpg à p7.jpg (défaut : docs/art-sources)")
    parser.add_argument("--dry-run", action="store_true", help="écrit dans un dossier temporaire")
    parser.add_argument("--out", default="", help="dossier de sortie (avec --dry-run)")
    args = parser.parse_args()
    source_dir = Path(args.sources)
    if args.dry_run:
        out_dir = Path(args.out) if args.out else ROOT / "build" / "ai-planets"
    else:
        out_dir = TARGET_DIR
    out_dir.mkdir(parents=True, exist_ok=True)
    frames: list[Path] = []
    for index, (name, cx, cy, diameter) in SOURCES.items():
        source = source_dir / name
        if not source.is_file():
            raise SystemExit(f"source absente : {source}")
        frame = build_frame(source, cx, cy, diameter)
        target = out_dir / f"{index}.png"
        frame.save(target, format="PNG", optimize=True)
        frames.append(target)
        print(f"{target.relative_to(ROOT) if target.is_relative_to(ROOT) else target} : {target.stat().st_size} octets")
    if not args.dry_run:
        update_manifest(frames)
        print(f"Manifeste mis à jour : {MANIFEST.relative_to(ROOT)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
