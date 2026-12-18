#!/usr/bin/env python3
"""Rééchantillonne les grands fonds fournis en 3× pour les écrans 1080p/1440p/4K.

Sources : `assets/sprites/fonddujeu.png` (menu, 1376 x 768) et
`assets/sprites/backgroundhangar.png` (hangar et portail Faille, 1344 x 756).
Les versions HD sont écrites dans `assets/sprites/hd/` (WebP qualité 98) :
4128 x 2304 et 4032 x 2268, soit plus que la largeur 4K. Le rééchantillonnage
Lanczos puis une accentuation légère (UnsharpMask) gardent les contours nets
sans modifier la composition ni les couleurs.

Usage : python tools/upscale_hd_backdrops.py
"""
from pathlib import Path

from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
JOBS = [
    ("assets/sprites/fonddujeu.png", "assets/sprites/hd/fonddujeu_hd.webp"),
    ("assets/sprites/backgroundhangar.png", "assets/sprites/hd/backgroundhangar_hd.webp"),
]
SCALE = 3
UNSHARP_RADIUS = 2.0
UNSHARP_PERCENT = 55
UNSHARP_THRESHOLD = 2
WEBP_QUALITY = 98


def main() -> None:
    for source_name, target_name in JOBS:
        source_path = ROOT / source_name
        target_path = ROOT / target_name
        target_path.parent.mkdir(parents=True, exist_ok=True)
        with Image.open(source_path) as source:
            image = source.convert("RGB")
        enlarged = image.resize(
            (image.width * SCALE, image.height * SCALE), Image.Resampling.LANCZOS
        )
        enlarged = enlarged.filter(
            ImageFilter.UnsharpMask(
                radius=UNSHARP_RADIUS,
                percent=UNSHARP_PERCENT,
                threshold=UNSHARP_THRESHOLD,
            )
        )
        enlarged.save(target_path, "WEBP", quality=WEBP_QUALITY, method=6)
        print(f"{target_name}: {enlarged.width}x{enlarged.height} ({target_path.stat().st_size} o)")


if __name__ == "__main__":
    main()
