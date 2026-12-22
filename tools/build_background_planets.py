#!/usr/bin/env python3
"""Fabrique les planètes de fond HD du jeu à partir d'images générées par IA.

Entrées : trois images originales (1024 x 1024 ou 1248 x 832, planète sur fond
noir pur) dans `docs/art-sources/` :

- `space_p1.jpg` : planète bleu pétrole à anneau doré, cadrée large ;
- `space_p2.jpg` : géante gazeuse ambre cuivré à tempête ;
- `space_p3.jpg` : géante violette et rosée à calotte polaire claire.

Sorties : `assets/sprites/hd/DefineSprite_630_Space_p1/1.png` (728 x 476),
`DefineSprite_632_Space_p2/1.png` (952 x 952) et
`DefineSprite_634_Space_p3/1.png` (976 x 952), plus leurs replis 1x dans
`assets/sprites/decompiled/` (182 x 119, 119 x 119, 122 x 119) obtenus par
réduction Lanczos des images HD. Les dimensions et les tailles logiques
(`Data/textures.json`) ne changent pas : les écrans continuent de dessiner les
planètes à leur taille d'origine. Met à jour les entrées `space:28`,
`space:29` et `space:30` de `assets/sprites/hd/manifest.json`.

Usage :
    python tools/build_background_planets.py [--sources <dossier>]
"""

from __future__ import annotations

import argparse
import hashlib
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
HD_ROOT = ROOT / "assets" / "sprites" / "hd"
DECOMPILED_ROOT = ROOT / "assets" / "sprites" / "decompiled"
MANIFEST = HD_ROOT / "manifest.json"

PROMPT_NOTE = (
    "Planètes de fond Space_p1 à Space_p3 régénérées par IA le 20 décembre 2026 "
    "(prompts et inspiration : docs/ART-INSPIRATION-APK.md) ; images "
    "originales, aucun pixel repris des APK. Cadrage, taille et masque alpha "
    "normalisés par tools/build_background_planets.py ; repli 1x par réduction "
    "Lanczos de l'image HD."
)

# Réglages par texture : source, cadre de découpe dans la source, taille de
# sortie et rayon du disque opaque. Le disque est centré dans la sortie.
SPHERES = {
    29: {
        "dir": "DefineSprite_632_Space_p2",
        "source": "space_p2.jpg",
        "size": (952, 952),
        "logical": (119, 119),
        "zoom": 8,
        # Boîte (gauche, haut, droite, bas) mesurée sur la source (sphère
        # x 93..929, y 89..934), rentrée de 2 à 3 px pour que le bord opaque
        # ne contienne aucun pixel du fond noir.
        "crop": (96, 92, 927, 932),
        "diameter": 900,
    },
    30: {
        "dir": "DefineSprite_634_Space_p3",
        "source": "space_p3.jpg",
        "size": (976, 952),
        "logical": (122, 119),
        "zoom": 8,
        # Sphère mesurée x 104..918, y 86..936, rentrée de 2 à 3 px.
        "crop": (107, 89, 916, 934),
        "diameter": 900,
    },
}

RINGED = {
    28: {
        "dir": "DefineSprite_630_Space_p1",
        "source": "space_p1.jpg",
        "size": (728, 476),
        "logical": (182, 119),
        "zoom": 4,
        # Sphère de la planète mesurée sur la source 1248 x 832 : centre et
        # demi-axes. Le reste de l'image (anneau + halo) passe par un masque
        # de luminance pour garder un anneau net et un halo doux.
        "center": (621.0, 420.0),
        "radii": (290.0, 307.0),
        "margin": (10, 8),
        "alpha_low": 9.0,
        "alpha_high": 52.0,
    },
}

SUPERSAMPLE = 8
BLEED_PX = 6


