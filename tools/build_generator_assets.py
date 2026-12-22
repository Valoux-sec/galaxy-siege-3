#!/usr/bin/env python3
"""Construit les métadonnées d'ancrage des pièces des générateurs.

Les PNG FFDec sont recadrés sur les pixels visibles. Pour replacer une pièce
autour de son point d'enregistrement Flash, il faut l'origine du symbole dans
l'image. FFDec l'expose dans le SVG de frame : la translation du premier <g>
est l'offset appliqué au contenu ; l'origine est donc (-tx, -ty).

Le fichier produit (Data/generator_parts.json) est une donnée dérivée, pas une
modification des JSON d'origine. Les images restent dans apk-work/.
"""

from __future__ import annotations

import json
import re
import subprocess
import tempfile
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SWF = ROOT / "apk-work" / "apk" / "assets" / "Executorandroid.swf"
FFDEC = ROOT / "tools" / "ffdec" / "ffdec-cli.jar"
DATA = ROOT / "Data"
SPRITES = ROOT / "apk-work" / "decompiled" / "sprites"

# Textures de base utilisées par Player.getGunTextureFrame / getModuleFrame,
# Player.generateRocket et Galaxy.generateAlien.
BASE_TEXTURES = [33, 34, 36, 37, 38, 39, 41, 45, 50, 51, 52, 54, 138, 163]

# Pièces assemblées par les générateurs, avec leur identifiant de symbole
# source utilisé par l'export FFDec.
PARTS = {
    "turret_detail": 972,
    "rocket_detail": 946,
    "alien_detail": 826,
    "enemy_spike": 937,
    "enemy_eye": 874,
    "enemy_jaws": 912,
    "enemy_hand": 280,
    "enemy_neck": 294,
    "module_frame": 939,
    "module_fire": 488,
    "hp_bar_frame": 435,
}


def load(path: Path) -> dict:
    return json.loads(path.read_text(encoding="utf-8"))


def png_size(path: Path) -> list[int]:
    with Image.open(path) as image:
        return [image.width, image.height]


def parse_frame_svg(path: Path) -> dict:
    text = path.read_text(encoding="utf-8")
    width = float(re.search(r'width="([\d.]+)px"', text).group(1))
    height = float(re.search(r'height="([\d.]+)px"', text).group(1))
    # Le premier groupe est toujours la transformation du contenu recadré.
    match = re.search(r'<g transform="matrix\(([^)]+)\)"', text)
    if not match:
        raise ValueError(f"transformation absente : {path}")
    values = [float(value) for value in match.group(1).split(",")]
    head = text.split("</g>", 1)[0]
    child_uses = len(re.findall(r"<use\b", head))
    # generateGun / generateModule mettent `body` à l'échelle ; ce <use> est
    # placé dans le repère du symbole et c'est donc son point d'enregistrement
    # qui sert de centre de mise à l'échelle (32,32 pour une texture 64 x 64).
    body = None
    for use in re.findall(r"<use\b[^>]*>", head):
        name = re.search(r'id="([^"]+)"', use)
        if not name or name.group(1) != "body":
            continue
        matrix = re.search(r'matrix\(([^)]+)\)', use)
        if not matrix:
            continue
        body_values = [float(value) for value in matrix.group(1).split(",")]
        body = {
            "matrix": [round(value, 5) for value in body_values],
            "origin": [round(body_values[4], 3), round(body_values[5], 3)],
        }
        break
    return {
        "svgSize": [round(width, 3), round(height, 3)],
        "matrix": values,
        "origin": [round(-values[4], 3), round(-values[5], 3)],
        "childCalls": child_uses,
        "body": body,
    }


def export_svgs(ids: list[int], destination: Path) -> None:
    if not FFDEC.exists():
        raise SystemExit(f"FFDec introuvable : {FFDEC}")
    if not SWF.exists():
        raise SystemExit(f"SWF introuvable : {SWF}")
    command = [
        "java",
        "-jar",
        str(FFDEC),
        "-format",
        "sprite:svg",
        "-selectid",
        ",".join(str(i) for i in ids),
        "-export",
        "sprite",
        str(destination),
        str(SWF),
    ]
    result = subprocess.run(command, capture_output=True, text=True, timeout=180)
    if result.returncode != 0:
        raise SystemExit(result.stdout[-2000:] + result.stderr[-2000:])


