#!/usr/bin/env python3
"""Génère l'atlas de police bitmap original (texture 16) avec Days One (OFL).

Remplace l'ancien atlas `Font_clip_title` extrait de Galaxy Siege 3 par une
planche de glyphes Days One dessinée par ce script. Le fichier garde son
chemin, ses dimensions (1025 x 456) et son rôle dans `Data/textures.json`.
Met à jour `Data/fonts.json` et l'empreinte de sortie de `Data/manifest.json`.

Usage : python tools/build_original_font_atlas.py
"""
from __future__ import annotations

import hashlib
import json
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
TTF = ROOT / "assets/fonts/DaysOne-Regular.ttf"
ATLAS = ROOT / "assets/sprites/decompiled/DefineSprite_181_Font_clip_title/1.png"
FONTS_JSON = ROOT / "Data/fonts.json"
MANIFEST = ROOT / "Data/manifest.json"

SIZE = (1025, 456)
COLUMNS = 21
ROWS = 9
CELL = 48
ORIGIN = (8, 8)

# 153 glyphes : ASCII imprimable, lettres accentuées latines, symboles.
CHARSET = (
    "".join(chr(code) for code in range(33, 127))
    + "ÀÁÂÄÆÇÈÉÊËÎÏÔÖÙÛÜŸàáâäæçèéêëîïôöùûüÿ"
    + "«»…—–°€£¥×÷±©®™•←→↑↓★☆♥"
)
assert len(set(CHARSET)) == len(CHARSET) and len(CHARSET) <= COLUMNS * ROWS


def main() -> int:
    font = ImageFont.truetype(str(TTF), 34)
    image = Image.new("RGBA", SIZE, (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    for index, char in enumerate(CHARSET):
        column = index % COLUMNS
        row = index // COLUMNS
        left = ORIGIN[0] + column * CELL
        top = ORIGIN[1] + row * CELL
        box = draw.textbbox((0, 0), char, font=font)
        width = box[2] - box[0]
        height = box[3] - box[1]
        x = left + (CELL - width) // 2 - box[0]
        y = top + (CELL - height) // 2 - box[1]
        draw.text((x + 2, y + 2), char, font=font, fill=(6, 14, 28, 235))
        draw.text((x, y), char, font=font, fill=(226, 244, 255, 255))
    ATLAS.parent.mkdir(parents=True, exist_ok=True)
    image.save(ATLAS, optimize=True)
    check = Image.open(ATLAS)
    assert check.size == SIZE, f"atlas {check.size} != {SIZE}"
    assert check.mode == "RGBA", f"mode {check.mode} != RGBA"
    painted = sum(1 for pixel in check.getdata() if pixel[3] > 0)
    assert painted > len(CHARSET) * 20, f"atlas trop vide ({painted} pixels opaques)"
    check.close()

    fonts = {
        "fonts": [
            {
                "id": 1,
                "texture": 16,
                "glyphs": len(CHARSET),
                "ttf": "DaysOne-Regular.ttf",
                "fontName": "Days One",
                "source": "Original (OFL 1.1), atlas généré par tools/build_original_font_atlas.py",
            }
        ]
    }
    FONTS_JSON.write_text(
        json.dumps(fonts, ensure_ascii=False, indent=2) + "\n", encoding="utf-8",
        newline="\n",
    )
    manifest = json.loads(MANIFEST.read_text(encoding="utf-8"))
    payload = FONTS_JSON.read_bytes()
    manifest["outputs"]["fonts"] = {
        "file": "fonts.json",
        "bytes": len(payload),
        "sha256": hashlib.sha256(payload).hexdigest(),
    }
    MANIFEST.write_text(
        json.dumps(manifest, ensure_ascii=False, indent=1) + "\n", encoding="utf-8",
        newline="\n",
    )
    print(f"Atlas {ATLAS.relative_to(ROOT).as_posix()} : {check.size[0]}x{check.size[1]}, {len(CHARSET)} glyphes Days One, {painted} pixels peints.")
    print(f"Data/fonts.json : {len(payload)} o, sha256 {manifest['outputs']['fonts']['sha256'][:16]}…")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
