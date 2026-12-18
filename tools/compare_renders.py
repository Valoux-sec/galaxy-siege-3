#!/usr/bin/env python3
"""Compare les rendus Godot aux références actuelles des écrans.

Références : docs/renders/reference/<scene>.png  (820 x 480, routes applicatives)
Rendus     : docs/renders/screens/<route>.png    (820 x 480, --render-screens)

Les rendus doivent être régénérés avant la comparaison :

    godot --path . -- --render-screens=docs/renders/screens

La table scène -> route vit dans `Data/render_screens.json`. Ce script et
`scripts/menu/screens_renderer.gd` lisent la même table. Le rendu écrit aussi
`screens/manifest.json` ; dans le dossier par défaut, la comparaison échoue si
le manifeste, la table ou `Data/scenes.json` divergent.

Les anciens jeux `docs/renders/viewer/` (captures du viewer HTML, non
versionné) et `docs/renders/godot/` (rendus statiques du viewer) restent
disponibles localement pour la comparaison de design, avec `--references` et
`--godot` explicites. Ils ne sont plus les valeurs par défaut : ils ne suivent
pas les routes applicatives et échouaient sur la majorité des écrans.

Écrit docs/renders/compare/report.json et une image d'écart amplifiée par scène.
Code de sortie 1 si une scène manque, si les tailles diffèrent, si les seuils
de tolérance sont dépassés ou si la table/manifeste diverge.

Les zones de portrait de `IGNORED_REGIONS` ne servent qu'à l'ancien jeu viewer :
elles masquent le bruit de transition `noice` que la capture de référence fige.
Avec les références de routes, certaines images viennent du même rendu ; `raw`
passe aussi et les métriques complètes restent publiées dans `raw`. Un écart
intentionnel déclaré dans `knownDifferences` de `Data/render_screens.json`
n'est accepté que sous ses deux plafonds `maxMeanAbs` et `maxPctOver16` ;
au-delà la scène échoue. Cette table est la source unique lue aussi par
`scripts/menu/screens_renderer.gd`.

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
import math
import shlex
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageStat

ROOT = Path(__file__).resolve().parents[1]
REFERENCE_DIR = ROOT / "docs" / "renders" / "reference"
GODOT_DIR = ROOT / "docs" / "renders" / "screens"
OUTPUT_DIR = ROOT / "docs" / "renders" / "compare"

HARD_THRESHOLD = 16       # écart maximal par canal considéré comme visible
SOFT_THRESHOLD = 8

TABLE_PATH = ROOT / "Data" / "render_screens.json"
SCENES_PATH = ROOT / "Data" / "scenes.json"
RENDERER_PATH = ROOT / "scripts" / "menu" / "screens_renderer.gd"


# Rectangles (gauche, haut, droite, bas) de la zone portrait recomposée.
# Conservés pour l'ancien jeu viewer ; sans effet sur les références de routes.
IGNORED_REGIONS = {
    "hangar": ((12, 380, 164, 480),),
    "mapScene": ((0, 380, 164, 480),),
    "shop": ((0, 380, 164, 480),),
    "level1": ((236, 172, 388, 292),),
}

def load_known_differences(entries: list[dict] | None = None
                           ) -> tuple[dict[str, dict], list[str]]:
    """Charge les écarts connus bornés depuis `Data/render_screens.json`.

    Source unique partagée avec `scripts/menu/screens_renderer.gd`. Chaque
    entrée porte une raison et deux plafonds numériques ; une référence citée
    doit exister dans la table des écrans.
    """
    errors: list[str] = []
    try:
        data = json.loads(TABLE_PATH.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError) as exc:
        return {}, [f"table illisible {_display_path(TABLE_PATH)} : {exc}"]
    raw = data.get("knownDifferences") if isinstance(data, dict) else None
    if not isinstance(raw, dict):
        return {}, ["table sans objet `knownDifferences`"]
    refs = ({entry["ref"] for entry in entries if entry.get("ref")}
            if entries is not None else None)
    known: dict[str, dict] = {}
    for name, spec in raw.items():
        if not isinstance(name, str) or not name:
            errors.append("écart connu : nom de référence invalide")
            continue
        if refs is not None and name not in refs:
            errors.append(f"écart connu sans référence dans la table : {name}")
        if not isinstance(spec, dict):
            errors.append(f"écart connu {name} : objet attendu")
            continue
        reason = spec.get("reason")
        if not isinstance(reason, str) or not reason.strip():
            errors.append(f"écart connu {name} : raison absente")
            continue
        limits: dict[str, float] = {}
        valid = True
        for key in ("maxMeanAbs", "maxPctOver16"):
            value = spec.get(key)
            if (not isinstance(value, (int, float)) or isinstance(value, bool)
                    or not math.isfinite(float(value)) or float(value) < 0.0):
                errors.append(f"écart connu {name} : plafond `{key}` invalide")
                valid = False
                continue
            limits[key] = float(value)
        if not valid:
            continue
        known[name] = {"reason": reason, "maxMeanAbs": limits["maxMeanAbs"],
                       "maxPctOver16": limits["maxPctOver16"]}
    return known, errors


def load_screen_table() -> tuple[list[dict], list[str]]:
    """Charge la table partagée et vérifie sa cohérence interne."""
    errors: list[str] = []
    try:
        data = json.loads(TABLE_PATH.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError) as exc:
        return [], [f"table illisible {_display_path(TABLE_PATH)} : {exc}"]
    raw = data.get("screens") if isinstance(data, dict) else None
    if not isinstance(raw, list) or not raw:
        return [], ["table sans liste `screens`"]
    entries: list[dict] = []
    routes: set[str] = set()
    refs: set[str] = set()
    for index, entry in enumerate(raw):
        if not isinstance(entry, dict):
            errors.append(f"entrée {index} : objet attendu")
            continue
        route = entry.get("route")
        scene = entry.get("scene")
        ref = entry.get("ref", "")
        if not isinstance(route, str) or not route:
            errors.append(f"entrée {index} : route vide")
            continue
        if not isinstance(scene, str) or not scene:
            errors.append(f"entrée {index} : scène vide")
            continue
        if not isinstance(ref, str):
            errors.append(f"entrée {index} : ref non textuelle")
            continue
        if route in routes:
            errors.append(f"route en double : {route}")
        if ref and ref in refs:
            errors.append(f"référence en double : {ref}")
        routes.add(route)
        if ref:
            refs.add(ref)
        entries.append({"route": route, "scene": scene, "ref": ref})
    return entries, errors


def check_table(entries: list[dict], scenes: dict, godot_dir: Path) -> list[str]:
    """Contrôle la table contre scenes.json, les fichiers et le manifeste."""
    errors: list[str] = []
    scene_names = list(scenes.keys())
    by_ref = {entry["ref"]: entry for entry in entries if entry["ref"]}
    for name in scene_names:
        if name not in by_ref:
            errors.append(f"scène sans route : {name}")
    for ref in by_ref:
        if ref not in scenes:
            errors.append(f"référence inconnue : {ref}")
    for entry in entries:
        scene_path = entry["scene"]
        disk_path = (ROOT / scene_path.removeprefix("res://")
                     if scene_path.startswith("res://") else Path(scene_path))
        if not disk_path.is_file():
            errors.append(f"scène absente : {scene_path}")
    try:
        source = RENDERER_PATH.read_text(encoding="utf-8")
    except OSError as exc:
        errors.append(f"renderer illisible : {exc}")
    else:
        if "Data/render_screens.json" not in source:
            errors.append("screens_renderer.gd ne lit pas Data/render_screens.json")
    manifest_path = godot_dir / "manifest.json"
    if manifest_path.exists():
        try:
            manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
        except (OSError, json.JSONDecodeError) as exc:
            errors.append(f"manifeste illisible : {exc}")
        else:
            expected_routes = [entry["route"] for entry in entries]
            expected_scenes = {entry["route"]: entry["scene"] for entry in entries}
            expected_refs = {entry["route"]: entry["ref"] for entry in entries}
            if manifest.get("routes") != expected_routes:
                errors.append("manifeste : routes différentes de la table")
            if manifest.get("scenes") != expected_scenes:
                errors.append("manifeste : scènes différentes de la table")
            if manifest.get("refs") != expected_refs:
                errors.append("manifeste : références différentes de la table")
            if manifest.get("table") != "res://Data/render_screens.json":
                errors.append("manifeste : chemin de table inattendu")
    elif godot_dir == GODOT_DIR:
        errors.append("manifeste absent : relancer --render-screens")
    return errors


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
    parser.add_argument("--note", default="",
                        help="note libre recopiée dans report.json")
    parser.add_argument("--force", action="store_true",
                        help="écrase un rapport publié strict existant")
    args = parser.parse_args()
    args.references = args.references.resolve()
    args.godot = args.godot.resolve()

    if not args.references.is_dir():
        print(f"Répertoire de références absent : {args.references}", file=sys.stderr)
        return 1
    if not args.godot.is_dir():
        print(f"Répertoire de rendus Godot absent : {args.godot}", file=sys.stderr)
        return 1

    published_report = OUTPUT_DIR / "report.json"
    if not args.force and not args.strict and published_report.is_file():
        try:
            previous = json.loads(published_report.read_text(encoding="utf-8"))
        except (OSError, ValueError):
            previous = {}
        if previous.get("strict") is True and str(previous.get("note", "")).strip():
            print("Un rapport publié strict existe : relancez la commande publiée "
                  "(--godot build/renders --strict --threshold-pct 0.2) ou "
                  "ajoutez --force pour l'écraser.", file=sys.stderr)
            return 1

    scenes = json.loads(SCENES_PATH.read_text(encoding="utf-8"))["scenes"]
    scene_names = list(scenes.keys())

    entries, table_errors = load_screen_table()
    known_differences, known_errors = load_known_differences(entries)
    table_errors += known_errors
    if entries:
        # Table illisible : une seule erreur suffit, pas une par scène.
        table_errors += check_table(entries, scenes, args.godot)
    by_ref = {entry["ref"]: entry for entry in entries if entry["ref"]}

    OUTPUT_DIR.mkdir(parents=True, exist_ok=True)
    report = {
        "tool": "tools/compare_renders.py",
        "command": shlex.join(["python", "tools/compare_renders.py"]
                             + sys.argv[1:]),
        "note": args.note,
        "thresholds": {"meanAbs": args.threshold_mean, "pctOver16": args.threshold_pct},
        "referenceDir": _display_path(args.references),
        "godotDir": _display_path(args.godot),
        "table": _display_path(TABLE_PATH),
        "strict": args.strict,
        "scenes": {},
        "ok": not table_errors,
        "rawOk": True,
        "errors": [],
        "tableErrors": table_errors,
    }
    if table_errors:
        for error in table_errors:
            print(f"Table : {error}", file=sys.stderr)
    if not entries:
        (OUTPUT_DIR / "report.json").write_text(
            json.dumps(report, indent=1, ensure_ascii=False) + "\n", encoding="utf-8")
        print("Résultat : ÉCHEC (table illisible)")
        return 1

    print(f"{'scène':14} {'moy.':>7} {'>8':>7} {'>16':>7} {'max':>5}  état")
    for scene_name in scene_names:
        entry = by_ref.get(scene_name)
        if entry is None:
            print(f"{scene_name:14} {'-':>7} {'-':>7} {'-':>7} {'-':>5}  TABLE")
            continue
        reference_path = args.references / f"{scene_name}.png"
        rendered_path = args.godot / f"{entry['route']}.png"
        if not rendered_path.exists() and args.godot != GODOT_DIR:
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
        threshold_ok = (values["meanAbs"] <= args.threshold_mean
                        and values["pctOver16"] <= args.threshold_pct)
        raw_values = values.get("raw", values)
        raw_threshold_ok = (raw_values["meanAbs"] <= args.threshold_mean
                            and raw_values["pctOver16"] <= args.threshold_pct)
        known = known_differences.get(scene_name)
        known_ok = False
        if known and not (threshold_ok and raw_threshold_ok):
            known_ok = (values["meanAbs"] <= known["maxMeanAbs"]
                        and values["pctOver16"] <= known["maxPctOver16"]
                        and raw_values["meanAbs"] <= known["maxMeanAbs"]
                        and raw_values["pctOver16"] <= known["maxPctOver16"])
        values["ok"] = threshold_ok or known_ok
        values["rawOk"] = raw_threshold_ok or known_ok
        if known:
            values["knownDifferenceLimits"] = {
                "meanAbs": known["maxMeanAbs"],
                "pctOver16": known["maxPctOver16"],
            }
            if not (threshold_ok and raw_threshold_ok):
                if known_ok:
                    values["knownDifference"] = known["reason"]
                else:
                    values["knownDifferenceExceeded"] = known["reason"]
        report["scenes"][scene_name] = values
        if not values["ok"]:
            report["ok"] = False
        if not values["rawOk"]:
            report["rawOk"] = False

        amplified_difference(reference, rendered).save(OUTPUT_DIR / f"{scene_name}.diff.png")
        if known_ok:
            status = "CONNU"
        elif known and (not threshold_ok or not raw_threshold_ok):
            status = "HORS BORNE"
        else:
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
