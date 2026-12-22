#!/usr/bin/env python3
"""Génère des sprites originaux procéduraux (Phase 2 du remplacement d'assets).

Aucun pixel n'est repris des APK : chaque image est calculée (champs de bruit
périodiques, formes polaires, dessin vectoriel supersample) par ce script.
Les sorties gardent les noms et les dimensions attendues par le jeu : ennemis
232x200, 472x320 et 504x456 ; nébuleuses 512, 1024 ou 4096 ; tourelles au
gabarit commun (60 px visibles, bouche ~46 px, arrière ~-14 px, pivot centré).

Sorties :
    assets/sprites/enemy_s.png, enemy_m.png, enemy_b.png
    assets/sprites/nebula2.png, nebula3.png                (512 x 512)
    assets/sprites/nebula5.png ... nebula9.png            (1024 x 1024)
    assets/sprites/Nebula Aqua-Pink.png, Nebula Blue.png,
                  Nebula Red.png                           (4096 x 4096)
    assets/sprites/riffle1.png ... riffle5.png            (1024 x 1024)
    assets/sprites/newmodelelaserniveau1hd.png             (746 x 373)
    assets/sprites/laserniveau2.png ... laserniveau5.png
    assets/sprites/laser6.png ... laser10.png
    assets/sprites/aliengun1.png ... aliengun5.png         (1024 x 1024)

Usage :
    python tools/build_original_sprites.py [--only enemies|nebulae|weapons]
"""
from __future__ import annotations

import argparse
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
SPRITES = ROOT / "assets" / "sprites"


# ---------------------------------------------------------------------------
# Utilitaires communs
# ---------------------------------------------------------------------------

def _stops_color(t: np.ndarray, stops: list[tuple[float, tuple[int, int, int]]]) -> np.ndarray:
    """Interpole une rampe de couleurs sur t (0..1) -> (h, w, 3) uint8."""
    positions = np.array([position for position, _ in stops], dtype=np.float32)
    colors = np.array([color for _, color in stops], dtype=np.float32)
    out = np.empty(t.shape + (3,), dtype=np.float32)
    for channel in range(3):
        out[..., channel] = np.interp(t, positions, colors[:, channel])
    return np.clip(out, 0, 255).astype(np.uint8)


def _downsample_rgba(rgb: np.ndarray, alpha: np.ndarray, ss: int) -> Image.Image:
    """Réduit un rendu supersample en RGBA avec alpha anti-aliasé."""
    h, w = alpha.shape
    hh, ww = h // ss, w // ss
    a = np.clip(alpha[: hh * ss, : ww * ss].reshape(hh, ss, ww, ss).mean(axis=(1, 3)), 0.0, 1.0)
    c = np.clip(rgb[: hh * ss, : ww * ss].astype(np.float32).reshape(hh, ss, ww, ss, 3).mean(axis=(1, 3)), 0, 255)
    pixels = np.round(np.dstack([c, a * 255.0])).astype(np.uint8)
    pixels[pixels[:, :, 3] < 3] = 0
    return Image.fromarray(pixels, "RGBA")


def _fit_bbox(image: Image.Image, size: tuple[int, int], bbox: tuple[int, int, int, int]) -> Image.Image:
    """Recadre le contenu sur son empreinte opaque puis le cale sur bbox.

    L'empreinte opaque reste dans la boîte cible : largeur visible, bouche,
    arrière et pivot des tourelles ne dérivent pas. Le reste de la toile
    demeure transparent (le collage ne touche pas l'extérieur de bbox).
    """
    x0, y0, x1, y1 = bbox
    alpha = np.array(image)[:, :, 3]
    ys, xs = np.where(alpha > 64)
    if len(xs) == 0:
        raise SystemExit("rendu vide")
    crop = image.crop((int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1))
    target = (x1 - x0 + 1, y1 - y0 + 1)
    if crop.size != target:
        crop = crop.resize(target, Image.Resampling.LANCZOS)
    canvas = Image.new("RGBA", size, (0, 0, 0, 0))
    canvas.paste(crop, (x0, y0))
    return canvas


# ---------------------------------------------------------------------------
# Nébuleuses seamless (champs gaussiens périodiques + étoiles)
# ---------------------------------------------------------------------------

def _periodic_field(n: int, rng: np.random.Generator, beta: float, k0: float) -> np.ndarray:
    ky = np.fft.fftfreq(n)[:, None] * n
    kx = np.fft.fftfreq(n)[None, :] * n
    k = np.sqrt(kx * kx + ky * ky)
    k[0, 0] = 1.0
    amplitude = 1.0 / (k * k + k0 * k0) ** (beta / 2.0)
    amplitude[0, 0] = 0.0
    phase = rng.uniform(0.0, 2.0 * np.pi, (n, n)).astype(np.float32)
    field = np.fft.ifft2(amplitude * np.exp(1j * phase)).real.astype(np.float32)
    field -= field.mean()
    scale = field.std()
    return field / (scale if scale > 1e-6 else 1.0)


