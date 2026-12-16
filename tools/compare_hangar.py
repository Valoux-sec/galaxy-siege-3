#!/usr/bin/env python3
"""Compare le hangar Godot à la référence et produit une planche.

Référence : docs/renders/reference/hangar.png (820 x 480, route hangar sans
            module sélectionné)
Rendus    : docs/renders/hangar/hangar-{default,demo,catalogue}.png

La référence contient le décor assombri et le HUD par défaut ; les rendus y
ajoutent la sélection, la grille, le stock, la fiche et la portée. La
comparaison pleine image est donc informative ; le contrôle automatique porte
sur le décor hors de ces zones d'overlay, qui doit rester identique.

Sorties :
    docs/renders/hangar/comparison.png
    docs/renders/hangar/reference-zones.png
    docs/renders/hangar/comparison-report.json

Code de sortie 1 si un rendu manque, si une taille diffère ou si le décor hors
overlay dépasse les seuils.
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageStat

ROOT = Path(__file__).resolve().parents[1]
REFERENCE = ROOT / "docs" / "renders" / "reference" / "hangar.png"
RENDER_DIR = ROOT / "docs" / "renders" / "hangar"
OUTPUT_DIR = RENDER_DIR

CONFIGS = [
    ("hangar-default", "Défaut : CABIN + GRABBER + FUEL, stock RIFFLE/GRABBER"),
    ("hangar-demo", "Démo : 10 modules, armes, bouclier, réacteur"),
    ("hangar-catalogue", "Catalogue : les 17 types, port 45"),
]

# Zones où le rendu runtime ajoute ou remplace volontairement le décor :
# HUD HD, grille du vaisseau et affichage de la portée du module sélectionné.
OVERLAY_ZONES = [
    ("grille 9 x 5", (235, 60, 490, 310)),
    ("portée", (190, 0, 460, 392)),
    ("stock", (0, 18, 182, 350)),
    ("compteurs", (180, 0, 640, 70)),
    ("description et commandes", (0, 355, 820, 125)),
]

THRESHOLD_MEAN = 0.5
THRESHOLD_PCT16 = 0.5


def _difference_metrics(reference: Image.Image, image: Image.Image,
                        mask: Image.Image | None = None) -> dict:
    difference = ImageChops.difference(reference, image)
    if mask is not None:
        difference = Image.composite(difference, Image.new("RGB", reference.size), mask)
    stats = ImageStat.Stat(difference)
    pixels = list(difference.getdata())
    total = len(pixels)
    over8 = sum(1 for pixel in pixels if max(pixel) > 8)
    over16 = sum(1 for pixel in pixels if max(pixel) > 16)
    return {
        "meanAbs": round(sum(stats.mean) / 3.0, 4),
        "pctOver8": round(100.0 * over8 / total, 3),
        "pctOver16": round(100.0 * over16 / total, 3),
        "maxChannel": int(max(band[1] for band in stats.extrema)),
    }


def _outside_mask(size: tuple[int, int]) -> Image.Image:
    mask = Image.new("L", size, 255)
    draw = ImageDraw.Draw(mask)
    for _, (x, y, width, height) in OVERLAY_ZONES:
        draw.rectangle((x, y, x + width, y + height), fill=0)
    return mask


def _zone_metrics(reference: Image.Image, image: Image.Image) -> dict:
    result = {}
    for name, (x, y, width, height) in OVERLAY_ZONES:
        zone_ref = reference.crop((x, y, x + width, y + height))
        zone_img = image.crop((x, y, x + width, y + height))
        result[name] = _difference_metrics(zone_ref, zone_img)
    return result


def _annotated_reference(reference: Image.Image) -> Image.Image:
    annotated = reference.copy()
    draw = ImageDraw.Draw(annotated, "RGBA")
    for name, (x, y, width, height) in OVERLAY_ZONES:
        draw.rectangle((x, y, x + width, y + height), outline=(255, 196, 64, 230), width=2)
        draw.rectangle((x + 2, y + 2, x + 114, y + 16), fill=(8, 12, 20, 220))
        draw.text((x + 5, y + 3), name, fill=(255, 220, 120, 255))
    draw.text((8, 462), "référence — zones alimentées au runtime",
              fill=(255, 220, 120, 255))
    return annotated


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

    mask = _outside_mask(reference.size)
    report = {
        "reference": str(REFERENCE.relative_to(ROOT)),
        "thresholds": {"outsideMeanAbs": THRESHOLD_MEAN,
                       "outsidePctOver16": THRESHOLD_PCT16},
        "overlayZones": {name: [x, y, width, height]
                         for name, (x, y, width, height) in OVERLAY_ZONES},
        "configurations": {},
        "ok": True,
        "notes": [
            "La référence est le rendu de la route hangar sans module sélectionné.",
            "Le contrôle automatique porte sur le décor hors zones d'overlay (HUD, grille, portée).",
            "Les écarts pleine image mesurent l'apport runtime, pas une régression du décor.",
        ],
    }

    images = [("Référence statique (sans runtime)", reference)]
    for name, description in CONFIGS:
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
        full = _difference_metrics(reference, image)
        outside = _difference_metrics(reference, image, mask)
        outside_ok = (outside["meanAbs"] <= THRESHOLD_MEAN
                      and outside["pctOver16"] <= THRESHOLD_PCT16)
        if not outside_ok:
            report["ok"] = False
        report["configurations"][name] = {
            "description": description,
            "rendered": str(path.relative_to(ROOT)),
            "full": full,
            "outsideOverlay": outside,
            "zones": _zone_metrics(reference, image),
            "outsideOverlayOk": outside_ok,
        }
        images.append((description, image))

    OUTPUT_DIR.mkdir(parents=True, exist_ok=True)
    _contact_sheet(images).save(OUTPUT_DIR / "comparison.png")
    _annotated_reference(reference).save(OUTPUT_DIR / "reference-zones.png")
    (OUTPUT_DIR / "comparison-report.json").write_text(
        json.dumps(report, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")

    print(f"{'configuration':20} {'plein moy.':>11} {'hors overlay':>13} "
          f"{'>16 hors':>10}  état")
    for name, _ in CONFIGS:
        values = report["configurations"].get(name)
        if values is None:
            print(f"{name:20} {'-':>11} {'-':>13} {'-':>10}  MANQUANT")
            continue
        print(f"{name:20} {values['full']['meanAbs']:11.3f} "
              f"{values['outsideOverlay']['meanAbs']:13.3f} "
              f"{values['outsideOverlay']['pctOver16']:9.3f}%  "
              f"{'OK' if values['outsideOverlayOk'] else 'ÉCART'}")
    print(f"\nPlanche : {(OUTPUT_DIR / 'comparison.png').relative_to(ROOT)}")
    print(f"Rapport : {(OUTPUT_DIR / 'comparison-report.json').relative_to(ROOT)}")
    print("Résultat :", "OK" if report["ok"] else "ÉCHEC")
    return 0 if report["ok"] else 1


if __name__ == "__main__":
    raise SystemExit(main())
