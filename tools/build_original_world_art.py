#!/usr/bin/env python3
"""Génère les tuiles de terrain et les décors spatiaux originaux (Phase 5).

Aucun pixel n'est repris des APK : chaque image est calculée par ce script
(masques d'autotile analytiques, motifs périodiques, étoiles à enroulement).
Les sorties gardent les noms, les dimensions et la grille logique attendus
par le jeu :

- `Tiles_s1..s4` : atlas 8 x 2 de seize variantes d'autotile (tuile de 64 px
  logiques, empreinte 50 px + débord). Les fichiers HD (zoom 4) et décompilés
  (zoom 1) sont rognés exactement sur les dimensions des fichiers d'origine pour
  que `GameView.TERRAIN_ATLAS_CROPS` reste valable. Les variantes gardent les
  coins ouverts (3, 6, 9, 12), les lobes (7, 11, 13, 14) et les bords ondulés
  (1, 2, 4, 8) vérifiés par `--verify-game`.
- `Space_StarB_pic` (texture 25) : champ d'étoiles sur fond bleu pur (0, 0, 255),
  la teinte des scènes ne touche que le fond bleu et laisse les étoiles blanches.
- `Space_StarF_pic` (texture 27) : frondaisons nébuleuses bleues sans couture,
  générées par somme de sinus périodiques (raccord gauche/droite et haut/bas).

Usage :
    python tools/build_original_world_art.py [--only tiles|space|all]
"""
from __future__ import annotations

import argparse
import hashlib
import json
import math
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
SPRITES = ROOT / "assets" / "sprites"

# Rognage FFDec d'origine de chaque atlas (décalage logique de la grille 8 x 2),
# identique à `GameView.TERRAIN_ATLAS_CROPS`. Les dimensions cibles sont celles
# des fichiers remplacés : la grille reste calée sur les cases de 50 px.
TILESETS = {
    "Tiles_s1": {
        "dir": "DefineSprite_655_Tiles_s1",
        "theme": "circuit",
        "crop": (5.5, 0.0),
        "decompiled": (509, 128),
        "hd": (2033, 509),
        "seed": 4101,
    },
    "Tiles_s2": {
        "dir": "DefineSprite_684_Tiles_s2",
        "theme": "plates",
        "crop": (6.0, 1.0),
        "decompiled": (500, 130),
        "hd": (2000, 517),
        "seed": 4202,
    },
    "Tiles_s3": {
        "dir": "DefineSprite_706_Tiles_s3",
        "theme": "ribs",
        "crop": (5.5, -2.5),
        "decompiled": (503, 131),
        "hd": (2012, 523),
        "seed": 4303,
    },
    "Tiles_s4": {
        "dir": "DefineSprite_724_Tiles_s4",
        "theme": "cells",
        "crop": (4.95, 5.3),
        "decompiled": (503, 118),
        "hd": (2010, 469),
        "seed": 4404,
    },
}
ATLAS_COLUMNS = 8
FRAME_LOGICAL = 64.0
HD_ZOOM = 4


# ---------------------------------------------------------------------------
# Masques d'autotile (16 variantes, bits : droite=1, haut=2, gauche=4, bas=8)
# ---------------------------------------------------------------------------

def _rounded_rect(x: np.ndarray, y: np.ndarray) -> np.ndarray:
    """Tuile de base [7, 57] aux coins arrondis (rayon 8 px logiques)."""
    radius = 8.0
    dx = np.maximum(np.maximum(7.0 + radius - x, x - (57.0 - radius)), 0.0)
    dy = np.maximum(np.maximum(7.0 + radius - y, y - (57.0 - radius)), 0.0)
    return dx * dx + dy * dy <= radius * radius


def _ellipse(x: np.ndarray, y: np.ndarray, cx: float, cy: float,
             rx: float, ry: float) -> np.ndarray:
    return ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1.0