def _add_stars(rgb: np.ndarray, rng: np.random.Generator, count: int) -> np.ndarray:
    """Ajoute des étoiles (profils gaussiens) qui bouclent aux bords."""
    h, w = rgb.shape[:2]
    out = rgb.astype(np.float32)
    for _ in range(count):
        cx = rng.uniform(0, w)
        cy = rng.uniform(0, h)
        brightness = float(rng.uniform(0.25, 1.0) ** 3)
        radius = rng.uniform(0.6, 2.2) * (w / 1024.0)
        tint = rng.choice(np.array([[1.0, 1.0, 1.0], [0.75, 0.85, 1.0], [1.0, 0.9, 0.75]], dtype=np.float32))
        extent = int(np.ceil(radius * 3.0)) + 1
        offsets = np.arange(-extent, extent + 1, dtype=np.float32)
        gx = np.exp(-(offsets[None, :] ** 2) / (2.0 * radius * radius))
        gy = np.exp(-(offsets[:, None] ** 2) / (2.0 * radius * radius))
        patch = (gy * gx)[..., None] * tint * (brightness * 255.0)
        xs = (int(cx) + offsets.astype(int)) % w
        ys = (int(cy) + offsets.astype(int)) % h
        out[np.ix_(ys, xs)] += patch
    return np.clip(out, 0, 255).astype(np.uint8)


def build_nebula(size: int, seed: int, stops) -> Image.Image:
    rng = np.random.default_rng(seed)
    base_n = min(size, 1024)
    clouds = _periodic_field(base_n, rng, 3.4, 1.7)
    detail = _periodic_field(base_n, rng, 2.3, 5.5)
    wisps = _periodic_field(base_n, rng, 2.6, 3.0)
    ridges = np.clip(1.0 - np.abs(wisps) / 1.6, 0.0, 1.0) ** 3

    combined = 0.68 * clouds + 0.32 * detail
    flat = combined.ravel()
    order = np.argsort(flat, kind="stable")
    ranks = np.empty(flat.size, dtype=np.float32)
    ranks[order] = np.linspace(0.0, 1.0, flat.size, dtype=np.float32)
    t = np.clip(0.04 + 0.86 * ranks.reshape(combined.shape) + 0.12 * ridges, 0.0, 1.0)
    rgb = _stops_color(t, stops)
    if size != base_n:
        rgb = np.array(
            Image.fromarray(rgb, "RGB").resize((size, size), Image.Resampling.LANCZOS)
        )
    count = int(380 * (size / 1024.0) ** 2)
    rgb = _add_stars(rgb, rng, count)
    return Image.fromarray(rgb, "RGB")


# Nébuleuses : nom -> (taille, rampe de couleurs). L'ordre alphabétique fixe
# la graine (7000 + 37 x rang) : le tri de `build_nebulae` garde les images.
NEBULAE = {
    "Nebula Aqua-Pink.png": (4096, [(0.0, (4, 14, 22)), (0.35, (10, 44, 58)), (0.55, (24, 100, 112)),
                                    (0.72, (80, 160, 170)), (0.88, (220, 120, 170)), (1.0, (255, 210, 235))]),
    "Nebula Blue.png": (4096, [(0.0, (2, 4, 16)), (0.35, (8, 16, 52)), (0.55, (18, 36, 110)),
                               (0.72, (44, 84, 190)), (0.88, (120, 160, 240)), (1.0, (230, 238, 255))]),
    "Nebula Red.png": (4096, [(0.0, (16, 2, 6)), (0.35, (56, 6, 12)), (0.55, (120, 14, 20)),
                              (0.72, (190, 40, 30)), (0.88, (250, 110, 60)), (1.0, (255, 230, 200))]),
    "nebula2.png": (512, [(0.0, (3, 6, 18)), (0.35, (10, 22, 58)), (0.55, (22, 52, 120)),
                          (0.72, (48, 104, 196)), (0.86, (120, 176, 236)), (1.0, (255, 224, 170))]),
    "nebula3.png": (512, [(0.0, (8, 4, 22)), (0.35, (26, 14, 58)), (0.55, (52, 32, 112)),
                          (0.72, (92, 74, 188)), (0.86, (150, 170, 240)), (1.0, (240, 236, 255))]),
    "nebula5.png": (1024, [(0.0, (4, 6, 20)), (0.35, (14, 24, 66)), (0.55, (30, 66, 150)),
                           (0.72, (64, 120, 220)), (0.88, (150, 190, 250)), (1.0, (230, 240, 255))]),
    "nebula6.png": (1024, [(0.0, (2, 14, 12)), (0.35, (8, 48, 44)), (0.55, (14, 92, 80)),
                           (0.72, (40, 160, 120)), (0.88, (140, 220, 170)), (1.0, (240, 255, 230))]),
    "nebula7.png": (1024, [(0.0, (10, 4, 22)), (0.35, (38, 14, 64)), (0.55, (82, 26, 120)),
                           (0.72, (140, 50, 170)), (0.88, (200, 110, 210)), (1.0, (250, 220, 250))]),
    "nebula8.png": (1024, [(0.0, (18, 6, 8)), (0.35, (64, 16, 18)), (0.55, (130, 36, 24)),
                           (0.72, (206, 84, 32)), (0.88, (246, 158, 80)), (1.0, (255, 236, 200))]),
    "nebula9.png": (1024, [(0.0, (2, 10, 18)), (0.35, (6, 34, 52)), (0.55, (12, 76, 104)),
                           (0.72, (30, 132, 160)), (0.88, (110, 200, 220)), (1.0, (230, 250, 255))]),
}


def build_nebulae() -> None:
    for index, name in enumerate(sorted(NEBULAE)):
        size, stops = NEBULAE[name]
        image = build_nebula(size, 7000 + index * 37, stops)
        image.save(SPRITES / name)
        print(f"nebula {name} {image.size}")


