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
- les créations originales 25, 26, 27, 31, 35, 43 (`Space_StarB_pic`,
  `Tiles_s1..s4`, `Space_StarF_pic`), calculées par
  `tools/build_original_world_art.py` ; leurs enregistrements existants du
  manifeste sont conservés tels quels ;
- les boutons, déjà couverts par `assets/sprites/hd_buttons` ;
- les dossiers déjà produits par `build_hd_enemy_assets.py`.

Usage :
    py -3 tools/build_hd_sprites.py
"""

from __future__ import annotations

import hashlib
import json
import math
import re
import shutil
import subprocess
import tempfile
import zipfile
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
APK = ROOT / "galaxy-siege-3.apk"
SWF_ENTRY = "assets/Executorandroid.swf"
FFDEC = ROOT / "tools" / "ffdec" / "ffdec-cli.jar"
HD_ROOT = ROOT / "assets" / "sprites" / "hd"
MANIFEST = HD_ROOT / "manifest-sprites.json"
TARGET_SIDE = 1536

## Créations originales calculées par tools/build_original_world_art.py :
# 25 = Space_StarB_pic, 26/31/35/43 = Tiles_s1..s4, 27 = Space_StarF_pic.
# Ce script ne les ré-exporte ni ne les modifie.
ORIGINAL_WORLD_IDS = {25, 26, 27, 31, 35, 43}
EXCLUDE_IDS = {15, 16, 33, 36, 38, 44, 55, 81, 182} | ORIGINAL_WORLD_IDS
ZOOM_OVERRIDES = {28: 4, 29: 8, 30: 8, 40: 8, 42: 8, 96: 8, 195: 5}


def char_id_from_dir(directory: str) -> int:
    match = re.match(r"DefineSprite_(\d+)_", directory)
    if not match:
        raise SystemExit(f"identifiant de sprite absent : {directory!r}")
    return int(match.group(1))


def is_button_art(directory: str) -> bool:
    return (ROOT / "assets" / "sprites" / "hd_buttons" / directory).is_dir()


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


def copy_frames(source: Path, char_id: int, target: Path) -> list[dict]:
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
        if is_button_art(directory):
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
            ids = [char_id_from_dir(str(entry["sprite"].get("dir", "")))
                   for _texture_id, entry in entries]
            export_sprites(swf, sorted(set(ids)), zoom, destination)
            for texture_id, texture in entries:
                sprite = texture["sprite"]
                char_id = char_id_from_dir(str(sprite.get("dir", "")))
                directory = str(sprite["dir"])
                target = HD_ROOT / directory
                frames = copy_frames(destination, char_id, target)
                record = {
                    "name": texture.get("name", ""),
                    "dir": directory,
                    "zoom": zoom,
                    "logicalSize": sprite.get("size", []),
                    "frames": frames,
                    "sha256": sha256(target / frames[0]["file"]),
                }
                records[str(texture_id)] = record
                print(f"{texture_id:3} {texture.get('name', ''):24} {directory}: "
                      f"{len(frames)} frame(s) x{zoom}")

    previous_records = {}
    if MANIFEST.exists():
        try:
            previous = json.loads(MANIFEST.read_text(encoding="utf-8"))
            previous_records = previous.get("records", {})
        except (OSError, ValueError):
            previous_records = {}
    for key in sorted(ORIGINAL_WORLD_IDS):
        record = previous_records.get(str(key))
        if isinstance(record, dict):
            records[str(key)] = record
    MANIFEST.write_text(json.dumps({
        "generator": "tools/build_original_world_art.py + tools/build_hd_sprites.py",
        "source": "galaxy-siege-3.apk / assets/Executorandroid.swf",
        "targetSide": TARGET_SIDE,
        "note": (
            "Ré-export vectoriel FFDec des textures encore en basse résolution. "
            "Les images se dessinent à leur taille logique (Data/textures.json). "
            "Textures originales 25 (Space_StarB_pic), 26/31/35/43 (Tiles_s1..s4) "
            "et 27 (Space_StarF_pic) : créations de tools/build_original_world_art.py "
            "conservées telles quelles dans le manifeste."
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
