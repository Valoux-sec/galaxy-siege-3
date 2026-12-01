#!/usr/bin/env python3
"""Copie les sprites et la police utilisés par le jeu vers les ressources
importables par Godot.

Les exports ne peuvent pas lire les PNG de `apk-work/` avec `Image.load_from_file`
(ce dossier est un dossier d'extraction ignoré par Godot). Cette copie conserve
les octets d'origine et permet à l'export de les inclure dans le PCK/APK.
Les fichiers sont identiques ; les originaux restent dans `apk-work/`.

Utilisation : python tools/sync_export_assets.py
"""

from __future__ import annotations

import shutil
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SPRITES_SOURCE = ROOT / "apk-work" / "decompiled" / "sprites"
SPRITES_TARGET = ROOT / "assets" / "sprites" / "decompiled"
FONT_SOURCE = ROOT / "apk-work" / "extract" / "data" / "fonts" / "172_Days.ttf"
FONT_TARGET = ROOT / "assets" / "fonts" / "172_Days.ttf"


def copy_tree(source: Path, target: Path) -> int:
    count = 0
    for path in sorted(source.rglob("*")):
        if not path.is_file() or path.suffix.lower() != ".png":
            continue
        relative = path.relative_to(source)
        destination = target / relative
        destination.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(path, destination)
        count += 1
    return count


def main() -> None:
    if not SPRITES_SOURCE.is_dir():
        raise SystemExit(f"Sprites source absents : {SPRITES_SOURCE}")
    if not FONT_SOURCE.is_file():
        raise SystemExit(f"Police source absente : {FONT_SOURCE}")
    count = copy_tree(SPRITES_SOURCE, SPRITES_TARGET)
    FONT_TARGET.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(FONT_SOURCE, FONT_TARGET)
    print(f"{count} PNG copiés vers {SPRITES_TARGET.relative_to(ROOT)}")
    print(f"Police copiée vers {FONT_TARGET.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