# ---------------------------------------------------------------------------
# Ennemis organiques (formes polaires, dégradés, taches lumineuses)
# ---------------------------------------------------------------------------

ENEMY_STYLE = {
    "enemy_s.png": {
        "size": (232, 200),
        "base": 0.84,
        "lobes": [(8, 0.085), (4, 0.05), (2, 0.04)],
        "spots": [
            (0.0, 0.0, 0.30, 0.34, 1.0),
            (0.56, 0.0, 0.13, 0.14, 0.85),
            (0.30, 0.46, 0.12, 0.12, 0.8), (0.30, -0.46, 0.12, 0.12, 0.8),
            (0.66, 0.42, 0.10, 0.10, 0.7), (0.66, -0.42, 0.10, 0.10, 0.7),
        ],
    },
    "enemy_m.png": {
        "size": (472, 320),
        "base": 0.80,
        "lobes": [(2, 0.10), (4, 0.11), (6, 0.05), (10, 0.025)],
        "spots": [
            (0.0, 0.0, 0.26, 0.32, 1.0),
            (0.58, 0.0, 0.10, 0.15, 0.85),
            (0.34, 0.48, 0.11, 0.13, 0.8), (0.34, -0.48, 0.11, 0.13, 0.8),
            (0.72, 0.34, 0.08, 0.10, 0.7), (0.72, -0.34, 0.08, 0.10, 0.7),
        ],
    },
    "enemy_b.png": {
        "size": (504, 456),
        "base": 0.86,
        "lobes": [(2, 0.07), (6, 0.045), (10, 0.03), (14, 0.018)],
        "bands": [(-0.58, 0.075), (-0.24, 0.07), (0.12, 0.07), (0.46, 0.075)],
        "spots": [
            (0.0, 0.0, 0.15, 0.10, 1.0),
            (0.0, -0.62, 0.10, 0.07, 0.85), (0.0, 0.62, 0.10, 0.07, 0.85),
            (0.0, -0.32, 0.09, 0.07, 0.8), (0.0, 0.32, 0.09, 0.07, 0.8),
            (0.42, -0.48, 0.08, 0.09, 0.75), (0.42, 0.48, 0.08, 0.09, 0.75),
            (0.42, -0.14, 0.07, 0.09, 0.7), (0.42, 0.14, 0.07, 0.09, 0.7),
            (0.38, -0.78, 0.07, 0.06, 0.65), (0.38, 0.78, 0.07, 0.06, 0.65),
        ],
    },
}

ENEMY_BODY = [(0.0, (228, 64, 82)), (0.42, (178, 30, 52)), (0.78, (116, 18, 34)),
              (1.0, (62, 10, 22))]
ENEMY_OUTLINE = np.array([36, 6, 14], dtype=np.float32)
ENEMY_GLOW = np.array([255, 96, 226], dtype=np.float32)
ENEMY_GLOW_CORE = np.array([255, 196, 246], dtype=np.float32)


def build_enemy(name: str, seed: int) -> Image.Image:
    spec = ENEMY_STYLE[name]
    width, height = spec["size"]
    ss = 3
    w, h = width * ss, height * ss
    rng = np.random.default_rng(seed)

    xs = (np.arange(w, dtype=np.float32) + 0.5) / ss - width / 2.0
    ys = (np.arange(h, dtype=np.float32) + 0.5) / ss - height / 2.0
    X = xs[None, :] / (width / 2.0)
    Y = ys[:, None] / (height / 2.0)
    r = np.sqrt(X * X + Y * Y)
    theta = np.arctan2(Y, X)

    boundary = np.full(r.shape, spec["base"], dtype=np.float32)
    for harmonic, amplitude in spec["lobes"]:
        boundary = boundary + amplitude * np.cos(harmonic * theta)
    # Micro-irrégularités symétriques (cos paires en theta).
    phase = rng.uniform(0, np.pi)
    boundary += 0.012 * np.cos(6 * theta + phase) * np.cos(2 * theta)
    d = np.clip(r / np.maximum(boundary, 1e-4), 0.0, 1.4)
    inside = d <= 1.0

    # Dégradé radial du corps.
    body = _stops_color(np.clip(d, 0.0, 1.0), ENEMY_BODY).astype(np.float32)
    # Reflet spéculaire haut-gauche.
    highlight = np.exp(-(((X + 0.30) ** 2 + (Y + 0.32) ** 2) / 0.16))
    body = body * (0.86 + 0.30 * highlight[..., None])
    # Mottling organique.
    mottle = 1.0 + 0.07 * np.sin(X * 9.0 + seed) * np.sin(Y * 7.0 + seed * 0.5)
    body *= mottle[..., None]
    # Segments sombres (grand alien).
    for center, thickness in spec.get("bands", ()):
        band = np.exp(-(((Y - center) / thickness) ** 2))
        body = body * (1.0 - 0.42 * band[..., None])
    # Contour sombre.
    rim = np.clip((d - 0.86) / 0.14, 0.0, 1.0) ** 1.4
    body = body * (1.0 - rim[..., None]) + ENEMY_OUTLINE * rim[..., None]

    # Taches lumineuses (symétrie gauche/droite).
    glow = np.zeros(r.shape, dtype=np.float32)
    for sx, sy, rx, ry, strength in spec["spots"]:
        for cx in ((sx,) if sx == 0.0 else (sx, -sx)):
            dist = ((X - cx) / rx) ** 2 + ((Y - sy) / ry) ** 2
            glow = np.maximum(glow, strength * np.exp(-dist * 1.15))
    glow = np.clip(glow, 0.0, 1.0)
    core = np.clip((glow - 0.72) / 0.28, 0.0, 1.0)
    glow_rgb = ENEMY_GLOW[None, None, :] * (1.0 - core[..., None]) + ENEMY_GLOW_CORE[None, None, :] * core[..., None]
    mixed = body * (1.0 - glow[..., None] * 0.85) + glow_rgb * (glow[..., None] * 0.85)

    alpha = inside.astype(np.float32)
    return _downsample_rgba(mixed, alpha, ss)


