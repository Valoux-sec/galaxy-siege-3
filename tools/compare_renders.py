#!/usr/bin/env python3
"""Compare les rendus Godot aux références actuelles des écrans.

Références : docs/renders/reference/<scene>.png  (820 x 480, routes applicatives)
Rendus     : docs/renders/screens/<route>.png    (820 x 480, --render-screens)

Les rendus doivent être régénérés avant la comparaison :

    godot --path . -- --render-screens=docs/renders/screens

Le nom de fichier diffère entre les deux jeux : `Data/scenes.json` utilise le
nom de scène d'origine (`mainMenu`, `level1`…), `--render-screens` écrit la
route (`main_menu`, `game`…). `SCENE_ROUTES` fait la correspondance ; elle doit
rester alignée sur `SCREENS` dans `scripts/menu/screens_renderer.gd`.

Les anciens jeux `docs/renders/viewer/` (captures du viewer HTML, non
versionné) et `docs/renders/godot/` (rendus statiques du viewer) restent
disponibles localement pour la comparaison de design, avec `--references` et
`--godot` explicites. Ils ne sont plus les valeurs par défaut : ils ne suivent
pas les routes applicatives et échouaient sur la majorité des écrans.

Écrit docs/renders/compare/report.json et une image d'écart amplifiée par scène.
Code de sortie 1 si une scène manque, si les tailles diffèrent ou si les seuils
de tolérance sont dépassés.

Les zones de portrait de `IGNORED_REGIONS` ne servent qu'à l'ancien jeu viewer :
elles masquent le bruit de transition `noice` que la capture de référence fige.
Avec les références de routes, les deux images viennent du même rendu et sont
identiques ; `raw` passe aussi. Les métriques complètes restent publiées dans
`raw`.

Usage :
    python tools/compare_renders.py
    python tools/compare_renders.py --threshold-mean 1.5 --threshold-pct 1.0
    python tools/compare_renders.py --strict   # image entière, sans zone ignorée
    python tools/compare_renders.py --references docs/renders/viewer \
        --godot docs/renders/godot             # ancienne comparaison de design
"""
from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageStat

ROOT = Path(__file__).resolve().parents[1]
REFERENCE_DIR = ROOT / "docs" / "renders" / "reference"
GODOT_DIR = ROOT / "docs" / "renders" / "screens"
OUTPUT_DIR = ROOT / "docs" / "renders" / "compare"

HARD_THRESHOLD = 16       # écart maximal par canal considéré comme visible
SOFT_THRESHOLD = 8

# Nom de scène (`Data/scenes.json`) -> nom de fichier de la route rendue.
# Même correspondance que `SCREENS` dans scripts/menu/screens_renderer.gd :
# garder les deux tables alignées quand une route change.
SCENE_ROUTES = {
    "mainMenu": "main_menu",
    "settings": "settings",
    "trophyRoom": "trophies",
    "hangar": "hangar",
    "mapScene": "map",
    "shop": "shop",
    "craft": "craft",
    "winroom": "winroom",
    "recordsRoom": "records",
    "details": "details",
    "level1": "game",
}


# Rectangles (gauche, haut, droite, bas) de la zone portrait recomposée.
# Conservés pour l'ancien jeu viewer ; sans effet sur les références de routes.
IGNORED_REGIONS = {
    "hangar": ((12, 380, 164, 480),),
    "mapScene": ((0, 380, 164, 480),),
    "shop": ((0, 380, 164, 480),),
    "level1": ((236, 172, 388, 292),),
}


def _display_path(path: Path) -> str:
    """Chemin relatif au dépôt quand c'est possible, absolu sinon, en POSIX."""
    try:
        return path.relative_to(ROOT).as_posix()
    except ValueError:
        return path.as_posix()


def _metrics(difference: Image.Image, mask: Image.Image | None = None) -> dict:
    stats = ImageStat.Stat(difference, mask)
    mean = sum(stats.mean) / 3.0
    pixels = list(difference.getdata())
    if mask is None:
        selected = pixels
    else:
        selected = [pixel for pixel, keep in zip(pixels, list(mask.getdata())) if keep]
    total = len(selected)
    over_soft = sum(1 for pixel in selected if max(pixel) > SOFT_THRESHOLD)
    over_hard = sum(1 for pixel in selected if max(pixel) > HARD_THRESHOLD)
    values = {
        "meanAbs": round(mean, 4),
        "pctOver8": round(100.0 * over_soft / total, 3),
        "pctOver16": round(100.0 * over_hard / total, 3),
        "maxChannel": int(stats.extrema and max(band[1] for band in stats.extrema)),
    }
    if mask is not None:
        values["ignoredPixels"] = len(pixels) - total
    return values


def metrics(reference: Image.Image, rendered: Image.Image,
            ignored_regions: tuple = ()) -> dict:
    difference = ImageChops.difference(reference, rendered)
    width, height = difference.size
    for region in ignored_regions:
        left, top, right, bottom = region
        if not (0 <= left < right <= width and 0 <= top < bottom <= height):
            raise ValueError(f"zone ignorée invalide {region} pour {width}x{height}")
    raw = _metrics(difference)
    if not ignored_regions:
        return raw
    mask = Image.new("L", difference.size, 255)
    draw = ImageDraw.Draw(mask)
    for region in ignored_regions:
        draw.rectangle(region, fill=0)
    values = _metrics(difference, mask)
    values["ignoredRegions"] = [list(region) for region in ignored_regions]
    values["raw"] = raw
    return values


