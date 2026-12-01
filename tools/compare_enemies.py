#!/usr/bin/env python3
"""Planche de contrôle des captures de l'étape 5.

Référence disponible : docs/renders/reference/level1.png, capture du viewer
statique. Elle ne contient ni vague, ni ennemi, ni boss, ni animation runtime.
Le script vérifie la présence et la taille des captures, produit une planche
côte à côte et un rapport descriptif. Il ne prétend pas mesurer une égalité
pixel avec une vidéo de gameplay originale, qui n'est pas fournie.

Sorties :
    docs/renders/enemies/comparison.png
    docs/renders/enemies/comparison-report.json
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
REFERENCE = ROOT / "docs" / "renders" / "reference" / "level1.png"
RENDER_DIR = ROOT / "docs" / "renders" / "enemies"
REPORT = RENDER_DIR / "render-report.json"

CAPTURES = [
    ("aliens-sizes", "Trois tailles d'Alien et grand alien avec ses mains"),
    ("wave-formation", "Formation de vague contrôlée"),
    ("spy", "AlienSpy en approche"),
    ("boss-niveau0", "Cœur et faisceaux, niveau 0"),
    ("boss-niveau4", "Base avec parties, niveau 4"),
    ("boss-niveau30", "Base complète, niveau 30"),
    ("boss-niveau127", "Base maximale, niveau 127"),
    ("beams", "AlienBeamer du cœur"),
    ("base-rays", "AlienBaseRay latéral"),
    ("boss-destruction", "Destruction du cœur et explosions"),
]


def contact_sheet(images: list[tuple[str, Image.Image]]) -> Image.Image:
    cell_width, cell_height = 820, 480
    header = 28
    gap = 12
    columns = 2
    rows = (len(images) + columns - 1) // columns
    sheet = Image.new(
        "RGB",
        (columns * cell_width + (columns + 1) * gap,
         rows * (cell_height + header) + (rows + 1) * gap),
        (16, 20, 28),
    )
    draw = ImageDraw.Draw(sheet)
    for index, (label, image) in enumerate(images):
        column = index % columns
        row = index // columns
        x = gap + column * (cell_width + gap)
        y = gap + row * (cell_height + header + gap)
        draw.text((x + 4, y + 6), label, fill=(224, 238, 250))
        sheet.paste(image, (x, y + header))
    return sheet


def main() -> int:
    if not REFERENCE.exists():
        print(f"Référence absente : {REFERENCE}", file=sys.stderr)
        return 1
    reference = Image.open(REFERENCE).convert("RGB")
    if reference.size != (820, 480):
        print(f"Référence inattendue : {reference.size}", file=sys.stderr)
        return 1
    data = {}
    if REPORT.exists():
        data = json.loads(REPORT.read_text(encoding="utf-8"))
    by_name = {entry["name"]: entry for entry in data.get("captures", [])}
    report = {
        "reference": str(REFERENCE.relative_to(ROOT)),
        "referenceIsStaticViewer": True,
        "comparableToGameplayVideo": False,
        "ok": True,
        "notes": [
            "Aucune vidéo de gameplay originale n'est disponible.",
            "La référence statique ne contient ni ennemis, ni vagues, ni boss.",
            "Les captures sont des états déterministes du portage Godot.",
            "Les timings et trajectoires sont vérifiés par enemy_tests.gd, pas par pixel.",
        ],
        "captures": {},
    }
    images = [("Référence statique — niveau 1", reference)]
    for name, description in CAPTURES:
        path = RENDER_DIR / f"{name}.png"
        if not path.exists():
            print(f"Capture absente : {path}", file=sys.stderr)
            report["ok"] = False
            continue
        image = Image.open(path).convert("RGB")
        if image.size != reference.size:
            print(f"Taille différente pour {name}: {image.size}", file=sys.stderr)
            report["ok"] = False
            continue
        entry = by_name.get(name, {})
        report["captures"][name] = {
            "description": description,
            "rendered": str(path.relative_to(ROOT)),
            "image": list(image.size),
            "level": entry.get("level"),
            "phase": entry.get("phase"),
            "camera": entry.get("camera"),
            "enemyCount": (entry.get("enemies", {}) or {}).get("enemyCount"),
            "bossParts": ((entry.get("enemies", {}) or {}).get("boss", {}) or {}).get("partCount"),
        }
        images.append((f"{name} — {description}", image))
    RENDER_DIR.mkdir(parents=True, exist_ok=True)
    contact_sheet(images).save(RENDER_DIR / "comparison.png")
    (RENDER_DIR / "comparison-report.json").write_text(
        json.dumps(report, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(f"Planche : {(RENDER_DIR / 'comparison.png').relative_to(ROOT)}")
    print(f"Rapport : {(RENDER_DIR / 'comparison-report.json').relative_to(ROOT)}")
    print("Comparaison pixel avec une vidéo originale : non disponible")
    print("Résultat :", "OK" if report["ok"] else "ÉCHEC")
    return 0 if report["ok"] else 1


if __name__ == "__main__":
    raise SystemExit(main())
