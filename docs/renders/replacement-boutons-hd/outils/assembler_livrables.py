"""Assemble le dossier docs/renders/replacement-boutons-hd (sans toucher assets/)."""
from __future__ import annotations

import hashlib
import json
import shutil
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[4]
WORK = ROOT / "build" / "buttons-hd-plan"
OLD_MANIFEST = ROOT / "assets" / "sprites" / "hd_buttons" / "manifest.json"
NEW_MANIFEST = WORK / "apres_assets" / "manifest.json"
DOCS = ROOT / "docs" / "renders" / "replacement-boutons-hd"
FONT = "C:/Windows/Fonts/segoeui.ttf"
FONT_BOLD = "C:/Windows/Fonts/segoeuib.ttf"

CHANGED = ["craft", "details", "map", "records", "settings", "shop", "trophies", "winroom"]
UNCHANGED = ["farm", "game", "hangar", "main_menu", "modules"]

VISIBLE = {
    2: {
        "screens": ["trophies"],
        "note": "Flèches de défilement du trophée (miroir scaleX=-1 à gauche) ; le lecteur `waiter` de records est masqué.",
        "refs": ["Data/scenes.json (trophyRoom/scrollLeft, scrollRight)", "scripts/menu/records_screen.gd:56"],
    },
    4: {
        "screens": ["shop", "trophies", "records", "winroom"],
        "note": "Croix de fermeture : frame 1 rouge dans shop, frame 2 or dans trophées, records et winroom (frame 3 de scène ramenée à la dernière frame).",
        "refs": ["scripts/shop/shop_screen.gd:20", "Data/scenes.json (close, animation 4)"],
    },
    7: {
        "screens": ["settings"],
        "note": "Bouton effets : 4 frames = coupé + 3 niveaux de volume (`AudioCatalog.volume_frame`).",
        "refs": ["scripts/settings/settings_geometry.gd:20", "scripts/settings/settings_skin.gd:26", "scripts/audio/audio_catalog.gd:264"],
    },
    9: {
        "screens": ["settings"],
        "note": "Bouton musique : 4 frames = coupé + 3 niveaux de volume.",
        "refs": ["scripts/settings/settings_geometry.gd:19", "scripts/settings/settings_skin.gd:22"],
    },
    11: {
        "screens": ["settings"],
        "note": "Bouton réinitialiser (corbeille) ; le nom `Pic_replay_btn` vient du SWF d'origine.",
        "refs": ["scripts/settings/settings_geometry.gd:22", "scripts/settings/settings_skin.gd:34"],
    },
    100: {
        "screens": ["map", "craft", "details"],
        "note": "Annuler la carte, retour de l'atelier et bouton retour de la fiche ; frame 1 seulement.",
        "refs": ["scripts/progression/map_geometry.gd:112", "scripts/menu/details_geometry.gd:23", "scripts/menu/details_skin.gd:322"],
    },
    105: {
        "screens": ["map"],
        "note": "Bouton info de la carte ; frame 1 seulement.",
        "refs": ["scripts/progression/map_geometry.gd:111", "scripts/progression/map_skin.gd:460"],
    },
    144: {
        "screens": ["map", "craft"],
        "note": "Validation de la carte et de l'atelier ; frame 1 seulement.",
        "refs": ["scripts/progression/map_geometry.gd:110", "Data/scenes.json (mapScene/okBtn, craft)"],
    },
    145: {"screens": ["craft"], "note": "Cristaux bleus (choix et compteur de l'atelier).", "refs": ["Data/scenes.json (craft, animation 145)"]},
    146: {"screens": ["craft"], "note": "Cristaux rouges (choix et compteur de l'atelier).", "refs": ["Data/scenes.json (craft, animation 146)"]},
    147: {"screens": ["craft"], "note": "Cristaux jaunes (choix et compteur de l'atelier).", "refs": ["Data/scenes.json (craft, animation 147)"]},
    174: {"screens": ["settings"], "note": "Bouton continuer des réglages.", "refs": ["scripts/settings/settings_geometry.gd:23", "scripts/settings/settings_skin.gd:38"]},
    175: {"screens": ["settings"], "note": "Bouton accueil des réglages.", "refs": ["scripts/settings/settings_geometry.gd:21", "scripts/settings/settings_skin.gd:30"]},
    203: {
        "screens": ["shop", "craft"],
        "note": "« + » d'achat de cristaux dans shop et trois « + » de l'atelier ; masqué dans le hangar.",
        "refs": ["scripts/shop/shop_screen.gd:22", "Data/scenes.json (craft, animation 203)", "scripts/hangar/hangar_screen.gd:57"],
    },
}