def build_enemies() -> None:
    for index, name in enumerate(sorted(ENEMY_STYLE)):
        image = build_enemy(name, 9100 + index * 53)
        image.save(SPRITES / name)
        print(f"ennemi {name} {image.size}")


# ---------------------------------------------------------------------------
# Tourelles HD (vues de dessus, orientées vers la droite)
# ---------------------------------------------------------------------------

# Tourelles : (dessin, niveau du dessin, taille, empreinte (x0, y0, x1, y1)).
# L'empreinte cible est celle de l'art d'origine : elle fixe la largeur
# visible (60 px), la bouche (~46 px) et l'arrière (~-14 px) mesurés par
# `HangarAssets._hd_turret_metrics`. Le niveau 1 du Laser est centré
# verticalement pour que le pivot reste au centre du carter (offset y nul).
TURRETS = {
    "riffle1.png": ("riffle", 1, (1024, 1024), (0, 269, 1023, 749)),
    "riffle2.png": ("riffle", 2, (1024, 1024), (0, 269, 1023, 750)),
    "riffle3.png": ("riffle", 3, (1024, 1024), (0, 257, 1023, 750)),
    "riffle4.png": ("riffle", 4, (1024, 1024), (0, 257, 1023, 750)),
    "riffle5.png": ("riffle", 5, (1024, 1024), (0, 269, 1023, 750)),
    "newmodelelaserniveau1hd.png": ("laser", 1, (746, 373), (34, 23, 732, 349)),
    "laserniveau2.png": ("laser", 2, (1440, 720), (66, 22, 1377, 659)),
    "laserniveau3.png": ("laser", 3, (1440, 720), (97, 25, 1359, 639)),
    "laserniveau4.png": ("laser", 4, (1376, 768), (65, 26, 1327, 663)),
    "laserniveau5.png": ("laser", 5, (1376, 768), (65, 49, 1327, 663)),
    "laser6.png": ("laser", 1, (1344, 756), (66, 80, 1300, 670)),
    "laser7.png": ("laser", 2, (1344, 756), (52, 81, 1303, 669)),
    "laser8.png": ("laser", 3, (1344, 756), (52, 81, 1303, 669)),
    "laser9.png": ("laser", 4, (1344, 756), (52, 81, 1303, 669)),
    "laser10.png": ("laser", 5, (1344, 756), (59, 116, 1288, 641)),
    "aliengun1.png": ("aliengun", 1, (1024, 1024), (0, 316, 1006, 707)),
    "aliengun2.png": ("aliengun", 2, (1024, 1024), (0, 316, 1023, 707)),
    "aliengun3.png": ("aliengun", 3, (1024, 1024), (0, 311, 1023, 711)),
    "aliengun4.png": ("aliengun", 4, (1024, 1024), (0, 311, 1023, 711)),
    "aliengun5.png": ("aliengun", 5, (1024, 1024), (0, 264, 1023, 759)),
}

OUTLINE = (18, 20, 26, 255)


class TurretCanvas:
    """Toile RGBA supersample avec primitives en pixels finaux."""

    SUPERSAMPLE = 2

    def __init__(self, size: tuple[int, int]):
        self.width, self.height = size
        self.image = Image.new(
            "RGBA", (self.width * self.SUPERSAMPLE, self.height * self.SUPERSAMPLE), (0, 0, 0, 0))
        self.draw = ImageDraw.Draw(self.image)
        self._glow = Image.new("RGBA", self.image.size, (0, 0, 0, 0))
        self._glow_draw = ImageDraw.Draw(self._glow)
        self._glow_blur = 10.0

    def _s(self, value: float) -> float:
        return value * self.SUPERSAMPLE

    def _stroke(self, width: float) -> int:
        return int(round(self._s(width)))

    def _box(self, box):
        x0, y0, x1, y1 = box
        return [self._s(x0), self._s(y0), self._s(x1), self._s(y1)]

    def rrect(self, box, radius, fill, outline=None, width=0):
        self.draw.rounded_rectangle(
            self._box(box), radius=self._s(radius), fill=fill,
            outline=outline, width=self._stroke(width),
        )

    def rect(self, box, fill, outline=None, width=0):
        self.draw.rectangle(self._box(box), fill=fill, outline=outline,
                            width=self._stroke(width))

    def poly(self, points, fill, outline=None, width=0):
        scaled = [(self._s(x), self._s(y)) for x, y in points]
        self.draw.polygon(scaled, fill=fill, outline=outline,
                          width=self._stroke(width))

    def ellipse(self, box, fill, outline=None, width=0):
        self.draw.ellipse(self._box(box), fill=fill, outline=outline,
                          width=self._stroke(width))

    def glow_rrect(self, box, radius, color, blur=10.0):
        self._glow_draw.rounded_rectangle(self._box(box), radius=self._s(radius), fill=color)
        self._glow_blur = blur

    def glow_ellipse(self, box, color, blur=8.0):
        self._glow_draw.ellipse(self._box(box), fill=color)
        self._glow_blur = blur

    def finish(self) -> Image.Image:
        # Un seul halo par toile : le dernier flou demandé s'applique à toute
        # la couche (comportement historique conservé à l'identique).
        if self._glow.getbbox() is not None:
            self._glow = self._glow.filter(ImageFilter.GaussianBlur(self._s(self._glow_blur)))
            self.image = Image.alpha_composite(self._glow, self.image)
        return self.image.resize((self.width, self.height), Image.Resampling.LANCZOS)


