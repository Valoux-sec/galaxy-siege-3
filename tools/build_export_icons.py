#!/usr/bin/env python3
"""Génère les icônes d'export depuis l'icône Reborn régénérée par IA.

La source est l'image originale `docs/art-sources/icon_reborn_1024.png`
(voir `docs/ART-INSPIRATION-APK.md`). Les fichiers produits sont des dérivés
déterministes utilisés par `export_presets.cfg` et par la fenêtre Windows.

Utilisation : python tools/build_export_icons.py
"""

from __future__ import annotations

from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "docs" / "art-sources" / "icon_reborn_1024.png"
OUTPUT = ROOT / "assets" / "icons"


def corner_color(source: Image.Image) -> tuple[int, int, int]:
    """Couleur de fond adaptative : moyenne des quatre coins de la source."""
    width, height = source.size
    corners = [(0, 0), (width - 1, 0), (0, height - 1), (width - 1, height - 1)]
    pixels = [source.getpixel(point) for point in corners]
    return tuple(round(sum(pixel[channel] for pixel in pixels) / 4.0) for channel in range(3))


def main() -> None:
    if not SOURCE.is_file():
        raise SystemExit(f"Icône source absente : {SOURCE}")
    OUTPUT.mkdir(parents=True, exist_ok=True)
    source = Image.open(SOURCE).convert("RGBA")
    if source.size != (1024, 1024):
        raise SystemExit(f"Taille source inattendue : {source.size}, attendu (1024, 1024)")

    # Icône de fenêtre / projet.
    source.resize((200, 200), Image.Resampling.LANCZOS).save(
        OUTPUT / "icon_200.png", optimize=True
    )

    # Icône de lancement Android (192 px).
    source.resize((192, 192), Image.Resampling.LANCZOS).save(
        OUTPUT / "icon_192.png", optimize=True
    )

    # Icône adaptative Android : le visuel plein cadre occupe le calque
    # avant-plan (le lanceur applique son masque sur la zone centrale) et le
    # fond reprend la couleur des coins, sans dépendre d'aucun asset d'APK.
    background = Image.new("RGBA", (432, 432), corner_color(source) + (255,))
    background.save(OUTPUT / "icon_adaptive_background.png", optimize=True)
    foreground = source.resize((432, 432), Image.Resampling.LANCZOS)
    foreground.save(OUTPUT / "icon_adaptive_foreground.png", optimize=True)

    # Icône native Windows multi-résolution.
    ico_sizes = [(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)]
    icon_256 = source.resize((256, 256), Image.Resampling.LANCZOS)
    icon_256.save(OUTPUT / "icon.ico", format="ICO", sizes=ico_sizes)

    outputs = ["icon_200.png", "icon_192.png", "icon_adaptive_background.png",
               "icon_adaptive_foreground.png", "icon.ico"]
    for name in outputs:
        path = OUTPUT / name
        print(f"{path.relative_to(ROOT)} : {path.stat().st_size} octets")


if __name__ == "__main__":
    main()