MASKED = {
    3: {
        "screens": [],
        "note": "Barre de restauration des achats de shop masquée ; deux barres `MSlice9` de records masquées avec l'animation 3 (boutons Google Play).",
        "refs": ["scripts/shop/shop_geometry.gd:266", "scripts/menu/records_geometry.gd:25", "scripts/menu/records_screen.gd:57"],
    },
    18: {"screens": [], "note": "Ancien bouton trophées du menu principal, masqué et redessiné en vectoriel.", "refs": ["scripts/menu/main_menu_geometry.gd:150", "scripts/menu/main_menu_geometry.gd:171"]},
    101: {"screens": [], "note": "Bouton lancer du hangar, masqué et redessiné en vectoriel.", "refs": ["scripts/hangar/hangar_screen.gd:57"]},
    102: {"screens": [], "note": "Bouton carte du hangar, masqué (animation 102 et nœud `mapBtn`).", "refs": ["scripts/hangar/hangar_screen.gd:53", "scripts/hangar/hangar_screen.gd:57"]},
    103: {"screens": [], "note": "Bouton réglages du hangar, masqué et redessiné en vectoriel.", "refs": ["scripts/hangar/hangar_screen.gd:57"]},
    104: {"screens": [], "note": "Bouton boutique du hangar, masqué et redessiné en vectoriel.", "refs": ["scripts/hangar/hangar_screen.gd:57"]},
    143: {"screens": [], "note": "Bouton atelier du hangar, masqué avec son nœud parent `labBtn`.", "refs": ["scripts/hangar/hangar_screen.gd:53"]},
    171: {"screens": [], "note": "Ancien bouton continuer du menu principal, masqué et redessiné en vectoriel.", "refs": ["scripts/menu/main_menu_geometry.gd:171"]},
    172: {"screens": [], "note": "Ancien bouton réglages du menu principal, masqué et redessiné en vectoriel.", "refs": ["scripts/menu/main_menu_geometry.gd:171"]},
    173: {"screens": [], "note": "Ancien bouton « Plus de jeux » du menu principal, masqué (nœud `moreGames`).", "refs": ["scripts/menu/main_menu_geometry.gd:86", "scripts/menu/main_menu_geometry.gd:171"]},
}