def _shade(color: tuple[int, int, int], factor: float) -> tuple[int, int, int, int]:
    return (
        int(max(0, min(255, round(color[0] * factor)))),
        int(max(0, min(255, round(color[1] * factor)))),
        int(max(0, min(255, round(color[2] * factor)))),
        255,
    )


# Réglages par niveau du Riffle : (boîtier, demi-canon, écartement), en
# fractions de la hauteur de l'empreinte.
RIFFLE_SPECS = (
    (0.50, 0.085, 0.205),
    (0.48, 0.085, 0.20),
    (0.53, 0.095, 0.215),
    (0.50, 0.095, 0.215),
    (0.52, 0.085, 0.20),
)


def draw_riffle(size, bbox, level: int) -> Image.Image:
    """Riffle 1-5 : boîtier cramoisi, double canon acier."""
    canvas = TurretCanvas(size)
    x0, y0, x1, y1 = bbox
    bw, bh = x1 - x0 + 1, y1 - y0 + 1
    cy = y0 + bh / 2.0
    crimson = (176, 26, 46)
    crimson_light = (214, 58, 86)
    magenta = (226, 74, 138)
    steel = (138, 143, 152)
    steel_light = (201, 206, 214)
    steel_dark = (92, 97, 107)
    ow = bh * 0.016

    housing_frac, barrel_ratio, gap_ratio = RIFFLE_SPECS[level - 1]
    barrel_half = bh * barrel_ratio
    gap = bh * gap_ratio
    hb = bh * 0.43
    hx1 = x0 + bw * housing_frac

    # Caisson arrière et boîtier principal.
    canvas.rrect((x0, cy - hb * 0.72, x0 + bw * 0.09, cy + hb * 0.72), bh * 0.04,
                 (86, 14, 28, 255), OUTLINE, ow)
    canvas.rrect((x0 + bw * 0.03, cy - hb, hx1, cy + hb), bh * 0.075,
                 crimson, OUTLINE, ow)
    canvas.rrect((x0 + bw * 0.075, cy - hb * 0.82, hx1 - bw * 0.035, cy + hb * 0.82),
                 bh * 0.05, crimson_light, _shade(crimson, 0.55), ow * 0.6)
    # Panneau magenta décalé à droite (signature du Riffle).
    canvas.rrect((x0 + bw * 0.20, cy - hb * 0.74, hx1 - bw * 0.055, cy + hb * 0.10),
                 bh * 0.04, magenta, _shade(crimson, 0.6), ow * 0.6)
    canvas.rrect((x0 + bw * 0.20, cy + hb * 0.16, hx1 - bw * 0.055, cy + hb * 0.74),
                 bh * 0.04, (146, 22, 40, 255), _shade(crimson, 0.6), ow * 0.6)
    # Grille d'aération.
    for slot in range(3):
        sx = x0 + bw * (0.115 + slot * 0.022)
        canvas.rrect((sx, cy - hb * 0.42, sx + bw * 0.012, cy + hb * 0.42), bh * 0.02,
                     (52, 8, 16, 255))
    # Boulons.
    for bx, by in ((0.065, -0.34), (0.065, 0.34), (housing_frac - 0.045, -0.34),
                   (housing_frac - 0.045, 0.34)):
        canvas.ellipse((x0 + bw * bx - bh * 0.028, cy + bh * by - bh * 0.028,
                        x0 + bw * bx + bh * 0.028, cy + bh * by + bh * 0.028),
                       steel_light, OUTLINE, ow * 0.4)
    # Ailettes latérales (niveaux 3+).
    if level >= 3:
        for sign in (-1.0, 1.0):
            canvas.poly([(x0 + bw * 0.14, cy + sign * hb * 0.98),
                         (x0 + bw * 0.34, cy + sign * hb * 0.98),
                         (x0 + bw * 0.30, cy + sign * hb * 1.0),
                         (x0 + bw * 0.16, cy + sign * hb * 1.0)],
                        (70, 12, 24, 255), OUTLINE, ow * 0.5)
    # Col de jonction.
    canvas.rect((hx1 - bw * 0.005, cy - bh * 0.27, x0 + bw * 0.60, cy + bh * 0.27),
                (104, 18, 34, 255), OUTLINE, ow)
    for sign in (-1.0, 1.0):
        canvas.ellipse((x0 + bw * 0.565 - bh * 0.05, cy + sign * gap - bh * 0.05,
                        x0 + bw * 0.565 + bh * 0.05, cy + sign * gap + bh * 0.05),
                       magenta, OUTLINE, ow * 0.4)
    # Double canon.
    for sign in (-1.0, 1.0):
        yc = cy + sign * gap
        canvas.rrect((x0 + bw * 0.55, yc - barrel_half, x1, yc + barrel_half),
                     barrel_half * 0.42, steel, OUTLINE, ow)
        canvas.rrect((x0 + bw * 0.57, yc - barrel_half * 0.72, x1 - bw * 0.03, yc - barrel_half * 0.18),
                     barrel_half * 0.28, steel_light)
        canvas.rrect((x0 + bw * 0.57, yc + barrel_half * 0.22, x1 - bw * 0.03, yc + barrel_half * 0.68),
                     barrel_half * 0.2, steel_dark)
        # Fourreau de bouche et évents.
        canvas.rrect((x1 - bw * 0.115, yc - barrel_half * 1.08, x1 - bw * 0.055, yc + barrel_half * 1.08),
                     barrel_half * 0.35, steel_dark, OUTLINE, ow * 0.7)
        canvas.rrect((x1 - bw * 0.03, yc - barrel_half * 0.92, x1, yc + barrel_half * 0.92),
                     barrel_half * 0.25, (58, 62, 70, 255), OUTLINE, ow * 0.8)
        for vent in range(3):
            vx = x0 + bw * (0.60 + vent * 0.017)
            canvas.rect((vx, yc - barrel_half * 0.55, vx + bw * 0.008, yc + barrel_half * 0.55),
                        (40, 43, 50, 255))
    return canvas.finish()


