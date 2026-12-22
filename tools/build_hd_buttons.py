"""Génère les boutons PNG en haute définition à partir des sprites d'origine.

Les boutons de l'APK sont de petits PNG (15 à 255 px). Ce script les
reconstruit à une résolution 4 à 8 fois supérieure avec un rééchantillonnage
Lanczos, un léger gain de couleur/contraste et un nettoyage des pixels
quasi transparents. Les fichiers produits gardent la même arborescence, le
même nom de fichier et le même nombre de frames que les originaux :
`HangarAssets` peut donc les substituer sans modifier les données.

Usage :
    py -3 tools/build_hd_buttons.py
"""

from __future__ import annotations

import hashlib
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageEnhance

ROOT = Path(__file__).resolve().parents[1]
DATA = ROOT / "Data"
SOURCE = ROOT / "assets" / "sprites" / "decompiled"
OUTPUT = ROOT / "assets" / "sprites" / "hd_buttons"
MANIFEST = OUTPUT / "manifest.json"


def button_texture_ids() -> set[int]:
    """Identifiants déjà classés comme boutons dans le manifeste existant."""
    if not MANIFEST.is_file():
        return set()
    try:
        payload = json.loads(MANIFEST.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return set()
    ids: set[int] = set()
    for record in payload.get("records", []):
        if isinstance(record, dict) and "textureId" in record:
            ids.add(int(record["textureId"]))
    return ids


def output_scale(source_size: tuple[int, int]) -> int:
    """Vise environ 1 000 px sur le plus grand côté, sans dépasser 8x."""
    largest = max(source_size)
    if largest <= 0:
        return 8
    return max(4, min(8, 1024 // largest))


def hd_image(source: Image.Image) -> Image.Image:
    source = source.convert("RGBA")
    scale = output_scale(source.size)
    target = (source.width * scale, source.height * scale)

    # Lanczos direct : conserve les couleurs et les alpha d'origine. Le
    # prémultipliage produisait des taches sombres sur certains bords
    # semi-transparents (UI_playBtn).
    result = source.resize(target, Image.Resampling.LANCZOS)
    rgb = result.convert("RGB")
    alpha_image = result.getchannel("A")

    # Pas d'unsharp mask : sur des PNG déjà détourés, il crée un liseré
    # blanc autour des formes. Le Lanczos 8x suffit à lisser les arêtes ;
    # les mipmaps générées au chargement font le reste à l'affichage.
    rgb = ImageEnhance.Color(rgb).enhance(1.04)
    rgb = ImageEnhance.Contrast(rgb).enhance(1.02)

    result = Image.merge("RGBA", (*rgb.split(), alpha_image))
    # Nettoyage des pixels presque transparents : évite un liseré résiduel.
    result_pixels = np.asarray(result).copy()
    mask = result_pixels[:, :, 3] < 3
    result_pixels[mask, :3] = 0
    return Image.fromarray(result_pixels, mode="RGBA")


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def main() -> int:
    textures = json.loads((DATA / "textures.json").read_text(encoding="utf-8-sig"))
    records = []
    known_buttons = button_texture_ids()
    OUTPUT.mkdir(parents=True, exist_ok=True)

    for texture_id, texture in sorted(textures["textures"].items(), key=lambda item: int(item[0])):
        name = str(texture.get("name", ""))
        sprite = texture.get("sprite") or {}
        if int(texture_id) not in known_buttons or not sprite:
            continue
        directory = str(sprite.get("dir", ""))
        frames = int(sprite.get("frames", 0))
        if not directory or frames <= 0:
            continue
        for frame in range(1, frames + 1):
            source_path = SOURCE / directory / f"{frame}.png"
            if not source_path.exists():
                raise SystemExit(f"Source absente : {source_path}")
            source = Image.open(source_path)
            scale = output_scale(source.size)
            result = hd_image(source)
            output_dir = OUTPUT / directory
            output_dir.mkdir(parents=True, exist_ok=True)
            output_path = output_dir / f"{frame}.png"
            result.save(output_path, format="PNG", optimize=True)
            records.append({
                "textureId": int(texture_id),
                "name": name,
                "dir": directory,
                "frame": frame,
                "source": str(source_path.relative_to(ROOT)).replace("\\", "/"),
                "sourceSize": list(source.size),
                "output": str(output_path.relative_to(ROOT)).replace("\\", "/"),
                "outputSize": list(result.size),
                "scale": scale,
                "sha256": sha256(output_path),
            })
            print(f"{name:24} frame {frame} {source.width}x{source.height} -> "
                  f"{result.width}x{result.height}")

    MANIFEST.write_text(json.dumps({
        "generator": "tools/build_hd_buttons.py",
        "count": len(records),
        "textures": len({record["textureId"] for record in records}),
        "records": records,
    }, indent=1) + "\n", encoding="utf-8")
    print(f"{len(records)} fichiers HD, {len({r['textureId'] for r in records})} boutons.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