def directory_for(char_id: int) -> Path:
    matches = sorted(SPRITES.glob(f"DefineSprite_{char_id}_*"))
    if not matches:
        raise SystemExit(f"dossier de sprite absent pour {char_id}")
    return matches[0]


def frame_entries(directory: Path, svg_directory: Path) -> tuple[list[dict], dict | None]:
    ## Retourne les frames publiées et le `body` de la frame 1 (non publié,
    ## utilisé pour `bodyOrigin`).
    frames = []
    body = None
    for png in sorted(directory.glob("*.png"), key=lambda p: int(p.stem)):
        svg = svg_directory / f"{png.stem}.svg"
        if not svg.exists():
            raise SystemExit(f"SVG de frame absent : {svg}")
        parsed = parse_frame_svg(svg)
        if body is None:
            body = parsed["body"]
        frames.append({
            "frame": int(png.stem),
            "file": png.name,
            "size": png_size(png),
            "origin": parsed["origin"],
            "svgSize": parsed["svgSize"],
            "matrix": parsed["matrix"],
            "childCalls": parsed["childCalls"],
        })
    return frames, body


def char_id_for_sprite(sprite: dict) -> int:
    match = re.search(r"DefineSprite_(\d+)_", str(sprite.get("dir", "")))
    if not match:
        raise SystemExit(f"identifiant de sprite absent : {sprite.get('dir')!r}")
    return int(match.group(1))


def published_frames(frames: list[dict]) -> list[dict]:
    return [
        {field: frame[field] for field in ("frame", "file", "size", "origin") if field in frame}
        for frame in frames
    ]


def main() -> None:
    textures = load(DATA / "textures.json")["textures"]

    wanted: list[int] = list(PARTS.values())
    for texture_id in BASE_TEXTURES:
        sprite = textures.get(str(texture_id), {}).get("sprite")
        if sprite:
            wanted.append(char_id_for_sprite(sprite))
    wanted = sorted(set(wanted))

    with tempfile.TemporaryDirectory(prefix="gs3-generator-svg-") as temp:
        temp_path = Path(temp)
        export_svgs(wanted, temp_path)

        bases: dict[str, dict] = {}
        child_calls: dict[str, int] = {}
        for texture_id in BASE_TEXTURES:
            key = str(texture_id)
            texture = textures.get(key)
            if not texture or not texture.get("sprite"):
                continue
            sprite = texture["sprite"]
            char_id = char_id_for_sprite(sprite)
            svg_dir = next(temp_path.glob(f"DefineSprite_{char_id}_*"))
            raw_frames, body = frame_entries(directory_for(char_id), svg_dir)
            calls = raw_frames[0]["childCalls"] if raw_frames else 0
            frames = published_frames(raw_frames)
            bases[key] = {
                "dir": sprite["dir"],
                "rect": texture["rect"],
                "mid": texture["mid"],
                "childCalls": calls,
                "frames": frames,
            }
            if body:
                bases[key]["bodyOrigin"] = body["origin"]
            child_calls[key] = calls

        parts: dict[str, dict] = {}
        for name, char_id in PARTS.items():
            svg_dir = next(temp_path.glob(f"DefineSprite_{char_id}_*"))
            raw_frames, _body = frame_entries(directory_for(char_id), svg_dir)
            parts[name] = {
                "dir": directory_for(char_id).name,
                "frames": published_frames(raw_frames),
            }

    output = {
        "schema": "reborn.generator-parts/1",
        "description": "Ancrages et frames des pièces de composition des armes, modules et aliens.",
        "notes": [
            "Origines calculées à partir des dimensions des frames et des transformations de placement.",
            "childCalls compte les appels de tirage aléatoire des enfants de la base ; bodyOrigin est le point de mise à l'échelle du corps.",
        ],
        "baseTextures": bases,
        "parts": parts,
    }
    path = DATA / "generator_parts.json"
    path.write_text(json.dumps(output, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    print(f"{path} : {len(bases)} textures de base, {len(parts)} pièces")
    for name, part in parts.items():
        print(f"  {name}: {len(part['frames'])} frame(s), origine {part['frames'][0]['origin']}")
    for key, base in bases.items():
        print(f"  base {key}: {len(base['frames'])} frame(s), "
              f"childCalls={child_calls[key]}")


if __name__ == "__main__":
    main()
