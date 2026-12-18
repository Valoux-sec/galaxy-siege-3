#!/usr/bin/env python3
"""Ré-exporte en HD toutes les textures encore en basse résolution.

Le SWF contient les formes vectorielles : FFDec les redessine à un zoom
calculé pour viser ~1536 px sur le plus grand côté (2x à 8x selon la source).
Les PNG produits gardent l'arborescence des sprites d'origine :

    assets/sprites/hd/<dir>/<n>.png

`HangarAssets.hd_sprite_texture()` les charge avec leur taille logique, donc
les écrans continuent de dessiner à l'empreinte de l'APK.

Sont exclus :
- les polices bitmap 15/16 (atlas découpés par glyphe) ;
- les corps d'aliens 33/36/38 (art HD fourni par le dépôt) ;
- les textures déjà remplacées par un PNG fourni (44, 55, 81, 182) ;
- les boutons, déjà couverts par `assets/sprites/hd_buttons` ;
- les dossiers déjà produits par `build_hd_enemy_assets.py`.

Usage :
    py -3 tools/build_hd_sprites.py
"""

from __future__ import annotations

import hashlib
import json
import math
import shutil
import subprocess
import sys
import tempfile
import zipfile
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
import smooth_terrain_tiles as terrain_smoothing

SMOOTH_TILESETS = {entry[0]: entry
                   for entry in terrain_smoothing.TILESETS}

ROOT = Path(__file__).resolve().parents[1]
APK = ROOT / "galaxy-siege-3.apk"
SWF_ENTRY = "assets/Executorandroid.swf"
FFDEC = ROOT / "tools" / "ffdec" / "ffdec-cli.jar"
HD_ROOT = ROOT / "assets" / "sprites" / "hd"
MANIFEST = HD_ROOT / "manifest-sprites.json"
TARGET_SIDE = 1536

EXCLUDE_IDS = {15, 16, 33, 36, 38, 44, 55, 81, 182}
ZOOM_OVERRIDES = {28: 4, 29: 8, 30: 8, 40: 8, 42: 8, 96: 8, 195: 5}
## Textures répétées en fond dont les bords doivent se raccorder.
# 27 = Space_StarF_pic (couche l2 des décors) : l'original FFDec a des formes
# coupées aux bords. Le fondu périodique ci-dessous rend la tuile raccordable.
SEAMLESS_TEXTURE_IDS = {27}
SEAMLESS_BAND_FRACTION = 0.06


def is_button_name(name: str) -> bool:
    lower = name.lower()
    return (
        lower.startswith("btn_")
        or "_btn" in lower
        or lower.endswith("btn")
        or "ui_resume" in lower
        or "pic_button" in lower
        or lower in {"ui_cryg", "ui_cryr", "ui_cryy"}
        or "ui_m_settings" in lower
        or "ui_mm_info" in lower
        or lower == "pic_add"
    )


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def extract_swf(destination: Path) -> Path:
    if not APK.exists():
        raise SystemExit(f"APK introuvable : {APK}")
    with zipfile.ZipFile(APK) as archive:
        archive.extract(SWF_ENTRY, destination)
    return destination / SWF_ENTRY


def export_sprites(swf: Path, ids: list[int], zoom: int, destination: Path) -> None:
    if not FFDEC.exists():
        raise SystemExit(f"FFDec introuvable : {FFDEC}")
    command = [
        "java", "-jar", str(FFDEC),
        "-format", "sprite:png",
        "-zoom", str(zoom),
        "-selectid", ",".join(str(entry) for entry in ids),
        "-export", "sprite", str(destination), str(swf),
    ]
    result = subprocess.run(command, capture_output=True, text=True, timeout=600)
    if result.returncode != 0:
        raise SystemExit(result.stdout[-2000:] + result.stderr[-2000:])