def smoothstep(edge0: float, edge1: float, value: np.ndarray) -> np.ndarray:
    span = edge1 - edge0
    if span == 0.0:
        return (value >= edge1).astype(np.float32)
    t = np.clip((value - edge0) / span, 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def circle_mask(diameter: int, radius: float) -> np.ndarray:
    """Masque alpha circulaire adouci, disque de rayon donné au centre."""
    n = diameter * SUPERSAMPLE
    coords = (np.arange(n, dtype=np.float32) + 0.5) / SUPERSAMPLE
    dx = coords[None, :] - diameter / 2.0
    dy = coords[:, None] - diameter / 2.0
    inside = (dx * dx + dy * dy) <= radius * radius
    alpha = inside.reshape(diameter, SUPERSAMPLE, diameter, SUPERSAMPLE).mean(axis=(1, 3))
    return (alpha * 255.0 + 0.5).astype(np.uint8)


def bleed_rgb(rgb: np.ndarray, alpha: np.ndarray, passes: int = BLEED_PX) -> np.ndarray:
    """Prolonge les couleurs des pixels pleins vers les pixels transparents."""
    out = rgb.astype(np.float32).copy()
    solid = alpha > 8
    filled = solid.copy()
    for _ in range(passes):
        acc = np.zeros_like(out)
        count = np.zeros(solid.shape, dtype=np.float32)
        for dy, dx in ((-1, 0), (1, 0), (0, -1), (0, 1)):
            shifted_f = np.roll(filled, (dy, dx), axis=(0, 1))
            shifted_c = np.roll(out, (dy, dx), axis=(0, 1))
            acc += shifted_c * shifted_f[..., None]
            count += shifted_f
        grow = (~filled) & (count > 0)
        out[grow] = acc[grow] / count[grow, None]
        filled |= grow
    return np.clip(out, 0, 255).astype(np.uint8)


def build_sphere(source_path: Path, spec: dict) -> Image.Image:
    crop = Image.open(source_path).convert("RGB").crop(tuple(spec["crop"]))
    diameter = int(spec["diameter"])
    crop = crop.resize((diameter, diameter), Image.Resampling.LANCZOS)
    rgb = np.array(crop)
    # Le disque reste 2 px en retrait du bord du carré : les couleurs
    # prolongées par `bleed_rgb` remplissent cette marge, sans liseré noir.
    alpha = circle_mask(diameter, diameter / 2.0 - 2.0)
    rgb = bleed_rgb(rgb, alpha)
    sphere = Image.fromarray(np.dstack([rgb, alpha]), "RGBA")
    width, height = spec["size"]
    canvas = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    canvas.alpha_composite(sphere, ((width - diameter) // 2, (height - diameter) // 2))
    return canvas


def build_ringed(source_path: Path, spec: dict) -> Image.Image:
    rgb = np.asarray(Image.open(source_path).convert("RGB")).astype(np.float32)
    lum = rgb.max(axis=2)
    height, width = lum.shape
    yy, xx = np.mgrid[0:height, 0:width].astype(np.float32)
    cx, cy = spec["center"]
    rx, ry = spec["radii"]
    distance = np.sqrt(((xx - cx) / rx) ** 2 + ((yy - cy) / ry) ** 2)
    # Bord du disque adouci sur environ un pixel source.
    planet_alpha = np.clip((1.0 - distance) * min(rx, ry) + 0.5, 0.0, 1.0)
    # L'anneau et son halo sont détourés par la luminance du fond noir.
    ring_alpha = smoothstep(float(spec["alpha_low"]), float(spec["alpha_high"]), lum)
    alpha = np.maximum(planet_alpha, ring_alpha)
    alpha_u8 = (alpha * 255.0 + 0.5).astype(np.uint8)
    out_rgb = bleed_rgb(np.clip(rgb, 0, 255).astype(np.uint8), alpha_u8)
    rgba = np.dstack([out_rgb, alpha_u8])
    ys, xs = np.where(alpha > 0.015)
    cropped = Image.fromarray(rgba, "RGBA").crop(
        (int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1))
    target_w, target_h = spec["size"]
    margin_x, margin_y = spec["margin"]
    scale = min((target_w - margin_x * 2) / cropped.width,
                (target_h - margin_y * 2) / cropped.height)
    new_size = (max(1, roundi(cropped.width * scale)),
                max(1, roundi(cropped.height * scale)))
    resized = cropped.resize(new_size, Image.Resampling.LANCZOS)
    canvas = Image.new("RGBA", (target_w, target_h), (0, 0, 0, 0))
    canvas.alpha_composite(resized, ((target_w - new_size[0]) // 2,
                                     (target_h - new_size[1]) // 2))
    return canvas


def roundi(value: float) -> int:
    return int(value + 0.5) if value >= 0 else -int(-value + 0.5)


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def write_targets(image: Image.Image, spec: dict) -> Path:
    """Écrit l'image HD et son repli 1x (réduction Lanczos)."""
    target = HD_ROOT / spec["dir"] / "1.png"
    target.parent.mkdir(parents=True, exist_ok=True)
    image.save(target, optimize=True)
    logical = spec["logical"]
    with Image.open(target) as hd:
        fallback = hd.convert("RGBA").resize(logical, Image.Resampling.LANCZOS)
    fallback_target = DECOMPILED_ROOT / spec["dir"] / "1.png"
    fallback_target.parent.mkdir(parents=True, exist_ok=True)
    fallback.save(fallback_target, optimize=True)
    return target


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--sources", default=str(ROOT / "docs" / "art-sources"),
                        help="dossier des images space_p1.jpg à space_p3.jpg")
    args = parser.parse_args()
    source_dir = Path(args.sources)
    manifest = json.loads(MANIFEST.read_text(encoding="utf-8"))
    records = manifest["records"]
    for key, spec in RINGED.items():
        source = source_dir / spec["source"]
        if not source.is_file():
            raise SystemExit(f"source absente : {source}")
        image = build_ringed(source, spec)
        target = write_targets(image, spec)
        record = records[f"space:{key}"][0]
        record["size"] = [image.width, image.height]
        record["sha256"] = sha256(target)
        record["source"] = "ia"
        record["note"] = PROMPT_NOTE
        print(f"{key:2} {target.relative_to(ROOT)} {image.width}x{image.height} {record['sha256'][:12]}")
    for key, spec in SPHERES.items():
        source = source_dir / spec["source"]
        if not source.is_file():
            raise SystemExit(f"source absente : {source}")
        image = build_sphere(source, spec)
        target = write_targets(image, spec)
        record = records[f"space:{key}"][0]
        record["size"] = [image.width, image.height]
        record["sha256"] = sha256(target)
        record["source"] = "ia"
        record["note"] = PROMPT_NOTE
        print(f"{key:2} {target.relative_to(ROOT)} {image.width}x{image.height} {record['sha256'][:12]}")
    manifest["generator"] = "tools/build_hd_enemy_assets.py + tools/build_background_planets.py"
    manifest["source"] = (
        "galaxy-siege-3.apk / assets/Executorandroid.swf ; "
        "planètes de fond régénérées par IA (docs/art-sources)"
    )
    manifest["note"] = (
        "Corps 33/36/38 : upscale 8x de l'art HD du dépôt. Pièces et membres : "
        "ré-export vectoriel FFDec à 8x. Planètes de fond Space_p1/p2/p3 : "
        "images originales générées par IA le 20 décembre 2026 (inspiration "
        "Space Arena, voir docs/ART-INSPIRATION-APK.md), détourées et "
        "normalisées par tools/build_background_planets.py (images 4x/8x, "
        "repli 1x dans decompiled/ par réduction Lanczos). "
        "Pic_mapStar : planètes régénérées par IA, cadrage normalisé "
        "(tools/build_ai_assets.py, docs/ART-INSPIRATION-APK.md). Les images HD "
        "se dessinent à la taille logique de la frame d'origine."
    )
    MANIFEST.write_text(json.dumps(manifest, indent=1, ensure_ascii=False) + "\n",
                        encoding="utf-8")
    print(f"Manifeste : {MANIFEST.relative_to(ROOT)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
