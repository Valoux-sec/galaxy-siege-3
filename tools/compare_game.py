#!/usr/bin/env python3
"""Assemble les captures de l'étape 4 avec la référence statique du niveau 1.

Référence : docs/renders/reference/level1.png (viewer de l'étape 1)
Rendus    : docs/renders/game/*.png

La référence disponible est une capture du viewer statique : elle ne contient
ni terrain runtime, ni vaisseau, ni projectiles, ni ennemis. Un écart pixel
plein écran ne mesure donc pas une régression du gameplay. Le script produit
une planche côte à côte et un rapport descriptif ; il vérifie uniquement la
présence, la taille et la cohérence des captures, pas une égalité pixel avec
une vidéo de gameplay originale (aucune n'est fournie).

Sorties :
    docs/renders/game/comparison.png
    docs/renders/game/comparison-report.json
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageStat

ROOT = Path(__file__).resolve().parents[1]
REFERENCE = ROOT / "docs" / "renders" / "reference" / "level1.png"
RENDER_DIR = ROOT / "docs" / "renders" / "game"
OUTPUT_DIR = RENDER_DIR
RENDER_REPORT = RENDER_DIR / "render-report.json"

CAPTURES = [
    ("launch-default", "Lancement réel, vaisseau par défaut, niveau 1"),
    ("level1-start", "Vaisseau de démonstration au centre du niveau 1"),
    ("level1-combat", "Combat : armes et cœur alien"),
    ("victory", "Victoire : panneau de résultats"),
]

# Zones fixes de `UIpanel`, communes au viewer statique et au HUD de jeu.
HUD_ZONES = [
    ("cristaux", (686, 4, 814, 34)),
    ("joystick", (0, 340, 145, 480)),
    ("retour", (730, 405, 820, 480)),
    ("carburant", (785, 350, 820, 450)),
]


def _metrics(reference: Image.Image, image: Image.Image) -> dict:
    difference = ImageChops.difference(reference, image)
    stats = ImageStat.Stat(difference)
    pixels = list(difference.getdata())
    total = len(pixels)
    over16 = sum(1 for pixel in pixels if max(pixel) > 16)
    return {
        "meanAbs": round(sum(stats.mean) / 3.0, 3),
        "pctOver16": round(100.0 * over16 / total, 2),
    }


def _contact_sheet(images: list[tuple[str, Image.Image]]) -> Image.Image:
    cell_width, cell_height = 820, 480
    header = 26
    gap = 12
    columns = 2
    rows = (len(images) + columns - 1) // columns
    sheet = Image.new("RGB", (columns * cell_width + (columns + 1) * gap,
                              rows * (cell_height + header) + (rows + 1) * gap),
                      (16, 20, 28))
    draw = ImageDraw.Draw(sheet)
    for index, (label, image) in enumerate(images):
        column = index % columns
        row = index // columns
        x = gap + column * (cell_width + gap)
        y = gap + row * (cell_height + header + gap)
        draw.text((x + 4, y + 5), label, fill=(224, 238, 250))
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

    render_data: dict = {}
    if RENDER_REPORT.exists():
        render_data = json.loads(RENDER_REPORT.read_text(encoding="utf-8"))
    by_name = {entry["name"]: entry for entry in render_data.get("captures", [])}

    report = {
        "reference": str(REFERENCE.relative_to(ROOT)),
        "referenceIsStaticViewer": True,
        "comparableToGameplayVideo": False,
        "ok": True,
        "notes": [
            "La référence statique ne dessine pas le terrain, le vaisseau, les projectiles ni le HUD runtime.",
            "Les écarts pleine image mesurent l'apport de l'étape 4, pas une régression.",
            "Aucune capture vidéo du jeu original n'est disponible pour comparer les trajectoires et les timings.",
            "Les positions du HUD sont contrôlées par les tests et par la lecture de l'objet UIpanel.",
        ],
        "hudZones": {name: list(box) for name, box in HUD_ZONES},
        "captures": {},
    }

    images = [("Référence statique — niveau 1 sans runtime", reference)]
    for name, description in CAPTURES:
        path = RENDER_DIR / f"{name}.png"
        if not path.exists():
            print(f"Rendu absent : {path}", file=sys.stderr)
            report["ok"] = False
            continue
        image = Image.open(path).convert("RGB")
        if image.size != reference.size:
            print(f"Taille différente pour {name}: {image.size}", file=sys.stderr)
            report["ok"] = False
            continue
        zones = {}
        for zone_name, box in HUD_ZONES:
            zone_ref = reference.crop(box)
            zone_img = image.crop(box)
            zones[zone_name] = _metrics(zone_ref, zone_img)
        gameplay = by_name.get(name, {})
        report["captures"][name] = {
            "description": description,
            "rendered": str(path.relative_to(ROOT)),
            "full": _metrics(reference, image),
            "hudZones": zones,
            "phase": gameplay.get("phase"),
            "level": gameplay.get("level"),
            "weapons": gameplay.get("weapons"),
            "projectiles": gameplay.get("projectiles"),
        }
        images.append((f"{name} — {description}", image))

    OUTPUT_DIR.mkdir(parents=True, exist_ok=True)
    _contact_sheet(images).save(OUTPUT_DIR / "comparison.png")
    (OUTPUT_DIR / "comparison-report.json").write_text(
        json.dumps(report, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")

    print(f"Planche : {(OUTPUT_DIR / 'comparison.png').relative_to(ROOT)}")
    print(f"Rapport : {(OUTPUT_DIR / 'comparison-report.json').relative_to(ROOT)}")
    print("Comparaison pixel automatique avec une vidéo originale : non disponible")
    print("Résultat :", "OK" if report["ok"] else "ÉCHEC")
    return 0 if report["ok"] else 1


if __name__ == "__main__":
    raise SystemExit(main())