def tile_mask(x: np.ndarray, y: np.ndarray, code: int) -> np.ndarray:
    """Masque booléen d'une variante d'autotile en coordonnées logiques 0..64."""
    base = _rounded_rect(x, y)
    if code in (0, 15):
        return base
    if code == 5:  # gauche + droite ouverts : bande verticale ondulée
        wave = np.cos(np.clip((y - 32.0) / 25.0, -1.0, 1.0) * math.pi / 2.0)
        return base & (np.abs(x - 32.0) <= 14.0 + 5.0 * wave)
    if code == 10:  # haut + bas ouverts : bande horizontale ondulée
        wave = np.cos(np.clip((x - 32.0) / 25.0, -1.0, 1.0) * math.pi / 2.0)
        return base & (np.abs(y - 32.0) <= 14.0 + 5.0 * wave)
    if code == 7:  # bas seul fermé : monticule
        return base & (y >= 24.0 + 26.0 * ((x - 32.0) / 25.0) ** 2)
    if code == 11:  # gauche seul fermé : lobe gauche
        return base & (x <= 38.0 - 18.0 * ((y - 32.0) / 25.0) ** 2)
    if code == 13:  # haut seul fermé : lobe haut
        return base & (y <= 38.0 - 18.0 * ((x - 32.0) / 25.0) ** 2)
    if code == 14:  # droite seul fermé : lobe droit
        return base & (x >= 26.0 + 24.0 * ((y - 32.0) / 25.0) ** 2)
    # Côtés ouverts : bosses en ellipse sur chaque côté ouvert.
    shape = base.copy()
    if code & 1:
        shape |= _ellipse(x, y, 57.0, 32.0, 5.5, 19.0)
    if code & 2:
        shape |= _ellipse(x, y, 32.0, 7.0, 19.0, 5.5)
    if code & 4:
        shape |= _ellipse(x, y, 7.0, 32.0, 5.5, 19.0)
    if code & 8:
        shape |= _ellipse(x, y, 32.0, 57.0, 19.0, 5.5)
    return shape


# ---------------------------------------------------------------------------
# Motifs périodiques (coordonnées globales de la feuille logique, période 64)
# ---------------------------------------------------------------------------

def _frac(value: np.ndarray) -> np.ndarray:
    return value - np.floor(value)


