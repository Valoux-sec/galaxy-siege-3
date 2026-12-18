#!/usr/bin/env python3
"""Lisse les bords des quatre atlas de terrain `Tiles_s1..s4`.

Les cadres d'origine sont dessinés indépendamment les uns des autres : leurs
petites bosses ne se raccordent pas d'une case à l'autre et les variantes à
trois côtés ouverts (7, 11, 13, 14) ont un col plat. Une fois juxtaposés sur
la grille de 50 px, ces défauts forment de petits coins à 90°.

Le script reconstruit le masque alpha des 16 cadres de chaque atlas avec un
contour commun, calé sur la grille de 50 px (bord ondulé périodique, coins
arrondis, lobes des variantes 7/11/13/14 fondus dans le bord du mur). Le
débord des côtés fermés s'atténue aux coins des cases pour ne pas créer
d'encoche au ras des lobes tout en évitant les coutures entre tuiles. Le masque reste dans les limites visibles de
chaque cadre pour ne rien couper.
Les pixels d'origine sont conservés ; les zones qui deviennent opaques
reçoivent la texture périodique du cadre plein (0 ou 15) du même atlas. La
grille de jeu, la collision et l'empreinte du terrain ne changent pas.

Usage :
    py -3 tools/smooth_terrain_tiles.py
"""

from __future__ import annotations

import hashlib
import json
import re
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
HD_ROOT = ROOT / "assets" / "sprites" / "hd"
MANIFEST = HD_ROOT / "manifest-sprites.json"
ZOOM = 4
FRAME = 64
FRAME_PX = FRAME * ZOOM
CELL = 50.0
BLEED = 7.0
SUPERSAMPLE = 3

WAVE_AMPLITUDE = 5.0
WAVE_SAFETY = 0.2
LOBE_DEPTH = 38.0
EDGE_BLEED = 2.0
EDGE_MIN = 0.5
CORNER_OPEN = 13.0

GAME_VIEW = ROOT / "scripts" / "game" / "game_view.gd"
_TILESET_META = [
    (26, "DefineSprite_655_Tiles_s1", 0.0),
    (31, "DefineSprite_684_Tiles_s2", 1.3),
    (35, "DefineSprite_706_Tiles_s3", 2.6),
    (43, "DefineSprite_724_Tiles_s4", 3.9),
]


def game_view_crops() -> list[tuple[float, float]]:
    """Lit les crops dans GameView pour rester aligné sur le rendu."""
    if not GAME_VIEW.exists():
        raise SystemExit(f"Script introuvable : {GAME_VIEW}")
    text = GAME_VIEW.read_text(encoding="utf-8")
    match = re.search(
        r"const\s+TERRAIN_ATLAS_CROPS\s*:=\s*\[(.*?)\]", text, re.S)
    if match is None:
        raise SystemExit("TERRAIN_ATLAS_CROPS introuvable dans game_view.gd")
    crops = [
        (float(px), float(py))
        for px, py in re.findall(
            r"Vector2\(\s*([-0-9.]+)\s*,\s*([-0-9.]+)\s*\)",
            match.group(1))
    ]
    if len(crops) != len(_TILESET_META):
        raise SystemExit(
            f"TERRAIN_ATLAS_CROPS : {len(crops)} entrée(s), "
            f"{len(_TILESET_META)} attendue(s)")
    return crops


## (texture_id, dir, crop logique, déphasage) dans l'ordre des crops de
## GAME_VIEW.TERRAIN_ATLAS_CROPS (GameView).
TILESETS = [
    (texture_id, directory, crop, phase_offset)
    for (texture_id, directory, phase_offset), crop in zip(
        _TILESET_META, game_view_crops())
]
SIDE_PHASES = (0.4, 2.1, 3.7, 5.0)
TONGUE_VARIANTS = (7, 11, 13, 14)


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def wave(t: np.ndarray, phase: float, amplitude: float) -> np.ndarray:
    """Bosses douces, périodiques sur 50 px, nulles aux raccords de cases."""
    s = np.mod(t, CELL) / CELL
    return amplitude * np.sin(np.pi * s) ** 2 * (
        0.72 + 0.28 * np.sin(2 * np.pi * s + phase))


def lobe_shape(t: np.ndarray) -> np.ndarray:
    s = np.clip(t / CELL, 0.0, 1.0)
    return np.sin(np.pi * s) ** 2 * (0.86 + 0.14 * np.cos(2 * np.pi * s + 0.7))


def edge_bleed(t: np.ndarray) -> np.ndarray:
    """Débord des côtés fermés, atténué aux coins sans disparaître."""
    s = np.clip(t / CELL, 0.0, 1.0)
    ramp = np.sin(np.pi * s) ** 2
    inside = (t >= 0.0) & (t <= CELL)
    return np.where(inside, EDGE_MIN + (EDGE_BLEED - EDGE_MIN) * ramp, 0.0)


