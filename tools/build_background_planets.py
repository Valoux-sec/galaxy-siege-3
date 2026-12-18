#!/usr/bin/env python3
"""Génère les planètes de fond du jeu à partir d'une base commune.

Les anciennes planètes `Space_p1/p2/p3` (28/29/30) du SWF étaient des blobs
néon sans rapport entre eux. Les trois images HD sont redessinées ici avec la
même base de sphère (mêmes bandes, mêmes nuages, même éclairage) et seulement
des palettes et des variations différentes :

- Space_p1 (28) : palette bleu pétrole, anneau doré, rotation + inclinaison ;
- Space_p2 (29) : palette ambre cuivré, tache de tempête, rotation différente ;
- Space_p3 (30) : palette violet rosé, calotte polaire claire, rotation différente.

Les dimensions et les tailles logiques (`Data/textures.json`) ne changent pas :
les écrans continuent de dessiner les planètes à leur taille d'origine.

Usage :
    py -3 tools/build_background_planets.py
"""

from __future__ import annotations

import hashlib
import json
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
HD_ROOT = ROOT / "assets" / "sprites" / "hd"
MANIFEST = HD_ROOT / "manifest.json"

# Largeur, hauteur des PNG HD et réglages de chaque variante.
VARIANTS = {
    28: {
        "dir": "DefineSprite_630_Space_p1",
        "size": (728, 476),
        "sphere_ratio": 0.43,
        "yaw": 0.35,
        "pitch": 0.16,
        "roll": -0.06,
        "contrast": 1.08,
        "storm": None,
        "polar_cap": 0.0,
        "ring": True,
        "ring_flatness": 0.34,
        "ring_inner": 1.30,
        "ring_outer": 1.72,
        "palette": [
            (0.00, (0.020, 0.070, 0.135)),
            (0.30, (0.045, 0.200, 0.335)),
            (0.55, (0.090, 0.400, 0.560)),
            (0.78, (0.350, 0.710, 0.820)),
            (1.00, (0.840, 0.975, 0.990)),
        ],
        "atmo": (0.42, 0.82, 1.00),
        "spec": (0.75, 0.95, 1.00),
        "spec_strength": 0.16,
        "ring_dark": (0.62, 0.47, 0.28),
        "ring_light": (1.00, 0.92, 0.74),
    },
    29: {
        "dir": "DefineSprite_632_Space_p2",
        "size": (952, 952),
        "sphere_ratio": 0.455,
        "yaw": 2.05,
        "pitch": -0.14,
        "roll": 0.10,
        "contrast": 1.10,
        "storm": {"axis": (0.15, 0.12, 0.98), "radius": 0.38, "strength": 0.55},
        "polar_cap": 0.0,
        "ring": False,
        "palette": [
            (0.00, (0.140, 0.050, 0.040)),
            (0.30, (0.330, 0.120, 0.065)),
            (0.55, (0.610, 0.270, 0.115)),
            (0.78, (0.860, 0.520, 0.255)),
            (1.00, (1.000, 0.880, 0.660)),
        ],
        "atmo": (1.00, 0.66, 0.40),
        "spec": (1.00, 0.90, 0.72),
        "spec_strength": 0.14,
    },
    30: {
        "dir": "DefineSprite_634_Space_p3",
        "size": (976, 952),
        "sphere_ratio": 0.455,
        "yaw": -1.45,
        "pitch": 0.22,
        "roll": -0.08,
        "contrast": 1.06,
        "storm": None,
        "polar_cap": 0.55,
        "ring": False,
        "palette": [
            (0.00, (0.070, 0.035, 0.140)),
            (0.30, (0.165, 0.085, 0.300)),
            (0.55, (0.340, 0.195, 0.530)),
            (0.78, (0.640, 0.430, 0.840)),
            (1.00, (0.930, 0.840, 1.000)),
        ],
        "atmo": (0.68, 0.52, 1.00),
        "spec": (0.88, 0.80, 1.00),
        "spec_strength": 0.15,
    },
}