# Positions des anneaux d'énergie du Laser, par niveau de dessin (1 à 5).
LASER_RINGS = (
    (0.55, 0.70, 0.84),
    (0.52, 0.66, 0.80, 0.90),
    (0.50, 0.63, 0.76, 0.88),
    (0.52, 0.65, 0.78, 0.89),
    (0.50, 0.62, 0.74, 0.86),
)


def draw_laser(size, bbox, level: int) -> Image.Image:
    """Laser : tourelle acier blindée, cœur et anneaux rouge incandescent."""
    canvas = TurretCanvas(size)
    x0, y0, x1, y1 = bbox
    bw, bh = x1 - x0 + 1, y1 - y0 + 1
    cy = y0 + bh / 2.0
    steel = (111, 117, 127)
    steel_light = (156, 162, 173)
    steel_dark = (70, 75, 84)
    glow = (255, 58, 26, 255)
    glow_soft = (255, 120, 60, 220)
    ow = bh * 0.013

    # Blindage du boîtier (octogone).
    body = [
        (x0 + bw * 0.045, cy - bh * 0.30), (x0 + bw * 0.10, cy - bh * 0.48),
        (x0 + bw * 0.34, cy - bh * 0.48), (x0 + bw * 0.42, cy - bh * 0.34),
        (x0 + bw * 0.42, cy + bh * 0.34), (x0 + bw * 0.34, cy + bh * 0.48),
        (x0 + bw * 0.10, cy + bh * 0.48), (x0 + bw * 0.045, cy + bh * 0.30),
    ]
    canvas.poly(body, (86, 91, 101, 255), OUTLINE, ow)
    canvas.poly([
        (x0 + bw * 0.065, cy - bh * 0.27), (x0 + bw * 0.11, cy - bh * 0.43),
        (x0 + bw * 0.33, cy - bh * 0.43), (x0 + bw * 0.40, cy - bh * 0.31),
        (x0 + bw * 0.40, cy - bh * 0.02), (x0 + bw * 0.065, cy - bh * 0.02),
    ], steel, OUTLINE, ow * 0.5)
    canvas.poly([
        (x0 + bw * 0.065, cy + bh * 0.02), (x0 + bw * 0.40, cy + bh * 0.02),
        (x0 + bw * 0.40, cy + bh * 0.31), (x0 + bw * 0.33, cy + bh * 0.43),
        (x0 + bw * 0.11, cy + bh * 0.43), (x0 + bw * 0.065, cy + bh * 0.27),
    ], steel_dark, OUTLINE, ow * 0.5)
    # Plaques de blindage supérieures/inférieures.
    for sign in (-1.0, 1.0):
        canvas.poly([
            (x0 + bw * 0.12, cy + sign * bh * 0.30),
            (x0 + bw * 0.34, cy + sign * bh * 0.30),
            (x0 + bw * 0.38, cy + sign * bh * 0.42),
            (x0 + bw * 0.10, cy + sign * bh * 0.42),
        ], steel_light, OUTLINE, ow * 0.7)
        canvas.ellipse((x0 + bw * 0.155 - bh * 0.018, cy + sign * bh * 0.36 - bh * 0.018,
                        x0 + bw * 0.155 + bh * 0.018, cy + sign * bh * 0.36 + bh * 0.018),
                       (52, 56, 64, 255), OUTLINE, ow * 0.3)
        canvas.ellipse((x0 + bw * 0.30 - bh * 0.018, cy + sign * bh * 0.36 - bh * 0.018,
                        x0 + bw * 0.30 + bh * 0.018, cy + sign * bh * 0.36 + bh * 0.018),
                       (52, 56, 64, 255), OUTLINE, ow * 0.3)
    # Faisceaux lumineux dans le boîtier.
    canvas.glow_rrect((x0 + bw * 0.105, cy - bh * 0.055, x0 + bw * 0.385, cy + bh * 0.055),
                      bh * 0.05, glow_soft, blur=9.0)
    canvas.rrect((x0 + bw * 0.105, cy - bh * 0.06, x0 + bw * 0.385, cy + bh * 0.06),
                 bh * 0.05, glow, (150, 26, 12, 255), ow * 0.4)
    canvas.rrect((x0 + bw * 0.13, cy - bh * 0.022, x0 + bw * 0.36, cy + bh * 0.022),
                 bh * 0.02, (255, 196, 150, 255))
    # Éclats rouges sur les coins.
    for sign in (-1.0, 1.0):
        canvas.rrect((x0 + bw * 0.09, cy + sign * bh * 0.245 - bh * 0.02,
                      x0 + bw * 0.24, cy + sign * bh * 0.245 + bh * 0.02),
                     bh * 0.02, glow, (140, 22, 10, 255), ow * 0.3)
    # Canon.
    barrel_top = cy - bh * 0.24
    barrel_bot = cy + bh * 0.24
    canvas.rrect((x0 + bw * 0.385, barrel_top, x1, barrel_bot), bh * 0.06,
                 (79, 84, 94, 255), OUTLINE, ow)
    canvas.rrect((x0 + bw * 0.40, barrel_top + bh * 0.04, x1 - bw * 0.05, cy - bh * 0.02),
                 bh * 0.025, (120, 126, 137, 255))
    canvas.rrect((x0 + bw * 0.40, cy + bh * 0.06, x1 - bw * 0.05, barrel_bot - bh * 0.04),
                 bh * 0.02, (56, 60, 69, 255))
    # Anneaux d'énergie.
    ring_w = bw * 0.028
    for position in LASER_RINGS[level - 1]:
        rx = x0 + bw * position
        canvas.glow_rrect((rx - ring_w * 0.5, barrel_top - bh * 0.02,
                           rx + ring_w * 0.5, barrel_bot + bh * 0.02),
                          bh * 0.03, (255, 90, 40, 200), blur=8.0)
        canvas.rrect((rx - ring_w * 0.5, barrel_top - bh * 0.02,
                      rx + ring_w * 0.5, barrel_bot + bh * 0.02),
                     bh * 0.03, glow, (120, 20, 8, 255), ow * 0.5)
        canvas.rect((rx - ring_w * 0.18, cy - bh * 0.16, rx + ring_w * 0.18, cy + bh * 0.16),
                    (255, 198, 150, 255))
    # Bloc de bouche.
    canvas.rrect((x1 - bw * 0.085, cy - bh * 0.30, x1, cy + bh * 0.30),
                 bh * 0.06, (66, 71, 80, 255), OUTLINE, ow)
    canvas.glow_rrect((x1 - bw * 0.045, cy - bh * 0.10, x1 - bw * 0.028, cy + bh * 0.10),
                      bh * 0.01, glow_soft, blur=6.0)
    canvas.rrect((x1 - bw * 0.045, cy - bh * 0.11, x1 - bw * 0.028, cy + bh * 0.11),
                 bh * 0.01, glow, (130, 24, 10, 255), ow * 0.3)
    # Ailettes latérales (niveaux 3+).
    if level >= 3:
        for sign in (-1.0, 1.0):
            canvas.poly([
                (x0 + bw * 0.22, cy + sign * bh * 0.47),
                (x0 + bw * 0.36, cy + sign * bh * 0.47),
                (x0 + bw * 0.34, cy + sign * bh * 0.50),
                (x0 + bw * 0.24, cy + sign * bh * 0.50),
            ], (94, 99, 109, 255), OUTLINE, ow * 0.5)
    return canvas.finish()