MODULE_SCREENS = ["modules", "hangar", "craft", "shop", "game", "winroom"]
MODULE_USED = {
    154: {
        "screens": MODULE_SCREENS,
        "note": "Châssis `Module_btn_c` des modules 55 (ATOMIC BOMB), 56 (REPAIR MODULE) et 57 (SUPPORT CALL) ; frame 1 seule, rendue par `HangarAssets.module_layers()` pour les trois types.",
        "refs": ["scripts/hangar/hangar_assets.gd:1276-1283", "scripts/hangar/hangar_assets.gd:622", "scripts/viewer/module_lab_data.gd:75"],
    },
    155: {
        "screens": MODULE_SCREENS,
        "note": "Bouton du module 55 (ATOMIC BOMB, clé NUKE) ; frame 1 rendue par `texture(155, 0)`, frame 2 = variante survol non sélectionnée par le code actuel.",
        "refs": ["scripts/hangar/hangar_assets.gd:1276-1283", "scripts/viewer/module_lab_data.gd:75"],
    },
    158: {
        "screens": MODULE_SCREENS,
        "note": "Bouton du module 56 (REPAIR MODULE, clé HEAL) ; frame 1 rendue par `texture(158, 0)`, frame 2 = variante survol non sélectionnée par le code actuel.",
        "refs": ["scripts/hangar/hangar_assets.gd:1276-1283", "scripts/viewer/module_lab_data.gd:75"],
    },
    160: {
        "screens": MODULE_SCREENS,
        "note": "Bouton du module 57 (SUPPORT CALL, clé CALL) ; frame 1 rendue par `texture(160, 0)`, frame 2 = variante survol non sélectionnée par le code actuel.",
        "refs": ["scripts/hangar/hangar_assets.gd:1276-1283", "scripts/viewer/module_lab_data.gd:75"],
    },
}

UNUSED_NOTE = "Aucune animation dans Data/scenes.json, aucune référence de script ni appel de `HangarAssets.module_layers()` : seule l'entrée Data/textures.json subsiste."
UNUSED = {17: UNUSED_NOTE, 22: UNUSED_NOTE, 24: UNUSED_NOTE, 71: UNUSED_NOTE,
          161: UNUSED_NOTE, 162: UNUSED_NOTE}


def status_of(tid: int) -> str:
    if tid in VISIBLE:
        return "visible"
    if tid in MODULE_USED:
        return "module"
    if tid in MASKED:
        return "masque"
    if tid in UNUSED:
        return "inutilise"
    raise KeyError(tid)