def amplified_difference(reference: Image.Image, rendered: Image.Image) -> Image.Image:
    difference = ImageChops.difference(reference, rendered)
    return difference.point(lambda value: min(255, value * 8))


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--threshold-mean", type=float, default=2.0,
                        help="écart absolu moyen maximal (0-255), défaut 2.0")
    parser.add_argument("--threshold-pct", type=float, default=1.5,
                        help="%% maximal de pixels au-delà de 16, défaut 1.5")
    parser.add_argument("--strict", action="store_true",
                        help="compare l'image entière, sans exclure les zones portrait")
    parser.add_argument("--references", type=Path, default=REFERENCE_DIR,
                        help="répertoire des références (défaut : docs/renders/reference)")
    parser.add_argument("--godot", type=Path, default=GODOT_DIR,
                        help="répertoire des rendus (défaut : docs/renders/screens)")
    args = parser.parse_args()
    args.references = args.references.resolve()
    args.godot = args.godot.resolve()

    if not args.references.is_dir():
        print(f"Répertoire de références absent : {args.references}", file=sys.stderr)
        return 1
    if not args.godot.is_dir():
        print(f"Répertoire de rendus Godot absent : {args.godot}", file=sys.stderr)
        return 1

    scenes = json.loads((ROOT / "Data" / "scenes.json").read_text(encoding="utf-8"))["scenes"]
    scene_names = list(scenes.keys())

    OUTPUT_DIR.mkdir(parents=True, exist_ok=True)
    report = {
        "thresholds": {"meanAbs": args.threshold_mean, "pctOver16": args.threshold_pct},
        "referenceDir": _display_path(args.references),
        "godotDir": _display_path(args.godot),
        "strict": args.strict,
        "scenes": {},
        "ok": True,
        "rawOk": True,
        "errors": [],
    }

    print(f"{'scène':14} {'moy.':>7} {'>8':>7} {'>16':>7} {'max':>5}  état")
    for scene_name in scene_names:
        reference_path = args.references / f"{scene_name}.png"
        rendered_path = args.godot / f"{SCENE_ROUTES.get(scene_name, scene_name)}.png"
        if not rendered_path.exists():
            # Ancien jeu de rendus du viewer : les fichiers portent le nom de scène.
            fallback = args.godot / f"{scene_name}.png"
            if fallback.exists():
                print(f"Attention : {rendered_path.name} absent, repli sur "
                      f"{fallback.name} (ancien jeu viewer ?)", file=sys.stderr)
                rendered_path = fallback
        if not reference_path.exists() or not rendered_path.exists():
            missing = []
            if not reference_path.exists():
                missing.append(str(reference_path))
            if not rendered_path.exists():
                missing.append(str(rendered_path))
            report["errors"].append({"scene": scene_name, "missing": missing})
            report["ok"] = False
            report["rawOk"] = False
            print(f"{scene_name:14} {'-':>7} {'-':>7} {'-':>7} {'-':>5}  MANQUANT")
            continue

        reference = Image.open(reference_path).convert("RGB")
        rendered = Image.open(rendered_path).convert("RGB")
        if reference.size != rendered.size:
            report["errors"].append({
                "scene": scene_name,
                "sizeMismatch": [list(reference.size), list(rendered.size)],
            })
            report["ok"] = False
            report["rawOk"] = False
            print(f"{scene_name:14} tailles différentes {reference.size} / {rendered.size}")
            continue

        regions = () if args.strict else IGNORED_REGIONS.get(scene_name, ())
        values = metrics(reference, rendered, regions)
        values["reference"] = _display_path(reference_path)
        values["rendered"] = _display_path(rendered_path)
        values["ok"] = (values["meanAbs"] <= args.threshold_mean
                        and values["pctOver16"] <= args.threshold_pct)
        raw_values = values.get("raw", values)
        values["rawOk"] = (raw_values["meanAbs"] <= args.threshold_mean
                           and raw_values["pctOver16"] <= args.threshold_pct)
        report["scenes"][scene_name] = values
        if not values["ok"]:
            report["ok"] = False
        if not values["rawOk"]:
            report["rawOk"] = False

        amplified_difference(reference, rendered).save(OUTPUT_DIR / f"{scene_name}.diff.png")
        status = "OK" if values["ok"] else "ÉCART"
        print(f"{scene_name:14} {values['meanAbs']:7.3f} {values['pctOver8']:6.2f}% "
              f"{values['pctOver16']:6.2f}% {values['maxChannel']:5d}  {status}")

    (OUTPUT_DIR / "report.json").write_text(
        json.dumps(report, indent=1, ensure_ascii=False) + "\n", encoding="utf-8")
    if not report["rawOk"] and not args.strict:
        print("Note : les métriques `raw` dépassent les seuils dans les zones portrait exclues.")
    print(f"\nRapport : {_display_path(OUTPUT_DIR / 'report.json')}")
    if report["errors"]:
        for error in report["errors"]:
            print(f"  erreur : {error}", file=sys.stderr)
    print("Résultat :", "OK" if report["ok"] else "ÉCHEC")
    return 0 if report["ok"] else 1


if __name__ == "__main__":
    raise SystemExit(main())