def _pattern(theme: str, gx: np.ndarray, gy: np.ndarray,
             variant: bool) -> np.ndarray:
    """Couleur RGB (float 0..255) d'un motif périodique de 64 px logiques."""
    u = gx / 64.0
    v = gy / 64.0
    two_pi = 2.0 * math.pi
    if theme == "circuit":
        # Grille de circuits imprimés : pistes claires, noeuds lumineux.
        gu = _frac(u * 8.0 + 0.5) - 0.5
        gv = _frac(v * 8.0 + 0.5) - 0.5
        grid = np.exp(-(gu / 0.07) ** 2) + np.exp(-(gv / 0.07) ** 2)
        node = np.exp(-((gu / 0.22) ** 2 + (gv / 0.22) ** 2))
        diag = np.exp(-((_frac(u * 2.0 + v * 2.0) - 0.5) / 0.09) ** 2)
        relief = 16.0 * np.sin(two_pi * (2.0 * u - 3.0 * v))
        luma = 86.0 + relief + 52.0 * grid + 78.0 * node + 34.0 * diag
        if variant:
            luma += 14.0
        luma = np.clip(luma, 40.0, 238.0)
        rgb = np.dstack([luma * 0.88, luma * 0.98, luma * 1.06])
    elif theme == "plates":
        # Blindage : plaques carrées à chanfrein clair et rivets.
        pu = u * 2.0 + (0.5 if variant else 0.0)
        pv = v * 2.0
        cell_x = np.floor(pu)
        cell_y = np.floor(pv)
        fx = _frac(pu) - 0.5
        fy = _frac(pv) - 0.5
        edge = np.maximum(np.abs(fx), np.abs(fy))
        bevel = np.exp(-((edge - 0.41) / 0.045) ** 2)
        inner = np.exp(-((edge - 0.30) / 0.10) ** 2)
        rivet = np.zeros_like(u)
        for ox in (-0.34, 0.34):
            for oy in (-0.34, 0.34):
                rivet = np.maximum(
                    rivet, np.exp(-(((fx - ox) / 0.055) ** 2
                                    + ((fy - oy) / 0.055) ** 2)))
        tone = 0.86 + 0.14 * np.sin(two_pi * (cell_x * 0.5 + cell_y * 0.25))
        luma = (92.0 + 18.0 * (tone - 0.86) / 0.14) * tone \
            + 26.0 * inner + 86.0 * bevel + 96.0 * rivet
        luma = np.clip(luma, 38.0, 238.0)
        rgb = np.dstack([luma * 1.05, luma * 0.95, luma * 0.84])
    elif theme == "ribs":
        # Nervures ondulées : rubans clairs et sillons sombres.
        wave_a = np.sin(two_pi * (2.0 * u + 0.32 * np.sin(two_pi * 2.0 * v)))
        wave_b = np.sin(two_pi * (1.0 * v - 0.25 * np.sin(two_pi * 2.0 * u)))
        fine = np.sin(two_pi * (4.0 * u + 3.0 * v))
        luma = 112.0 + 52.0 * wave_a + 34.0 * wave_b + 14.0 * fine
        if variant:
            luma = 112.0 - 52.0 * wave_a * 0.6 + 34.0 * wave_b + 14.0 * fine
        luma = np.clip(luma, 38.0, 238.0)
        rgb = np.dstack([luma * 0.86, luma * 1.03, luma * 0.96])
    else:  # cells
        # Alvéoles : joints lumineux, coeur clair et tons alternés.
        row = np.floor(v * 8.0)
        fx = _frac(u * 8.0 + 0.5 * (row - 2.0 * np.floor(row / 2.0))) - 0.5
        fy = _frac(v * 8.0) - 0.5
        dist = np.abs(fx) + np.abs(fy) + 0.42 * np.abs(fx * fy)
        seam = np.exp(-((dist - 0.46) / 0.05) ** 2)
        core = np.exp(-((dist / 0.16) ** 2))
        tone = 0.88 + 0.12 * np.sin(two_pi * (2.0 * u + 3.0 * v))
        luma = 88.0 + 20.0 * tone + 82.0 * seam + 78.0 * core
        if variant:
            luma += 12.0 * np.exp(-(dist / 0.30) ** 2)
        luma = np.clip(luma, 38.0, 238.0)
        rgb = np.dstack([luma * 0.96, luma * 0.86, luma * 1.08])
    return np.clip(rgb, 0.0, 255.0)


def _render_frame(theme: str, frame: int, size: int, supersample: int,
                  seed: int) -> Image.Image:
    """Rend une variante d'autotile à `size` px (64 px logiques)."""
    n = size * supersample
    coords = (np.arange(n, dtype=np.float32) + 0.5) * (FRAME_LOGICAL / n)
    # Léger décalage déterministe par graine, commun à toutes les variantes.
    coords = coords + ((seed % 17) - 8) * 0.01
    grid_x, grid_y = np.meshgrid(coords, coords)
    column = frame % ATLAS_COLUMNS
    row = frame // ATLAS_COLUMNS
    gx = column * FRAME_LOGICAL + grid_x
    gy = row * FRAME_LOGICAL + grid_y
    rgb = _pattern(theme, gx, gy, frame == 15)
    mask = tile_mask(grid_x, grid_y, frame).astype(np.float32)
    stack = np.dstack([rgb, mask * 255.0])
    blocks = stack.reshape(size, supersample, size, supersample, 4).mean(axis=(1, 3))
    pixels = np.clip(np.round(blocks), 0.0, 255.0).astype(np.uint8)
    pixels[pixels[..., 3] < 3] = 0
    return Image.fromarray(pixels, "RGBA")