def draw_aliengun(size, bbox, level: int) -> Image.Image:
    """ALIENGUN : carapace organique sombre, yeux rouges, canon annelé."""
    canvas = TurretCanvas(size)
    x0, y0, x1, y1 = bbox
    bw, bh = x1 - x0 + 1, y1 - y0 + 1
    cy = y0 + bh / 2.0
    shell = (64, 70, 78)
    shell_light = (96, 104, 114)
    shell_dark = (44, 48, 56)
    eye = (255, 42, 42, 255)
    eye_halo = (255, 110, 60, 210)
    ow = bh * 0.021

    # Le pivot est situé à ~23 % de la largeur ; la masse du corps est là.
    body_half = bh * 0.34
    # Pince arrière.
    canvas.rrect((x0, cy - bh * 0.14, x0 + bw * 0.07, cy + bh * 0.14), bh * 0.05,
                 (38, 42, 49, 255), OUTLINE, ow * 0.8)
    # Carapace en fuseau.
    carapace = [
        (x0 + bw * 0.045, cy - bh * 0.10),
        (x0 + bw * 0.13, cy - body_half * 0.82),
        (x0 + bw * 0.25, cy - body_half),
        (x0 + bw * 0.40, cy - body_half * 0.78),
        (x0 + bw * 0.52, cy - bh * 0.22),
        (x0 + bw * 0.52, cy + bh * 0.22),
        (x0 + bw * 0.40, cy + body_half * 0.78),
        (x0 + bw * 0.25, cy + body_half),
        (x0 + bw * 0.13, cy + body_half * 0.82),
        (x0 + bw * 0.045, cy + bh * 0.10),
    ]
    canvas.poly(carapace, shell, OUTLINE, ow)
    # Plaques dorsales.
    canvas.poly([
        (x0 + bw * 0.155, cy - body_half * 0.72), (x0 + bw * 0.26, cy - body_half * 0.86),
        (x0 + bw * 0.38, cy - body_half * 0.66), (x0 + bw * 0.46, cy - bh * 0.20),
        (x0 + bw * 0.46, cy - bh * 0.02), (x0 + bw * 0.15, cy - bh * 0.04),
    ], shell_light, _shade(shell_dark, 0.9), ow * 0.55)
    canvas.poly([
        (x0 + bw * 0.155, cy + bh * 0.04), (x0 + bw * 0.46, cy + bh * 0.02),
        (x0 + bw * 0.46, cy + bh * 0.20), (x0 + bw * 0.38, cy + body_half * 0.66),
        (x0 + bw * 0.26, cy + body_half * 0.86), (x0 + bw * 0.155, cy + body_half * 0.72),
    ], shell_dark, _shade(shell_dark, 0.7), ow * 0.55)
    # Segmentations (nervures) de la carapace.
    for seam in (0.20, 0.30, 0.40):
        canvas.rrect((x0 + bw * seam, cy - body_half * 0.92, x0 + bw * seam + bw * 0.008,
                      cy + body_half * 0.92), bh * 0.01, (28, 31, 37, 255))
    # Épines dorsales (symétriques).
    spike_fracs = [0.13, 0.22, 0.32, 0.42]
    if level >= 3:
        spike_fracs.append(0.47)
    for frac in spike_fracs:
        tip_ratio = 0.44 + (0.04 * (level - 1) if frac < 0.45 else 0.0)
        for sign in (-1.0, 1.0):
            tip = bh * tip_ratio
            base = body_half * (0.72 if frac < 0.3 else 0.62)
            canvas.poly([
                (x0 + bw * (frac - 0.03), cy + sign * base),
                (x0 + bw * (frac + 0.03), cy + sign * base),
                (x0 + bw * (frac + 0.055), cy + sign * tip),
            ], shell_light if frac < 0.3 else shell, OUTLINE, ow * 0.6)
    # Yeux rouges lumineux.
    eye_positions = [(0.27, 0.13), (0.27, -0.13)]
    if level >= 2:
        eye_positions += [(0.37, 0.16), (0.37, -0.16)]
    for fx, fy in eye_positions:
        ex = x0 + bw * fx
        ey = cy + fy * bh
        rx, ry = bw * 0.022, bh * 0.035
        canvas.glow_ellipse((ex - rx, ey - ry, ex + rx, ey + ry), eye_halo, blur=7.0)
        canvas.ellipse((ex - rx, ey - ry, ex + rx, ey + ry), eye, (110, 12, 12, 255), ow * 0.35)
        canvas.ellipse((ex - rx * 0.4, ey - ry * 0.5, ex + rx * 0.1, ey - ry * 0.05),
                       (255, 200, 160, 255))
    # Collier annelé puis canon.
    rings = [0.55, 0.61, 0.67]
    if level >= 4:
        rings.append(0.72)
    for frac in rings:
        canvas.rrect((x0 + bw * frac, cy - bh * 0.23, x0 + bw * (frac + 0.045), cy + bh * 0.23),
                     bh * 0.06, (74, 80, 90, 255), OUTLINE, ow * 0.75)
        canvas.rrect((x0 + bw * (frac + 0.008), cy - bh * 0.17, x0 + bw * (frac + 0.037), cy - bh * 0.08),
                     bh * 0.02, (112, 120, 132, 255))
    canvas.rrect((x0 + bw * 0.52, cy - bh * 0.19, x1, cy + bh * 0.19), bh * 0.06,
                 (54, 59, 68, 255), OUTLINE, ow)
    canvas.rrect((x0 + bw * 0.53, cy - bh * 0.13, x1 - bw * 0.04, cy - bh * 0.05),
                 bh * 0.025, (86, 93, 104, 255))
    # Fentes du canon.
    for slot in range(4):
        sx = x0 + bw * (0.76 + slot * 0.035)
        canvas.rrect((sx, cy - bh * 0.09, sx + bw * 0.014, cy + bh * 0.09), bh * 0.02,
                     (26, 29, 34, 255))
    # Bouche évasée.
    canvas.rrect((x1 - bw * 0.06, cy - bh * 0.22, x1, cy + bh * 0.22), bh * 0.07,
                 (66, 72, 82, 255), OUTLINE, ow)
    canvas.rrect((x1 - bw * 0.045, cy - bh * 0.10, x1 - bw * 0.02, cy + bh * 0.10),
                 bh * 0.05, (30, 33, 39, 255))
    return canvas.finish()


TURRET_DRAWERS = {"riffle": draw_riffle, "laser": draw_laser, "aliengun": draw_aliengun}


def build_weapon(name: str) -> Image.Image:
    kind, level, size, bbox = TURRETS[name]
    return _fit_bbox(TURRET_DRAWERS[kind](size, bbox, level), size, bbox)


def build_weapons() -> None:
    for name in sorted(TURRETS):
        image = build_weapon(name)
        image.save(SPRITES / name)
        print(f"tourelle {name} {image.size}")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--only", choices=("enemies", "nebulae", "weapons"))
    args = parser.parse_args()
    if args.only in (None, "nebulae"):
        build_nebulae()
    if args.only in (None, "enemies"):
        build_enemies()
    if args.only in (None, "weapons"):
        build_weapons()


if __name__ == "__main__":
    main()