def corner_arc(a: np.ndarray, b: np.ndarray, radius: float) -> np.ndarray:
    da = np.maximum(radius - a, 0.0)
    db = np.maximum(radius - b, 0.0)
    return np.hypot(da, db) - radius


def variant_mask(variant: int, phases: np.ndarray,
                 margins: dict[str, float]) -> np.ndarray:
    """Couverture alpha (0..1) d'un cadre, échantillonnée en 3×3."""
    size = FRAME_PX * SUPERSAMPLE
    idx = (np.arange(size, dtype=np.float32) + 0.5) / (ZOOM * SUPERSAMPLE)
    yy, xx = np.meshgrid(idx, idx, indexing="ij")
    x = xx - BLEED
    y = yy - BLEED
    right = bool(variant & 1)
    top = bool(variant & 2)
    left = bool(variant & 4)
    bottom = bool(variant & 8)
    if variant in (0, 15):
        # Les cadres 0 et 15 sont les deux tuiles pleines du décor.
        right = top = left = bottom = False

    def amplitude(side: str) -> float:
        return max(0.0, min(WAVE_AMPLITUDE, margins[side] - WAVE_SAFETY))

    if variant in TONGUE_VARIANTS:
        if variant == 14:  # col fermé à droite
            out = np.maximum.reduce([
                (CELL - LOBE_DEPTH * lobe_shape(y)) - x, -y, y - CELL,
                x - (CELL + edge_bleed(y))])
        elif variant == 11:  # col fermé à gauche
            out = np.maximum.reduce([
                x - LOBE_DEPTH * lobe_shape(y), -y, y - CELL,
                -edge_bleed(y) - x])
        elif variant == 7:  # col fermé en bas
            out = np.maximum.reduce([
                (CELL - LOBE_DEPTH * lobe_shape(x)) - y, -x, x - CELL,
                y - (CELL + edge_bleed(x))])
        else:  # 13 : col fermé en haut
            out = np.maximum.reduce([
                y - LOBE_DEPTH * lobe_shape(x), -x, x - CELL,
                -edge_bleed(x) - y])
    else:
        wave_left = wave(y, phases[0], amplitude("left"))
        wave_top = wave(x, phases[1], amplitude("top"))
        wave_right = wave(y, phases[2], amplitude("right"))
        wave_bottom = wave(x, phases[3], amplitude("bottom"))
        bleed_y = edge_bleed(y)
        bleed_x = edge_bleed(x)
        al = (x + bleed_y) if not left else (x + wave_left)
        ar = (CELL + bleed_y - x) if not right else ((CELL - x) + wave_right)
        at = (y + bleed_x) if not top else (y + wave_top)
        ab = (CELL + bleed_x - y) if not bottom else ((CELL - y) + wave_bottom)
        out = np.maximum.reduce([-al, -ar, -at, -ab])
        if left and top:
            out = np.maximum(out, corner_arc(al, at, CORNER_OPEN))
        if top and right:
            out = np.maximum(out, corner_arc(at, ar, CORNER_OPEN))
        if right and bottom:
            out = np.maximum(out, corner_arc(ar, ab, CORNER_OPEN))
        if bottom and left:
            out = np.maximum(out, corner_arc(ab, al, CORNER_OPEN))
    coverage = (out <= 0.0).astype(np.float32)
    return coverage.reshape(
        FRAME_PX, SUPERSAMPLE, FRAME_PX, SUPERSAMPLE).mean(axis=(1, 3))


def periodic_texture(frame: np.ndarray) -> np.ndarray:
    """Texture du cadre plein, répétée modulo 50 px pour combler les ajouts."""
    cell = frame[int(BLEED * ZOOM):int((BLEED + CELL) * ZOOM),
                 int(BLEED * ZOOM):int((BLEED + CELL) * ZOOM), :3]
    span = cell.shape[0]
    ys = (np.arange(FRAME_PX) - int(BLEED * ZOOM)) % span
    xs = (np.arange(FRAME_PX) - int(BLEED * ZOOM)) % span
    return cell[np.ix_(ys, xs)]


