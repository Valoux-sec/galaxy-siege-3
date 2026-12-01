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

# Pièces assemblées par les générateurs (noms de classes Flash).
PARTS = {
    "_ship_detail_s": 972,
    "_rocket_details": 946,
    "_alien_details1": 826,
    "_enemy_spike": 937,
    "_enemy_eye": 874,
    "_enemy_jaws": 912,
    "_enemy_hand": 280,
    "_enemy_neck": 294,
    "_module_base2": 939,
    "_module_fire": 488,
    "_hp_back_bg": 435,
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
    return {
        "svgSize": [round(width, 3), round(height, 3)],
        "matrix": values,
        "origin": [round(-values[4], 3), round(-values[5], 3)],
        "childCalls": child_uses,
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


def frame_entries(directory: Path, svg_directory: Path) -> list[dict]:
    frames = []
    for png in sorted(directory.glob("*.png"), key=lambda p: int(p.stem)):
        svg = svg_directory / f"{png.stem}.svg"
        if not svg.exists():
            raise SystemExit(f"SVG de frame absent : {svg}")
        parsed = parse_frame_svg(svg)
        frames.append({
            "frame": int(png.stem),
            "file": png.name,
            "size": png_size(png),
            "origin": parsed["origin"],
            "svgSize": parsed["svgSize"],
            "matrix": parsed["matrix"],
            "childCalls": parsed["childCalls"],
        })
    return frames


def main() -> None:
    textures = load(DATA / "textures.json")["textures"]
    symbols = {entry["name"]: entry for entry in load(DATA / "symbols.json")["symbols"]}

    wanted: list[int] = list(PARTS.values())
    for texture_id in BASE_TEXTURES:
        sprite = textures.get(str(texture_id), {}).get("sprite")
        if sprite:
            wanted.append(int(sprite["charId"]))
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
            char_id = int(sprite["charId"])
            svg_dir = next(temp_path.glob(f"DefineSprite_{char_id}_*"))
            frames = frame_entries(directory_for(char_id), svg_dir)
            bases[key] = {
                "name": texture["name"],
                "charId": char_id,
                "dir": sprite["dir"],
                "rect": texture["rect"],
                "mid": texture["mid"],
                "childCalls": frames[0]["childCalls"] if frames else 0,
                "frames": frames,
            }
            child_calls[key] = frames[0]["childCalls"] if frames else 0

        parts: dict[str, dict] = {}
        for name, char_id in PARTS.items():
            symbol = symbols.get(name)
            if not symbol:
                raise SystemExit(f"symbole absent : {name}")
            svg_dir = next(temp_path.glob(f"DefineSprite_{char_id}_*"))
            frames = frame_entries(directory_for(char_id), svg_dir)
            parts[name] = {
                "id": char_id,
                "name": name,
                "dir": symbol["spriteDir"],
                "frames": frames,
            }

    output = {
        "generator": "tools/build_generator_assets.py",
        "source": "apk-work/apk/assets/Executorandroid.swf",
        "note": (
            "Origines calculées depuis les SVG de frames FFDec. "
            "childCalls = nombre de <use> directs dans la frame 1 ; "
            "il correspond aux appels Random.g() de génération des enfants."
        ),
        "baseTextures": bases,
        "parts": parts,
    }
    path = DATA / "generator_parts.json"
    path.write_text(json.dumps(output, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    print(f"{path} : {len(bases)} textures de base, {len(parts)} pièces")
    for name, part in parts.items():
        print(f"  {name}: {len(part['frames'])} frame(s), origine {part['frames'][0]['origin']}")
    for key, base in bases.items():
        print(f"  base {key} {base['name']}: {len(base['frames'])} frame(s), "
              f"childCalls={child_calls[key]}")


if __name__ == "__main__":
    main()