def _blend_seamless_axis(premultiplied: np.ndarray, axis: int,
                         band_fraction: float) -> np.ndarray:
    """Décale l'image d'une demi-tuile sur un axe et fond le raccord."""
    length = premultiplied.shape[axis]
    shifted = np.roll(premultiplied, length // 2, axis=axis)
    half = max(1.0, length * band_fraction)
    distance = np.abs((np.arange(length, dtype=np.float32) + 0.5) - length // 2)
    weight = np.clip(1.0 - (distance - 0.5) / half, 0.0, 1.0)
    weight = weight * weight * (3.0 - 2.0 * weight)
    shaped = weight[None, :, None] if axis == 1 else weight[:, None, None]
    return shifted * (1.0 - shaped) + premultiplied * shaped


def make_seamless(image: Image.Image,
                  band_fraction: float = SEAMLESS_BAND_FRACTION) -> Image.Image:
    """Rend une image répétable aux bords sans couture visible.

    Le raccord est traité par deux passes en RGBA prémultiplié : d'abord
    horizontalement, puis verticalement. Chaque passe décale l'image d'une
    demi-tuile pour placer l'ancien bord au centre, puis mélange l'image
    décalée et l'image courante avec un fondu progressif autour de la ligne
    centrale : les bords externes proviennent des voisinages internes de
    l'image décalée, et l'ancienne couture est fondue au centre. La passe
    verticale conserve la périodicité horizontale acquise par la première.
    """
    rgba = np.asarray(image.convert("RGBA")).astype(np.float32)
    alpha = rgba[:, :, 3:4] / 255.0
    premultiplied = np.concatenate([rgba[:, :, :3] * alpha, alpha], axis=2)
    blended = _blend_seamless_axis(premultiplied, 1, band_fraction)
    blended = _blend_seamless_axis(blended, 0, band_fraction)
    out_alpha = blended[:, :, 3:4]
    rgb = np.where(out_alpha > 1e-6,
                   blended[:, :, :3] / np.maximum(out_alpha, 1e-6), 0.0)
    result = np.concatenate([rgb, out_alpha * 255.0], axis=2)
    return Image.fromarray(np.clip(np.round(result), 0, 255).astype(np.uint8), "RGBA")


def copy_frames(source: Path, char_id: int, target: Path,
                seamless: bool = False) -> list[dict]:
    matches = sorted(source.glob(f"DefineSprite_{char_id}_*"))
    if len(matches) != 1:
        raise SystemExit(f"dossier FFDec ambigu pour le sprite {char_id}")
    frames = sorted(matches[0].glob("*.png"), key=lambda path: int(path.stem))
    if not frames:
        raise SystemExit(f"aucune frame exportée pour {matches[0].name}")
    target.mkdir(parents=True, exist_ok=True)
    # Ne supprime que les PNG : les sidecars .import de Godot restent en place.
    for old in target.glob("*.png"):
        old.unlink()
    records = []
    for frame in frames:
        output = target / frame.name
        if seamless:
            with Image.open(frame) as image:
                make_seamless(image).save(output)
        else:
            shutil.copyfile(frame, output)
        with Image.open(output) as image:
            size = list(image.size)
        records.append({"file": frame.name, "size": size})
    return records


def main() -> int:
    textures = json.loads((ROOT / "Data" / "textures.json").read_text(
        encoding="utf-8-sig"))["textures"]
    groups: dict[int, list[tuple[int, dict]]] = {}
    skipped = []
    for key, texture in sorted(textures.items(), key=lambda item: int(item[0])):
        texture_id = int(key)
        sprite = texture.get("sprite") or {}
        if not sprite or texture_id in EXCLUDE_IDS:
            continue
        name = str(texture.get("name", ""))
        directory = str(sprite.get("dir", ""))
        if is_button_name(name):
            skipped.append((texture_id, name, "bouton HD"))
            continue
        if (HD_ROOT / directory).exists():
            skipped.append((texture_id, name, "déjà HD"))
            continue
        size = sprite.get("size", [1, 1])
        largest = max(1, int(size[0]), int(size[1]))
        zoom = ZOOM_OVERRIDES.get(texture_id,
                                  max(2, min(8, math.ceil(TARGET_SIDE / largest))))
        groups.setdefault(zoom, []).append((texture_id, texture))

    records = {}
    with tempfile.TemporaryDirectory(prefix="gs3-hd-all-") as temporary:
        temp = Path(temporary)
        swf = extract_swf(temp)
        for zoom, entries in sorted(groups.items()):
            destination = temp / f"zoom{zoom}"
            ids = [int(entry["sprite"]["charId"]) for _texture_id, entry in entries]
            export_sprites(swf, sorted(set(ids)), zoom, destination)
            for texture_id, texture in entries:
                sprite = texture["sprite"]
                char_id = int(sprite["charId"])
                directory = str(sprite["dir"])
                target = HD_ROOT / directory
                seamless = texture_id in SEAMLESS_TEXTURE_IDS
                frames = copy_frames(destination, char_id, target, seamless)
                smooth_entry = SMOOTH_TILESETS.get(texture_id)
                if smooth_entry is not None and len(frames) == 1:
                    terrain_smoothing.smooth_file(target / frames[0]["file"],
                                                  smooth_entry[2], smooth_entry[3])
                record = {
                    "name": texture.get("name", ""),
                    "dir": directory,
                    "zoom": zoom,
                    "logicalSize": sprite.get("size", []),
                    "frames": frames,
                    "sha256": sha256(target / frames[0]["file"]),
                }
                if seamless:
                    record["seamless"] = True
                records[str(texture_id)] = record
                print(f"{texture_id:3} {texture.get('name', ''):24} {directory}: "
                      f"{len(frames)} frame(s) x{zoom}")

    MANIFEST.write_text(json.dumps({
        "generator": "tools/build_hd_sprites.py",
        "source": "galaxy-siege-3.apk / assets/Executorandroid.swf",
        "targetSide": TARGET_SIDE,
        "note": (
            "Ré-export vectoriel FFDec des textures encore en basse résolution. "
            "Les images se dessinent à leur taille logique (Data/textures.json). "
            "Space_StarF_pic (27) reçoit un fondu périodique pour se raccorder aux bords."
        ),
        "count": len(records),
        "skipped": [{"id": entry[0], "name": entry[1], "reason": entry[2]}
                    for entry in skipped],
        "records": records,
    }, indent=1, ensure_ascii=False) + "\n", encoding="utf-8")
    print(f"{len(records)} textures HD, {len(skipped)} ignorées.")
    print(f"Manifeste : {MANIFEST.relative_to(ROOT)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