def _compose_atlas(theme: str, crop: tuple[float, float],
                   target: tuple[int, int], zoom: int, seed: int) -> Image.Image:
    """Assemble les 16 variantes sur la feuille rognée comme l'export d'origine."""
    frame_size = int(round(FRAME_LOGICAL * zoom))
    supersample = 2 if zoom >= 2 else 4
    canvas = Image.new("RGBA", target, (0, 0, 0, 0))
    for frame in range(16):
        column = frame % ATLAS_COLUMNS
        row = frame // ATLAS_COLUMNS
        x = int(math.floor((column * FRAME_LOGICAL - crop[0]) * zoom + 0.5))
        y = int(math.floor((row * FRAME_LOGICAL - crop[1]) * zoom + 0.5))
        frame_image = _render_frame(theme, frame, frame_size, supersample, seed)
        # Les cadres ne se chevauchent pas : collage direct, PIL rogne aux bords.
        canvas.paste(frame_image, (x, y))
    return canvas


def build_tilesets() -> None:
    for name, spec in TILESETS.items():
        crop = spec["crop"]
        decompiled = _compose_atlas(spec["theme"], crop, spec["decompiled"], 1,
                                    spec["seed"])
        decompiled.save(SPRITES / "decompiled" / spec["dir"] / "1.png",
                        optimize=True)
        hd = _compose_atlas(spec["theme"], crop, spec["hd"], HD_ZOOM,
                            spec["seed"])
        hd.save(SPRITES / "hd" / spec["dir"] / "1.png", optimize=True)
        print(f"tuiles {name} : decompiled {decompiled.size}, hd {hd.size}")


# ---------------------------------------------------------------------------
# Décors spatiaux (textures 25 et 27)
# ---------------------------------------------------------------------------

STAR_B_SIZES = {"decompiled": (258, 258), "hd": (1548, 1548)}
STAR_F_SIZES = {"decompiled": (250, 246), "hd": (1745, 1721)}


def _gaussian_stamp(cx: float, cy: float, radius: float, amplitude: float,
                    width: int, height: int) -> tuple[np.ndarray, np.ndarray, np.ndarray]:
    """Tache gaussienne enroulée aux bords : indices ys, xs et valeurs."""
    extent = int(math.ceil(radius * 3.0)) + 1
    offsets = np.arange(-extent, extent + 1, dtype=np.float32)
    gx = np.exp(-(offsets[None, :] ** 2) / (2.0 * radius * radius))
    gy = np.exp(-(offsets[:, None] ** 2) / (2.0 * radius * radius))
    patch = gy * gx * amplitude
    xs = (int(cx) + offsets.astype(int)) % width
    ys = (int(cy) + offsets.astype(int)) % height
    return ys, xs, patch


def _stamp_max(target: np.ndarray, ys: np.ndarray, xs: np.ndarray,
               patch: np.ndarray, channels: int = 3, scale: float = 1.0) -> None:
    for channel in range(channels):
        plane = target[..., channel]
        plane[np.ix_(ys, xs)] = np.maximum(
            plane[np.ix_(ys, xs)], scale * patch)