def smoothstep(edge0: float, edge1: float, value: np.ndarray) -> np.ndarray:
    span = edge1 - edge0
    if span == 0.0:
        return (value >= edge1).astype(np.float32)
    t = np.clip((value - edge0) / span, 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


class Noise3D:
    """Bruit de valeur 3D lissé, déterministe, sur une grille bornée."""

    def __init__(self, seed: int, size: int = 64) -> None:
        rng = np.random.default_rng(seed)
        self.size = size
        self.grid = rng.random((size, size, size), dtype=np.float32)

    def sample(self, x: np.ndarray, y: np.ndarray, z: np.ndarray) -> np.ndarray:
        n = self.size
        xi = np.floor(x).astype(np.int32)
        yi = np.floor(y).astype(np.int32)
        zi = np.floor(z).astype(np.int32)
        fx = (x - xi).astype(np.float32)
        fy = (y - yi).astype(np.float32)
        fz = (z - zi).astype(np.float32)
        fx = fx * fx * (3.0 - 2.0 * fx)
        fy = fy * fy * (3.0 - 2.0 * fy)
        fz = fz * fz * (3.0 - 2.0 * fz)
        x0 = np.mod(xi, n)
        y0 = np.mod(yi, n)
        z0 = np.mod(zi, n)
        x1 = np.mod(xi + 1, n)
        y1 = np.mod(yi + 1, n)
        z1 = np.mod(zi + 1, n)
        grid = self.grid
        c000 = grid[x0, y0, z0]
        c100 = grid[x1, y0, z0]
        c010 = grid[x0, y1, z0]
        c110 = grid[x1, y1, z0]
        c001 = grid[x0, y0, z1]
        c101 = grid[x1, y0, z1]
        c011 = grid[x0, y1, z1]
        c111 = grid[x1, y1, z1]
        c00 = c000 + (c100 - c000) * fx
        c10 = c010 + (c110 - c010) * fx
        c01 = c001 + (c101 - c001) * fx
        c11 = c011 + (c111 - c011) * fx
        c0 = c00 + (c10 - c00) * fy
        c1 = c01 + (c11 - c01) * fy
        return c0 + (c1 - c0) * fz


def fbm(noise: Noise3D, x: np.ndarray, y: np.ndarray, z: np.ndarray,
        frequency: float, octaves: int) -> np.ndarray:
    total = np.zeros_like(x, dtype=np.float32)
    amplitude = 1.0
    norm = 0.0
    freq = frequency
    for octave in range(octaves):
        total += amplitude * noise.sample(
            x * freq + 17.3 * octave,
            y * freq + 5.9 * octave,
            z * freq + 11.1 * octave)
        norm += amplitude
        amplitude *= 0.5
        freq *= 2.03
    return total / norm


def rotate_point(x: np.ndarray, y: np.ndarray, z: np.ndarray,
                 yaw: float, pitch: float, roll: float):
    cy, sy = np.cos(yaw), np.sin(yaw)
    x1 = x * cy + z * sy
    z1 = -x * sy + z * cy
    cp, sp = np.cos(pitch), np.sin(pitch)
    y1 = y * cp - z1 * sp
    z2 = y * sp + z1 * cp
    cr, sr = np.cos(roll), np.sin(roll)
    x2 = x1 * cr - y1 * sr
    y2 = x1 * sr + y1 * cr
    return x2.astype(np.float32), y2.astype(np.float32), z2.astype(np.float32)


def ramp(t: np.ndarray, palette: list) -> np.ndarray:
    stops = np.array([entry[0] for entry in palette], dtype=np.float32)
    colors = np.array([entry[1] for entry in palette], dtype=np.float32)
    flat = np.clip(t, 0.0, 1.0).ravel()
    out = np.empty(flat.shape + (3,), dtype=np.float32)
    for channel in range(3):
        out[:, channel] = np.interp(flat, stops, colors[:, channel])
    return out.reshape(t.shape + (3,))


def over(dst: np.ndarray, src_rgb: np.ndarray, src_a: np.ndarray) -> np.ndarray:
    """Compose une couche RGBA (couleurs droites) au-dessus de dst (RGBA)."""
    dst_a = dst[:, :, 3:4]
    src_a = src_a[:, :, None]
    out_a = src_a + dst_a * (1.0 - src_a)
    safe_a = np.maximum(out_a, 1e-6)
    out_rgb = (src_rgb * src_a + dst[:, :, :3] * dst_a * (1.0 - src_a)) / safe_a
    result = dst.copy()
    result[:, :, :3] = np.where(out_a > 1e-6, out_rgb, 0.0)
    result[:, :, 3:4] = out_a
    return result


def render_planet(spec: dict, seed: int = 20261218) -> Image.Image:
    width, height = spec["size"]
    noise = Noise3D(seed)
    yy, xx = np.mgrid[0:height, 0:width].astype(np.float32)
    cx = width * 0.5
    cy = height * 0.5
    radius = min(width, height) * spec["sphere_ratio"]
    dx = (xx - cx) / radius
    dy = (yy - cy) / radius
    r = np.sqrt(dx * dx + dy * dy)

    # Normale de la sphère (repère écran, y vers le bas).
    nx = dx
    ny = -dy
    nz = np.sqrt(np.clip(1.0 - r * r, 0.0, 1.0))

    # Point tourné dans le repère local de la planète : la même base tourne
    # simplement d'une variante à l'autre.
    lx, ly, lz = rotate_point(nx, ny, nz, spec["yaw"], spec["pitch"], spec["roll"])
    lat = np.arcsin(np.clip(ly, -1.0, 1.0))

    warp = fbm(noise, lx, ly, lz, 1.85, 3) - 0.5
    band_phase = lat * 5.2 + warp * 2.5
    band_a = 0.5 + 0.5 * np.sin(band_phase * 2.0 + 0.3)
    band_b = 0.5 + 0.5 * np.sin(band_phase * 4.9 + 1.3 + warp * 2.4)
    swirl = fbm(noise, lx, ly, lz, 3.4, 4)
    wisp = fbm(noise, lx + 11.0, ly + 5.0, lz + 7.0, 7.5, 3)
    level = 0.36 * band_a + 0.22 * band_b + 0.26 * swirl + 0.16 * wisp
    level = smoothstep(0.16, 0.84, level) * 0.72 + level * 0.28
    level = (level - 0.5) * spec["contrast"] + 0.50

    # Variation éventuelle : tache de tempête ovale (même base, recoloriée).
    storm = spec.get("storm")
    if storm is not None:
        ax, ay, az = storm["axis"]
        cosang = np.clip(lx * ax + ly * ay + lz * az, -1.0, 1.0)
        theta = np.arccos(cosang)
        blob = np.exp(-((theta / float(storm["radius"])) ** 2))
        collar = np.exp(-(((theta - float(storm["radius"]) * 1.75)
                           / (float(storm["radius"]) * 0.45)) ** 2))
        level += float(storm["strength"]) * blob - 0.22 * collar
    cap = float(spec.get("polar_cap", 0.0))
    if cap > 0.0:
        polar = smoothstep(1.12, 1.48, np.abs(lat) + (wisp - 0.5) * 0.45)
        level += cap * polar

    surface = ramp(level, spec["palette"])

    # Éclairage : lumière haut-gauche, terminateur doux, léger rebond.
    light = np.array([-0.50, 0.60, 0.62], dtype=np.float32)
    light /= np.linalg.norm(light)
    diffuse = nx * light[0] + ny * light[1] + nz * light[2]
    wrap = np.clip((diffuse + 0.32) / 1.32, 0.0, 1.0)
    day = wrap * wrap * (3.0 - 2.0 * wrap)
    shade = (0.14 + 0.96 * day) * (0.70 + 0.30 * np.sqrt(nz))
    rgb = surface * shade[:, :, None]

    # Halo atmosphérique interne et reflet spéculaire très doux.
    atmo = np.array(spec["atmo"], dtype=np.float32)
    rim = np.power(np.clip(1.0 - nz, 0.0, 1.0), 2.8)
    rim_mix = (rim * 0.55 * (0.22 + 0.78 * np.clip(diffuse * 0.5 + 0.5, 0.0, 1.0)))
    rgb = rgb * (1.0 - rim_mix[:, :, None] * 0.55) + atmo * rim_mix[:, :, None]
    specular = np.power(np.clip(diffuse, 0.0, 1.0), 16.0) * spec["spec_strength"]
    rgb += np.array(spec["spec"], dtype=np.float32) * specular[:, :, None]

    canvas = np.zeros((height, width, 4), dtype=np.float32)

    # Halo extérieur doux, dessiné sous la planète.
    halo_width = 0.095
    falloff = np.clip(1.0 - (r - 1.0) / halo_width, 0.0, 1.0)
    side = 0.28 + 0.72 * np.clip(
        (dx / np.maximum(r, 1e-4)) * light[0]
        + (-dy / np.maximum(r, 1e-4)) * light[1] * 0.7 + 0.35, 0.0, 1.0)
    halo_alpha = np.power(falloff, 2.2) * 0.42 * side * (r > 0.985)
    halo_rgb = np.broadcast_to(atmo, (height, width, 3)).copy()
    canvas = over(canvas, halo_rgb, halo_alpha.astype(np.float32))

    # Anneau : moitié arrière derrière la planète, moitié avant devant.
    if spec.get("ring", False):
        flatness = float(spec["ring_flatness"])
        qy = dy / flatness
        rr = np.sqrt(dx * dx + qy * qy)
        rin = float(spec["ring_inner"])
        rout = float(spec["ring_outer"])
        t = (rr - rin) / (rout - rin)
        edge = smoothstep(0.0, 0.07, t) * (1.0 - smoothstep(0.93, 1.0, t))
        density = (0.58 + 0.24 * np.sin(t * 17.0 + 0.8)
                   + 0.16 * np.sin(t * 39.0 + 2.1))
        division = 1.0 - 0.78 * np.clip(1.0 - np.abs(t - 0.62) / 0.07, 0.0, 1.0)
        ring_alpha = np.clip(edge * density * division * 0.86, 0.0, 1.0)
        ring_col = ramp(np.clip(t, 0.0, 1.0), [
            (0.0, spec["ring_dark"]),
            (0.55, spec["ring_light"]),
            (1.0, spec["ring_dark"]),
        ])
        ring_light = 0.66 + 0.42 * np.clip(
            -dx / np.maximum(rr, 1e-4) * 0.55 + qy * 0.55 + 0.42, 0.0, 1.0)
        ring_rgb = ring_col * ring_light[:, :, None]
        back = (qy <= 0.0) & (ring_alpha > 0.002)
        front = (qy > 0.0) & (ring_alpha > 0.002)
        canvas = over(canvas, ring_rgb, np.where(back, ring_alpha, 0.0))

    # Sphère (bord anti-aliasé).
    coverage = np.clip((1.0 - r) * radius + 0.5, 0.0, 1.0).astype(np.float32)
    canvas = over(canvas, rgb, coverage)

    if spec.get("ring", False):
        canvas = over(canvas, ring_rgb, np.where(front, ring_alpha, 0.0))

    pixels = (np.clip(canvas, 0.0, 1.0) * 255.0 + 0.5).astype(np.uint8)
    pixels[pixels[:, :, 3] < 3] = 0
    return Image.fromarray(pixels, "RGBA")


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def main() -> int:
    manifest = json.loads(MANIFEST.read_text(encoding="utf-8"))
    for key, spec in VARIANTS.items():
        image = render_planet(spec)
        target = HD_ROOT / spec["dir"] / "1.png"
        target.parent.mkdir(parents=True, exist_ok=True)
        image.save(target, optimize=True)
        digest = sha256(target)
        record = manifest["records"][f"space:{key}"][0]
        record["size"] = [image.width, image.height]
        record["sha256"] = digest
        print(f"{key:2} {target.relative_to(ROOT)} {image.width}x{image.height} {digest[:12]}")
    manifest["generator"] = (
        "tools/build_hd_enemy_assets.py + tools/build_background_planets.py"
    )
    manifest["source"] = (
        "galaxy-siege-3.apk / assets/Executorandroid.swf ; "
        "planètes de fond redessinées localement"
    )
    manifest["note"] = (
        "Corps 33/36/38 : upscale 8x de l'art HD du dépôt. Pièces, membres et "
        "Pic_mapStar : ré-export vectoriel FFDec à 8x. Planètes de fond "
        "Space_p1/p2/p3 : même base redessinée en 3 palettes et variations "
        "(tools/build_background_planets.py, images 4x/8x). Les images HD se "
        "dessinent à la taille logique de la frame d'origine."
    )
    MANIFEST.write_text(json.dumps(manifest, indent=1, ensure_ascii=False) + "\n",
                        encoding="utf-8")
    print(f"Manifeste : {MANIFEST.relative_to(ROOT)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