def smooth_image(image: Image.Image, crop: tuple[float, float],
                 phase_offset: float = 0.0) -> Image.Image:
    """Retourne une copie lissée de l'atlas PNG (mêmes dimensions)."""
    rgba = np.asarray(image.convert("RGBA"))
    height, width = rgba.shape[:2]
    ox = int(round(crop[0] * ZOOM))
    oy = int(round(crop[1] * ZOOM))
    phases_base = np.array(SIDE_PHASES, dtype=np.float32) + phase_offset

    old_frames = []
    for variant in range(16):
        col = variant % 8
        row = variant // 8
        left = col * FRAME_PX - ox
        top = row * FRAME_PX - oy
        span_x0 = max(0, left)
        span_y0 = max(0, top)
        span_x1 = min(width, left + FRAME_PX)
        span_y1 = min(height, top + FRAME_PX)
        if span_x1 <= span_x0 or span_y1 <= span_y0:
            old_frames.append(None)
            continue
        full = np.zeros((FRAME_PX, FRAME_PX, 4), dtype=np.uint8)
        full[span_y0 - top:span_y1 - top, span_x0 - left:span_x1 - left] = \
            rgba[span_y0:span_y1, span_x0:span_x1]
        old_frames.append(full)

    texture_0 = periodic_texture(old_frames[0])
    texture_15 = periodic_texture(old_frames[15])
    out = rgba.copy()
    for variant in range(16):
        frame = old_frames[variant]
        if frame is None:
            continue
        col = variant % 8
        row = variant // 8
        left_px = col * FRAME_PX - ox
        top_px = row * FRAME_PX - oy
        # Limites visibles du cadre dans le PNG, en px logiques locaux 0..64.
        vis_left = max(0.0, (0 - left_px) / ZOOM)
        vis_top = max(0.0, (0 - top_px) / ZOOM)
        vis_right = min(FRAME, (width - left_px) / ZOOM)
        vis_bottom = min(FRAME, (height - top_px) / ZOOM)
        margins = {
            "left": max(0.0, BLEED - vis_left),
            "top": max(0.0, BLEED - vis_top),
            "right": max(0.0, vis_right - (BLEED + CELL)),
            "bottom": max(0.0, vis_bottom - (BLEED + CELL)),
        }
        coverage = variant_mask(variant, phases_base, margins)
        alpha = np.clip(np.round(coverage * 255.0), 0, 255).astype(np.uint8)
        alpha_old = frame[..., 3]
        # Seuil bas : un passage suivant sur un PNG déjà lissé retrouve les
        # mêmes pixels (alpha 0 -> texture, alpha > 0 -> couleur conservée).
        solid = alpha_old >= 8
        texture = texture_15 if variant == 15 else texture_0
        keep = solid & (alpha > 0)
        rgb = np.where(keep[..., None], frame[..., :3], texture)
        new_frame = np.dstack([
            np.clip(np.round(rgb), 0, 255).astype(np.uint8), alpha])
        span_x0 = max(0, left_px)
        span_y0 = max(0, top_px)
        span_x1 = min(width, left_px + FRAME_PX)
        span_y1 = min(height, top_px + FRAME_PX)
        out[span_y0:span_y1, span_x0:span_x1] = new_frame[
            span_y0 - top_px:span_y1 - top_px,
            span_x0 - left_px:span_x1 - left_px]
    return Image.fromarray(out, "RGBA")


def smooth_file(path: Path, crop: tuple[float, float],
                phase_offset: float = 0.0) -> None:
    with Image.open(path) as source:
        smoothed = smooth_image(source, crop, phase_offset)
    smoothed.save(path, optimize=True)


def main() -> int:
    data = {}
    if MANIFEST.exists():
        data = json.loads(MANIFEST.read_text(encoding="utf-8"))
    records = data.get("records", {})
    for texture_id, directory, crop, phase_offset in TILESETS:
        path = HD_ROOT / directory / "1.png"
        if not path.exists():
            raise SystemExit(f"PNG introuvable : {path}")
        before = path.stat().st_size
        smooth_file(path, crop, phase_offset)
        with Image.open(path) as image:
            size = list(image.size)
        print(f"{texture_id:3} {directory}: {size[0]}x{size[1]} "
              f"({before} -> {path.stat().st_size} o)")
        record = records.get(str(texture_id))
        if record is not None:
            record["sha256"] = sha256(path)
            record["smoothBorders"] = True
    if MANIFEST.exists():
        if "generator" in data:
            data["generator"] = ("tools/build_hd_sprites.py + "
                                 "tools/smooth_terrain_tiles.py")
        note = str(data.get("note", ""))
        addition = ("Les bords des atlas de terrain Tiles_s1..s4 sont lissés "
                    "par tools/smooth_terrain_tiles.py.")
        if addition not in note:
            data["note"] = (note + " " + addition).strip()
        MANIFEST.write_text(
            json.dumps(data, indent=1, ensure_ascii=False) + "\n",
            encoding="utf-8")
        print(f"Manifeste : {MANIFEST.relative_to(ROOT)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