def _smoothstep(edge0: float, edge1: float, value: np.ndarray) -> np.ndarray:
    t = np.clip((value - edge0) / (edge1 - edge0), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def _periodic_blur(field: np.ndarray, sigma: float) -> np.ndarray:
    height, width = field.shape
    fy = np.fft.fftfreq(height)[:, None]
    fx = np.fft.fftfreq(width)[None, :]
    kernel = np.exp(-2.0 * (math.pi * sigma) ** 2 * (fx * fx + fy * fy))
    return np.fft.ifft2(np.fft.fft2(field) * kernel).real.astype(np.float32)


def build_star_b(size: tuple[int, int], seed: int) -> Image.Image:
    """Champ d'étoiles blanc sur fond bleu pur, sans couture."""
    width, height = size
    rng = np.random.default_rng(seed)
    rgb = np.zeros((height, width, 3), dtype=np.float32)
    rgb[..., 2] = 255.0
    scale = width / 258.0
    for _ in range(100):
        cx = float(rng.uniform(0.0, width))
        cy = float(rng.uniform(0.0, height))
        radius = float(rng.uniform(0.28, 0.95) * scale)
        brightness = float(rng.uniform(0.35, 1.0))
        ys, xs, patch = _gaussian_stamp(cx, cy, radius, brightness, width, height)
        _stamp_max(rgb, ys, xs, patch, 3, 255.0)
    # Quelques étoiles à croix discrètes, toujours enroulées aux bords.
    for _ in range(5):
        cx = int(rng.integers(12, max(13, width - 12)))
        cy = int(rng.integers(12, max(13, height - 12)))
        arm = max(2, int(round(4 * scale)))
        for step in range(-arm, arm + 1):
            fade = 1.0 - abs(step) / (arm + 1.0)
            for dx, dy in ((step, 0), (0, step)):
                x = (cx + dx) % width
                y = (cy + dy) % height
                rgb[y, x] = np.maximum(rgb[y, x], 255.0 * fade * 0.85)
    rgb[0, 0] = (0.0, 0.0, 255.0)
    rgba = np.dstack([np.clip(rgb, 0.0, 255.0), np.full((height, width), 255.0)])
    return Image.fromarray(np.round(rgba).astype(np.uint8), "RGBA")


def build_star_f(size: tuple[int, int], seed: int) -> Image.Image:
    """Frondaisons bleues périodiques sur fond transparent, sans couture."""
    width, height = size
    u = (np.arange(width, dtype=np.float32) + 0.5) / width
    v = (np.arange(height, dtype=np.float32) + 0.5) / height
    uu, vv = np.meshgrid(u, v)
    rng = np.random.default_rng(seed)
    # Somme de sinus périodiques aléatoires (graine fixe) : formes organiques
    # sans symétrie de miroir. Le flou gaussien périodique (FFT) adoucit les
    # feuilles et rend le raccord des bords naturellement plus faible que
    # l'écart interne, sans retouche de bordure.
    field = np.zeros((height, width), dtype=np.float32)
    for _ in range(14):
        kx = int(rng.integers(-3, 4))
        ky = int(rng.integers(-3, 4))
        if kx == 0 and ky == 0:
            kx = 1
        amplitude = float(rng.uniform(0.35, 1.0))
        phase = float(rng.uniform(0.0, 2.0 * math.pi))
        field += amplitude * np.sin(
            2.0 * math.pi * (kx * uu + ky * vv) + phase)
    field -= field.mean()
    field /= max(float(field.std()), 1e-6)
    sigma = 1.15 * max(1.0, width / 250.0)
    field = _periodic_blur(field, sigma)
    field -= field.mean()
    field /= max(float(field.std()), 1e-6)
    # Transparent dans les creux, feuilles denses sur les crêtes.
    gate = _smoothstep(-0.12, 0.50, field)
    leaf = _smoothstep(0.30, 1.40, field)
    alpha = np.clip(gate * (0.24 + 0.42 * leaf), 0.0, 0.72)
    # Nervures plus claires dans la couleur bleue (la teinte des scènes ne
    # touche que le bleu, le blanc des étoiles reste intact).
    blue = 120.0 + 135.0 * np.minimum(1.0, leaf + 0.35 * gate)
    rgb = np.zeros((height, width, 3), dtype=np.float32)
    rgb[..., 2] = np.clip(blue, 0.0, 255.0)
    # Petites étoiles blanches en fondu sans seuil dur, placées à l'écart des
    # bords pour que leur noyau fin ne crée pas de saut au raccord du pavage.
    scale = max(1.0, width / 250.0)
    for _ in range(40):
        radius = float(rng.uniform(0.35, 1.05) * scale)
        margin = 3.0 * radius + 2.0
        cx = float(rng.uniform(margin, width - margin))
        cy = float(rng.uniform(margin, height - margin))
        ys, xs, patch = _gaussian_stamp(cx, cy, radius, 1.0, width, height)
        alpha[np.ix_(ys, xs)] = np.maximum(alpha[np.ix_(ys, xs)], patch)
        _stamp_max(rgb, ys, xs, patch, 2, 255.0)
    rgba = np.dstack([rgb, alpha * 255.0])
    pixels = np.clip(np.round(rgba), 0.0, 255.0).astype(np.uint8)
    pixels[pixels[..., 3] < 3] = 0
    return Image.fromarray(pixels, "RGBA")


def build_space() -> None:
    star_b = {"decompiled": build_star_b(STAR_B_SIZES["decompiled"], 5101),
              "hd": build_star_b(STAR_B_SIZES["hd"], 5102)}
    for suffix, image in star_b.items():
        directory = "decompiled" if suffix == "decompiled" else "hd"
        target = SPRITES / directory / "DefineSprite_626_Space_StarB_pic" / "1.png"
        image.save(target, optimize=True)
        print(f"espace Space_StarB_pic {suffix} {image.size}")
    star_f = {"decompiled": build_star_f(STAR_F_SIZES["decompiled"], 5202),
              "hd": build_star_f(STAR_F_SIZES["hd"], 5202)}
    for suffix, image in star_f.items():
        directory = "decompiled" if suffix == "decompiled" else "hd"
        target = SPRITES / directory / "DefineSprite_628_Space_StarF_pic" / "1.png"
        image.save(target, optimize=True)
        print(f"espace Space_StarF_pic {suffix} {image.size}")


def _sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def update_hd_manifest() -> None:
    """Met à jour les empreintes des images remplacées dans le manifeste HD."""
    manifest_path = SPRITES / "hd" / "manifest-sprites.json"
    manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
    dirs = {spec["dir"]: key for key, spec in TILESETS.items()}
    dirs["DefineSprite_626_Space_StarB_pic"] = "25"
    dirs["DefineSprite_628_Space_StarF_pic"] = "27"
    entries = manifest.get("records", {})
    for entry_key, record in entries.items():
        if not isinstance(record, dict):
            continue
        directory = record.get("dir")
        if directory not in dirs:
            continue
        target = SPRITES / "hd" / directory / "1.png"
        if not target.is_file():
            continue
        with Image.open(target) as image:
            size = [image.width, image.height]
        record["sha256"] = _sha256(target)
        frames = record.get("frames") or []
        if frames:
            frames[0]["file"] = "1.png"
            frames[0]["size"] = size
        record.pop("smoothBorders", None)
        if entry_key == "27":
            record["seamless"] = True
        if entry_key == "25":
            record["blueScreen"] = True
    manifest["generator"] = (
        "tools/build_hd_sprites.py + tools/build_original_world_art.py")
    manifest["note"] = (
        "Ré-export vectoriel FFDec des textures encore en basse résolution. "
        "Les images se dessinent à leur taille logique (Data/textures.json). "
        "Tiles_s1..s4 (26, 31, 35, 43) et Space_StarB_pic / Space_StarF_pic "
        "(25, 27) sont des créations originales calculées par "
        "tools/build_original_world_art.py : masques d'autotile et motifs "
        "procéduraux périodiques, champ d'étoiles sur fond bleu pur, "
        "frondaisons bleues sans couture."
    )
    manifest_path.write_text(
        json.dumps(manifest, indent=1, ensure_ascii=False) + "\n",
        encoding="utf-8")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--only", choices=("tiles", "space", "all"), default="all")
    args = parser.parse_args()
    if args.only in ("tiles", "all"):
        build_tilesets()
    if args.only in ("space", "all"):
        build_space()
    update_hd_manifest()


if __name__ == "__main__":
    main()
