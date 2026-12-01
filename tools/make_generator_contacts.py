"""Planches de contrôle du jeu de validation des générateurs.

Les images sont rendues par Godot (`--render-generators=...`), ce script ne
génère aucune texture : il compose uniquement des planches de lecture.
"""
from __future__ import annotations

import json
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
SOURCE = ROOT / "docs" / "renders" / "generators" / "validation"
OUTPUT = ROOT / "docs" / "renders" / "generators"

CELL = 220
LABEL_H = 34
COLS = 4
BG = (22, 24, 30)
PANEL = (38, 42, 52)
TEXT = (235, 235, 240)
ACCENT = (120, 190, 255)


def font(size: int):
    for name in ("consola.ttf", "arial.ttf", "DejaVuSans.ttf"):
        try:
            return ImageFont.truetype(name, size)
        except OSError:
            continue
    return ImageFont.load_default()


def load_manifest() -> list[dict]:
    path = SOURCE / "manifest.json"
    if not path.exists():
        raise SystemExit(f"manifest introuvable: {path}")
    return json.loads(path.read_text(encoding="utf-8"))["files"]


def render_contact(entries: list[dict], title: str, filename: str) -> Path:
    rows = (len(entries) + COLS - 1) // COLS
    width = COLS * CELL
    height = 58 + rows * (CELL + LABEL_H)
    sheet = Image.new("RGBA", (width, height), BG)
    draw = ImageDraw.Draw(sheet)
    draw.text((18, 14), title, fill=TEXT, font=font(22))
    draw.text((18, 40), f"{len(entries)} textures — fond quadrillé = transparence",
              fill=(150, 158, 172), font=font(12))

    for index, entry in enumerate(entries):
        col = index % COLS
        row = index // COLS
        x0 = col * CELL
        y0 = 58 + row * (CELL + LABEL_H)
        draw.rounded_rectangle((x0 + 5, y0 + 5, x0 + CELL - 5, y0 + CELL - 5),
                               radius=6, fill=PANEL)
        # damier de transparence
        step = 14
        for yy in range(y0 + 9, y0 + CELL - 9, step):
            for xx in range(x0 + 9, x0 + CELL - 9, step):
                shade = (54, 58, 68) if ((xx // step + yy // step) % 2 == 0) else (44, 48, 58)
                draw.rectangle((xx, yy, min(xx + step - 1, x0 + CELL - 9),
                                min(yy + step - 1, y0 + CELL - 9)), fill=shade)
        image_path = ROOT / entry["path"]
        if not image_path.exists():
            draw.text((x0 + 16, y0 + 16), "MANQUANT", fill=(255, 90, 90), font=font(16))
            continue
        image = Image.open(image_path).convert("RGBA")
        scale = min((CELL - 28) / image.width, (CELL - 28) / image.height)
        image = image.resize((max(1, round(image.width * scale)),
                              max(1, round(image.height * scale))), Image.Resampling.NEAREST)
        px = x0 + (CELL - image.width) // 2
        py = y0 + (CELL - image.height) // 2
        sheet.alpha_composite(image, (px, py))
        draw.text((x0 + 12, y0 + CELL - 2),
                  f"{entry['label']}  seed {entry['seed']}  L{entry.get('level', 0)}",
                  fill=TEXT, font=font(12))
        draw.text((x0 + 12, y0 + CELL + 13),
                  f"{entry['width']}x{entry['height']}  alpha {entry['metrics']['coverage']:.3f}",
                  fill=ACCENT, font=font(11))

    out = OUTPUT / filename
    sheet.convert("RGB").save(out)
    print(f"contact: {out} ({len(entries)} textures)")
    return out


def main() -> None:
    entries = load_manifest()
    by_category: dict[str, list[dict]] = {}
    for entry in entries:
        by_category.setdefault(entry["category"], []).append(entry)

    titles = {
        "gun": "Armes — generateGun / getGunTextureFrame",
        "module": "Modules — getModuleFrame",
        "rocket": "Roquettes — generateRocket",
        "alien": "Aliens — Galaxy.generateAlien",
    }
    for category in ("gun", "module", "rocket", "alien"):
        render_contact(sorted(by_category[category], key=lambda e: e["index"]),
                       titles[category], f"validation-{category}s.png")

    render_contact(sorted(entries, key=lambda e: (e["category"], e["index"])),
                   "Vue d'ensemble du jeu de validation", "validation-overview.png")


if __name__ == "__main__":
    main()
