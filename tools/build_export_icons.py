#!/usr/bin/env python3
"""Génère les icônes d'export depuis l'icône originale de l'APK.

L'icône source n'est jamais modifiée. Les fichiers produits sont des dérivés
déterministes utilisés par `export_presets.cfg` et par la fenêtre Windows.

Utilisation : python tools/build_export_icons.py
"""

from __future__ import annotations

from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "apk-work" / "apk" / "assets" / "icons" / "icon_200.png"
OUTPUT = ROOT / "assets" / "icons"


def main() -> None:
    if not SOURCE.is_file():
        raise SystemExit(f"Icône source absente : {SOURCE}")
    OUTPUT.mkdir(parents=True, exist_ok=True)
    source = Image.open(SOURCE).convert("RGBA")
    if source.size != (200, 200):
        raise SystemExit(f"Taille source inattendue : {source.size}, attendu (200, 200)")

    # Icône de fenêtre / projet.
    source.save(OUTPUT / "icon_200.png", optimize=True)

    # Icône de lancement Android (192 px).
    source.resize((192, 192), Image.Resampling.LANCZOS).save(
        OUTPUT / "icon_192.png", optimize=True
    )

    # Icône adaptative Android : logo dans la zone sûre de 432 px, fond sombre
    # prélevé dans le coin de l'icône d'origine.
    background = Image.new("RGBA", (432, 432), source.getpixel((0, 0)))
    background.save(OUTPUT / "icon_adaptive_background.png", optimize=True)
    safe = source.resize((270, 270), Image.Resampling.LANCZOS)
    foreground = Image.new("RGBA", (432, 432), (0, 0, 0, 0))
    foreground.alpha_composite(safe, ((432 - 270) // 2, (432 - 270) // 2))
    foreground.save(OUTPUT / "icon_adaptive_foreground.png", optimize=True)

    # Icône native Windows multi-résolution. Les petites tailles sont
    # rééchantillonnées depuis le PNG original, sans redessiner le logo.
    ico_sizes = [(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)]
    icon_256 = source.resize((256, 256), Image.Resampling.LANCZOS)
    icon_256.save(OUTPUT / "icon.ico", format="ICO", sizes=ico_sizes)

    for path in sorted(OUTPUT.iterdir()):
        print(f"{path.relative_to(ROOT)} : {path.stat().st_size} octets")


if __name__ == "__main__":
    main()