def sha256(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def load_font(size: int, bold: bool = False) -> ImageFont.FreeTypeFont:
    path = FONT_BOLD if bold and Path(FONT_BOLD).is_file() else FONT
    try:
        return ImageFont.truetype(path, size)
    except OSError:
        return ImageFont.load_default()


def text_center(draw: ImageDraw.ImageDraw, box: tuple[int, int, int, int], text: str,
                font, fill) -> None:
    l, t, r, b = box
    bb = draw.multiline_textbbox((0, 0), text, font=font, align="center", spacing=2)
    w, h = bb[2] - bb[0], bb[3] - bb[1]
    draw.multiline_text((l + (r - l - w) / 2 - bb[0], t + (b - t - h) / 2 - bb[1]),
                        text, font=font, fill=fill, align="center", spacing=2)


def paste_thumb(canvas: Image.Image, path: Path, box: tuple[int, int, int, int], pad: int = 6) -> None:
    l, t, r, b = box
    draw = ImageDraw.Draw(canvas)
    draw.rectangle([l, t, r, b], fill=(14, 18, 27))
    draw.rectangle([l, t, r, b], outline=(44, 56, 74), width=1)
    image = Image.open(path).convert("RGBA")
    image.thumbnail((r - l - pad * 2, b - t - pad * 2), Image.Resampling.LANCZOS)
    x = l + (r - l - image.width) // 2
    y = t + (b - t - image.height) // 2
    canvas.paste(image, (x, y), image)


def make_screen_montage(name: str, out_path: Path) -> None:
    before = Image.open(WORK / "avant" / f"{name}.png").convert("RGB")
    after = Image.open(WORK / "apres" / f"{name}.png").convert("RGB")
    w, h = before.size
    header = 38
    gap = 12
    canvas = Image.new("RGB", (w * 2 + gap, h + header), (8, 12, 20))
    draw = ImageDraw.Draw(canvas)
    canvas.paste(before, (0, header))
    canvas.paste(after, (w + gap, header))
    font = load_font(18, bold=True)
    text_center(draw, (0, 0, w, header), "AVANT — boutons HD hérités", font, (255, 196, 140))
    text_center(draw, (w + gap, 0, w * 2 + gap, header), "APRÈS — prototype original (staging)", font, (134, 240, 220))
    draw.rectangle([w, header, w + gap - 1, h + header], fill=(8, 12, 20))
    canvas.save(out_path, quality=91, optimize=True)


def make_planche(records, out_path: Path, title: str, subtitle: str) -> None:
    cols = 4
    cell_w, cell_h = 360, 212
    margin = 20
    header = 82
    rows = max(1, (len(records) + cols - 1) // cols)
    width = cols * cell_w + margin * 2
    height = header + rows * cell_h + margin
    canvas = Image.new("RGB", (width, height), (10, 14, 23))
    draw = ImageDraw.Draw(canvas)
    draw.text((margin, 14), title, font=load_font(24, bold=True), fill=(238, 244, 255))
    draw.text((margin, 48), subtitle, font=load_font(14), fill=(162, 178, 200))
    font_label = load_font(13, bold=True)
    font_small = load_font(12)
    for index, rec in enumerate(records):
        col, row = index % cols, index // cols
        x = margin + col * cell_w
        y = header + row * cell_h
        draw.rectangle([x + 2, y + 2, x + cell_w - 4, y + cell_h - 4], fill=(16, 22, 33),
                       outline=(40, 54, 74), width=1)
        label = f"{rec['textureId']} · {rec['name']} · f{rec['frame']}"
        draw.text((x + 10, y + 6), label, font=font_label, fill=(230, 238, 252))
        dims = f"{rec['logicalSize'][0]}×{rec['logicalSize'][1]} logique → {rec['outputSize'][0]}×{rec['outputSize'][1]} HD"
        draw.text((x + 10, y + 23), dims, font=font_small, fill=(150, 168, 192))
        left_box = (x + 10, y + 44, x + 170, y + 180)
        right_box = (x + 180, y + 44, x + 340, y + 180)
        paste_thumb(canvas, ROOT / rec["output"], left_box)
        paste_thumb(canvas, WORK / "apres_assets" / rec["dir"] / f"{rec['frame']}.png", right_box)
        text_center(draw, (left_box[0], y + 181, left_box[2], y + 203), "AVANT", font_small, (240, 150, 120))
        text_center(draw, (right_box[0], y + 181, right_box[2], y + 203), "APRÈS", font_small, (122, 232, 212))
    canvas.save(out_path, quality=90, optimize=True)


def make_unchanged_sheet(metrics: dict) -> None:
    cols = 3
    thumb_w = 400
    thumb_h = round(thumb_w * 480 / 820)
    cell_w, cell_h = thumb_w + 24, thumb_h + 54
    rows = (len(UNCHANGED) + cols - 1) // cols
    canvas = Image.new("RGB", (cols * cell_w + 24, rows * cell_h + 80), (10, 14, 23))
    draw = ImageDraw.Draw(canvas)
    draw.text((24, 14), "Écrans inchangés par le remplacement (5/13)", font=load_font(24, bold=True), fill=(238, 244, 255))
    draw.text((24, 48), "0 pixel d'écart > 16 entre l'avant et l'après.", font=load_font(14), fill=(162, 178, 200))
    font = load_font(13, bold=True)
    for index, name in enumerate(UNCHANGED):
        col, row = index % cols, index // cols
        x = 24 + col * cell_w
        y = 80 + row * cell_h
        image = Image.open(WORK / "apres" / f"{name}.png").convert("RGB").resize((thumb_w, thumb_h), Image.Resampling.LANCZOS)
        canvas.paste(image, (x, y))
        draw.rectangle([x, y, x + thumb_w - 1, y + thumb_h - 1], outline=(48, 64, 86), width=1)
        draw.text((x + 2, y + thumb_h + 6), f"{name} — {metrics[name]['changedPixels']} px changés", font=font, fill=(206, 220, 238))
    canvas.save(DOCS / "montages" / "ecrans-inchanges.jpg", quality=90, optimize=True)


MODULE_CROP = (22, 1090, 414, 1302)


def _bands(values: np.ndarray, gap_px: int = 3) -> list[tuple[int, int]]:
    indices = np.where(values)[0]
    if not len(indices):
        return []
    result: list[tuple[int, int]] = []
    start = previous = int(indices[0])
    for value in indices[1:]:
        value = int(value)
        if value - previous > gap_px:
            result.append((start, previous))
            start = value
        previous = value
    result.append((start, previous))
    return result


def make_modules_evidence() -> dict:
    """Capture ciblée des modules 55/56/57 : rendu complet --render-modules."""
    before_path = WORK / "avant_modules" / "module-lab.png"
    after_path = WORK / "apres_modules" / "module-lab.png"
    before_report = json.loads((WORK / "avant_modules" / "module-lab-report.json").read_text(encoding="utf-8"))
    after_report = json.loads((WORK / "apres_modules" / "module-lab-report.json").read_text(encoding="utf-8"))
    for label, report in (("avant", before_report), ("apres", after_report)):
        if not bool(report.get("ok", False)):
            raise RuntimeError(f"rapport --render-modules non ok ({label})")
    before = Image.open(before_path).convert("RGB")
    after = Image.open(after_path).convert("RGB")
    if before.size != after.size:
        raise RuntimeError("tailles des rendus modules différentes")
    shutil.copy2(before_path, DOCS / "avant" / "module-lab.png")
    shutil.copy2(after_path, DOCS / "apres" / "module-lab.png")
    crop_before = before.crop(MODULE_CROP)
    crop_after = after.crop(MODULE_CROP)
    crop_before.save(DOCS / "avant" / "modules-55-57.png")
    crop_after.save(DOCS / "apres" / "modules-55-57.png")
    factor = 2
    cw, ch = crop_before.width * factor, crop_before.height * factor
    gap, header = 12, 38
    canvas = Image.new("RGB", (cw * 2 + gap, ch + header), (8, 12, 20))
    canvas.paste(crop_before.resize((cw, ch), Image.Resampling.NEAREST), (0, header))
    canvas.paste(crop_after.resize((cw, ch), Image.Resampling.NEAREST), (cw + gap, header))
    draw = ImageDraw.Draw(canvas)
    font = load_font(18, bold=True)
    text_center(draw, (0, 0, cw, header), "AVANT — boutons HD hérités", font, (255, 196, 140))
    text_center(draw, (cw + gap, 0, cw * 2 + gap, header), "APRÈS — prototype original (staging)", font, (134, 240, 220))
    draw.rectangle([cw, header, cw + gap - 1, header + ch], fill=(8, 12, 20))
    canvas.save(DOCS / "montages" / "modules-55-57-avant-apres.jpg", quality=92, optimize=True)

    na = np.asarray(before).astype(np.int16)
    nb = np.asarray(after).astype(np.int16)
    diff = np.abs(na - nb)
    mask = diff.max(axis=2) > 16
    total = int(mask.sum())
    ys, xs = np.where(mask)
    bbox = [int(xs.min()), int(ys.min()), int(xs.max()), int(ys.max())] if total else []
    y_bands = _bands(mask.any(axis=1))
    x_bands = _bands(mask.any(axis=0))
    if len(y_bands) != 3 or len(x_bands) != 3:
        raise RuntimeError(f"régions changées inattendues dans le labo : {y_bands} / {x_bands}")
    detail = before_report.get("detail", [])
    row_index = {int(item["type"]): i for i, item in enumerate(detail)}
    names = {int(item["type"]): str(item.get("name", "")) for item in detail}
    rows = []
    inside = 0
    for type_id, (y0, y1) in zip((55, 56, 57), y_bands):
        cells = []
        levels = []
        for level, (x0, x1) in enumerate(x_bands, 1):
            count = int(mask[y0:y1 + 1, x0:x1 + 1].sum())
            cells.append(count)
            if count:
                levels.append(level)
        row_pixels = int(mask[y0:y1 + 1].sum())
        inside += row_pixels
        rows.append({
            "type": type_id, "name": names.get(type_id, ""),
            "rowIndex": row_index.get(type_id, -1),
            "levelsChanged": levels, "cells": cells, "changedPixels": row_pixels,
        })
    payload = {
        "date": "2026-12-23",
        "render": {
            "flag": "--render-modules",
            "size": [before.width, before.height],
            "cropBox": list(MODULE_CROP),
            "gridScale": before_report.get("gridScale"),
            "shipLevel": before_report.get("shipLevel"),
            "beforeOk": bool(before_report.get("ok", False)),
            "afterOk": bool(after_report.get("ok", False)),
            "beforeLayers": before_report.get("layers"),
            "afterLayers": after_report.get("layers"),
            "missingArt": len(before_report.get("missingArt", [])) + len(after_report.get("missingArt", [])),
        },
        "changedPixels": total,
        "pctChanged": round(100.0 * total / (before.width * before.height), 3),
        "meanAbs": round(float(diff.mean()), 4),
        "bbox": bbox,
        "insideRows55to57": inside,
        "outsideRows55to57": total - inside,
        "rows": rows,
        "files": {
            "before": "avant/module-lab.png", "after": "apres/module-lab.png",
            "cropBefore": "avant/modules-55-57.png", "cropAfter": "apres/modules-55-57.png",
            "montage": "montages/modules-55-57-avant-apres.jpg",
        },
    }
    (DOCS / "mesures-modules.json").write_text(
        json.dumps(payload, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    return payload


def main() -> int:
    for sub in ("avant", "apres", "montages"):
        if (DOCS / sub).exists():
            shutil.rmtree(DOCS / sub)
    for sub in ("avant", "apres", "montages"):
        (DOCS / sub).mkdir(parents=True, exist_ok=True)
    (DOCS / ".gdignore").write_text("", encoding="utf-8")

    old = json.loads(OLD_MANIFEST.read_text(encoding="utf-8"))
    new = json.loads(NEW_MANIFEST.read_text(encoding="utf-8"))
    textures = json.loads((ROOT / "Data" / "textures.json").read_text(encoding="utf-8-sig"))["textures"]
    new_by_key = {(r["textureId"], r["frame"]): r for r in new["records"]}

    records = []
    for rec in old["records"]:
        tid = int(rec["textureId"])
        frame = int(rec["frame"])
        sprite = (textures[str(tid)].get("sprite") or {})
        old_path = ROOT / rec["output"]
        new_path = WORK / "apres_assets" / rec["dir"] / f"{frame}.png"
        status = status_of(tid)
        if status == "visible":
            screens, note, refs = VISIBLE[tid]["screens"], VISIBLE[tid]["note"], VISIBLE[tid]["refs"]
        elif status == "module":
            screens, note, refs = MODULE_USED[tid]["screens"], MODULE_USED[tid]["note"], MODULE_USED[tid]["refs"]
        elif status == "masque":
            screens, note, refs = [], MASKED[tid]["note"], MASKED[tid]["refs"]
        else:
            screens, note, refs = [], UNUSED[tid], []
        entry = {
            "textureId": tid,
            "name": rec["name"],
            "dir": rec["dir"],
            "frame": frame,
            "output": rec["output"],
            "logicalSize": [int(v) for v in sprite.get("size", rec["sourceSize"])],
            "sourceSize": rec["sourceSize"],
            "outputSize": rec["outputSize"],
            "scale": rec["scale"],
            "bytesBefore": old_path.stat().st_size,
            "sha256Before": sha256(old_path),
            "bytesAfter": new_path.stat().st_size,
            "sha256After": new_by_key[(tid, frame)]["sha256"],
            "status": status,
            "screens": screens,
            "note": note,
            "refs": refs,
        }
        records.append(entry)

    metrics = json.loads((WORK / "mesures.json").read_text(encoding="utf-8"))
    for name in CHANGED:
        shutil.copy2(WORK / "avant" / f"{name}.png", DOCS / "avant" / f"{name}.png")
        shutil.copy2(WORK / "apres" / f"{name}.png", DOCS / "apres" / f"{name}.png")
        make_screen_montage(name, DOCS / "montages" / f"{name}-avant-apres.jpg")

    visible_records = [r for r in records if r["status"] == "visible"]
    module_records = [r for r in records if r["status"] == "module"]
    masked_records = [r for r in records if r["status"] == "masque"]
    unused_records = [r for r in records if r["status"] == "inutilise"]
    make_planche(visible_records, DOCS / "montages" / "planche-boutons-visibles.jpg",
                 "Boutons visibles dans les 13 captures — 14 textures, 24 frames",
                 "Rendus dans 8 écrans sur 13 ; 24 frames remplacées (avant → après).")
    make_planche(module_records, DOCS / "montages" / "planche-boutons-modules.jpg",
                 "Boutons des modules 55/56/57 — 4 textures, 7 frames",
                 "Appelés par HangarAssets.module_layers() ; frame 1 seule tracée par le code pour 154/155/158/160.")
    make_planche(masked_records, DOCS / "montages" / "planche-boutons-masques.jpg",
                 "Boutons masqués par l'interface — 10 textures, 16 frames",
                 "Présents dans les scènes ou le menu mais remplacés par du dessin vectoriel ou masqués.")
    make_planche(unused_records, DOCS / "montages" / "planche-boutons-inutilises.jpg",
                 "Boutons sans usage — 6 textures, 6 frames",
                 "Aucune animation de scène, référence de script ni appel module_layers() ; remplacés pour éliminer l'héritage.")
    make_unchanged_sheet(metrics)
    module_metrics = make_modules_evidence()

    payload = {
        "date": "2026-12-23",
        "assetsModified": False,
        "manifestBefore": {
            "generator": old.get("generator"),
            "count": old.get("count"),
            "textures": old.get("textures"),
            "bytes": sum(r["bytesBefore"] for r in records),
        },
        "manifestProposed": {
            "generator": new.get("generator"),
            "origin": new.get("origin"),
            "count": new.get("count"),
            "textures": new.get("textures"),
            "bytes": sum(r["bytesAfter"] for r in records),
        },
        "trackedFiles": 54,
        "untrackedImportFiles": 53,
        "sameOutputSizes": all(
            r["outputSize"] == new_by_key[(r["textureId"], r["frame"])]["outputSize"] for r in records),
        "sameShaBefore": sum(1 for r in old["records"] if r["sha256"] == sha256(ROOT / r["output"])),
        "counts": {
            "used": {
                "textures": len({r["textureId"] for r in visible_records + module_records}),
                "frames": len(visible_records) + len(module_records),
                "visibleInDefaultCaptures": {
                    "textures": len({r["textureId"] for r in visible_records}),
                    "frames": len(visible_records),
                },
                "modules55to57": {
                    "textures": len({r["textureId"] for r in module_records}),
                    "frames": len(module_records),
                },
            },
            "masked": {
                "textures": len({r["textureId"] for r in masked_records}),
                "frames": len(masked_records),
            },
            "unused": {
                "textures": len({r["textureId"] for r in unused_records}),
                "frames": len(unused_records),
            },
            "total": {"textures": len({r["textureId"] for r in records}), "frames": len(records)},
        },
        "records": records,
    }
    (DOCS / "inventaire.json").write_text(json.dumps(payload, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    (DOCS / "mesures-ecrans.json").write_text(json.dumps(metrics, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    (DOCS / "manifest-propose.json").write_text(json.dumps(new, indent=1, ensure_ascii=False) + "\n", encoding="utf-8")
    print("Dossier livré :", DOCS)
    print("Fichiers :", sum(1 for p in DOCS.rglob("*") if p.is_file()))
    print("Visibles (13 captures) :", len({r["textureId"] for r in visible_records}), "textures /", len(visible_records), "frames")
    print("Modules 55/56/57 :", len({r["textureId"] for r in module_records}), "textures /", len(module_records), "frames")
    print("Masqués :", len({r["textureId"] for r in masked_records}), "textures /", len(masked_records), "frames")
    print("Inutilisés :", len({r["textureId"] for r in unused_records}), "textures /", len(unused_records), "frames")
    print("Modules labo :", module_metrics["changedPixels"], "px changés, bbox", module_metrics["bbox"],
          "lignes", [(row["type"], row["levelsChanged"]) for row in module_metrics["rows"]])
    print("Octets avant/après :", payload["manifestBefore"]["bytes"], payload["manifestProposed"]["bytes"])
    # Table fragments pour le README
    lines = []
    seen = {}
    for rec in records:
        seen.setdefault(rec["textureId"], []).append(rec)
    for tid, group in seen.items():
        first = group[0]
        status = {"visible": "Visible", "module": "Utilisée (module)", "masque": "Masquée", "inutilise": "Inutilisée"}[first["status"]]
        if first["status"] == "module":
            screens = "modules (+ hangar, craft, shop, game, winroom si 55-57)"
        else:
            screens = ", ".join(first["screens"]) if first["screens"] else "—"
        logi = f"{first['logicalSize'][0]}×{first['logicalSize'][1]}"
        hd = f"{first['outputSize'][0]}×{first['outputSize'][1]}"
        frames = ", ".join(str(r["frame"]) for r in group)
        before = sum(r["bytesBefore"] for r in group)
        after = sum(r["bytesAfter"] for r in group)
        lines.append(f"| {tid} | `{first['name']}` | `{first['dir']}` | {len(group)} ({frames}) | {logi} | {hd} | {first['scale']}× | {before} | {after} | {status} | {screens} |")
    (WORK / "table_textures.md").write_text("\n".join(lines) + "\n", encoding="utf-8")
    lines = []
    for i, rec in enumerate(records, 1):
        lines.append(
            f"| {i} | `{rec['dir']}/{rec['frame']}.png` | {rec['textureId']} | {rec['frame']} | "
            f"{rec['logicalSize'][0]}×{rec['logicalSize'][1]} | {rec['outputSize'][0]}×{rec['outputSize'][1]} | "
            f"{rec['scale']}× | {rec['bytesBefore']} | {rec['bytesAfter']} | "
            f"`{rec['sha256Before'][:12]}…` → `{rec['sha256After'][:12]}…` |")
    (WORK / "table_png.md").write_text("\n".join(lines) + "\n", encoding="utf-8")
    lines = []
    for name in CHANGED + UNCHANGED:
        m = metrics[name]
        state = "changé" if m["changedPixels"] else "identique"
        bbox = "—" if not m["bbox"] else "(" + ", ".join(str(v) for v in m["bbox"]) + ")"
        lines.append(f"| `{name}` | {m['changedPixels']} | {m['pctChanged']:.3f} % | {m['meanAbs']:.3f} | {bbox} | {state} |")
    (WORK / "table_ecrans.md").write_text("\n".join(lines) + "\n", encoding="utf-8")
    lines = ["| Type | Nom | Ligne | Niveaux modifiés | Pixels changés |",
             "| ---: | --- | ---: | --- | ---: |"]
    for row in module_metrics["rows"]:
        levels = ", ".join("N%d" % value for value in row["levelsChanged"])
        lines.append(f"| {row['type']} | {row['name']} | {row['rowIndex']} | {levels} | {row['changedPixels']} |")
    (WORK / "table_modules.md").write_text("\n".join(lines) + "\n", encoding="utf-8")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
