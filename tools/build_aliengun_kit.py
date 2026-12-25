#!/usr/bin/env python3
"""Génère les tourelles ALIENGUN HD originales des niveaux 6 à 20.

Les cinq premiers niveaux fournis (aliengun1..5.png) montrent un canon alien
sombre : carapace en fuseau, épines dorsales symétriques, yeux rouges
lumineux, collier annelé et long canon à bouche évasée. Ce script prolonge
cette famille, sans reprendre aucun pixel :
- niveaux 6 à 10 : plaques cramoisies, évents doubles, épines plus longues ;
- niveaux 11 à 15 : obsidienne violette, veines et cristaux lumineux ;
- niveaux 16 à 20 : obsidienne dorée, noyau et évents orange incandescents.

Chaque image fait 1024 x 1024, regarde vers la droite, fond transparent,
silhouette unique centrée sur y = 512, largeur opaque >= 950 px et ratio
hauteur/largeur entre 0,38 et 0,48. Le moteur en déduit l'échelle (60 px de
large), la bouche à 46 px et l'arrière à -14 px.

Usage :
    python tools/build_aliengun_kit.py
"""
from __future__ import annotations

import argparse
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
SPRITES = ROOT / "assets" / "sprites"

SIZE = (1024, 1024)
X0, X1 = 14.0, 1012.0
CX_CY = 512.0
OUTLINE = (15, 16, 21, 255)

LEVEL_MIN = 6
LEVEL_MAX = 20


# ---------------------------------------------------------------------------
# Palettes par palier
# ---------------------------------------------------------------------------

PALETTES = (
    {   # 6-10 : cramoisi
        "shell": (66, 60, 64),
        "shell_light": (106, 96, 102),
        "shell_dark": (40, 36, 42),
        "plate": (126, 24, 36),
        "plate_light": (184, 46, 58),
        "plate_dark": (82, 14, 24),
        "barrel": (56, 58, 66),
        "barrel_light": (92, 96, 106),
        "barrel_dark": (32, 34, 40),
        "ring": (74, 78, 88),
        "ring_light": (116, 122, 134),
        "eye": (255, 62, 48, 255),
        "eye_core": (255, 214, 176, 255),
        "eye_halo": (255, 96, 48, 170),
        "glow": (255, 104, 44, 255),
        "glow_soft": (255, 96, 36, 190),
        "trim": (210, 70, 64, 255),
    },
    {   # 11-15 : obsidienne violette
        "shell": (50, 44, 64),
        "shell_light": (86, 76, 112),
        "shell_dark": (28, 24, 40),
        "plate": (92, 40, 132),
        "plate_light": (150, 82, 202),
        "plate_dark": (56, 20, 84),
        "barrel": (46, 44, 58),
        "barrel_light": (80, 76, 100),
        "barrel_dark": (26, 24, 36),
        "ring": (64, 58, 84),
        "ring_light": (108, 98, 142),
        "eye": (228, 110, 255, 255),
        "eye_core": (255, 232, 255, 255),
        "eye_halo": (190, 76, 255, 170),
        "glow": (202, 112, 255, 255),
        "glow_soft": (170, 80, 255, 180),
        "trim": (190, 130, 255, 255),
    },
    {   # 16-20 : obsidienne dorée, feu orange
        "shell": (42, 36, 34),
        "shell_light": (80, 66, 56),
        "shell_dark": (24, 20, 20),
        "plate": (78, 50, 34),
        "plate_light": (126, 82, 48),
        "plate_dark": (46, 28, 20),
        "barrel": (46, 42, 40),
        "barrel_light": (86, 76, 64),
        "barrel_dark": (24, 22, 22),
        "ring": (62, 52, 42),
        "ring_light": (118, 96, 66),
        "eye": (255, 188, 84, 255),
        "eye_core": (255, 248, 224, 255),
        "eye_halo": (255, 140, 44, 185),
        "glow": (255, 136, 44, 255),
        "glow_soft": (255, 124, 32, 190),
        "gold": (214, 158, 66, 255),
        "gold_light": (255, 220, 140, 255),
        "gold_dark": (122, 82, 28, 255),
        "trim": (255, 206, 116, 255),
    },
)


# ---------------------------------------------------------------------------
# Toile vectorielle supersample
# ---------------------------------------------------------------------------

class Canvas:
    """Toile RGBA supersample, coordonnées en pixels finaux (1024)."""

    SS = 2

    def __init__(self) -> None:
        self.width, self.height = SIZE
        self.image = Image.new(
            "RGBA", (self.width * self.SS, self.height * self.SS), (0, 0, 0, 0))
        self.draw = ImageDraw.Draw(self.image)
        self._glows: list[tuple[Image.Image, float]] = []

    def _s(self, value: float) -> float:
        return value * self.SS

    def _stroke(self, width: float) -> int:
        return max(1, int(round(self._s(width))))

    def _box(self, box):
        x0, y0, x1, y1 = box
        return [self._s(x0), self._s(y0), self._s(x1), self._s(y1)]

    def rrect(self, box, radius, fill, outline=None, width=0.0):
        self.draw.rounded_rectangle(
            self._box(box), radius=self._s(radius), fill=fill,
            outline=outline, width=self._stroke(width))

    def rect(self, box, fill, outline=None, width=0.0):
        self.draw.rectangle(self._box(box), fill=fill, outline=outline,
                            width=self._stroke(width))

    def poly(self, points, fill, outline=None, width=0.0):
        scaled = [(self._s(x), self._s(y)) for x, y in points]
        self.draw.polygon(scaled, fill=fill, outline=outline,
                          width=self._stroke(width))

    def ellipse(self, box, fill, outline=None, width=0.0):
        self.draw.ellipse(self._box(box), fill=fill, outline=outline,
                          width=self._stroke(width))

    def glow_ellipse(self, box, color, blur=8.0):
        layer = Image.new("RGBA", self.image.size, (0, 0, 0, 0))
        ImageDraw.Draw(layer).ellipse(self._box(box), fill=color)
        self._glows.append((layer, blur))

    def glow_rrect(self, box, radius, color, blur=8.0):
        layer = Image.new("RGBA", self.image.size, (0, 0, 0, 0))
        ImageDraw.Draw(layer).rounded_rectangle(
            self._box(box), radius=self._s(radius), fill=color)
        self._glows.append((layer, blur))

    def glow_poly(self, points, color, blur=8.0):
        layer = Image.new("RGBA", self.image.size, (0, 0, 0, 0))
        ImageDraw.Draw(layer).polygon(
            [(self._s(x), self._s(y)) for x, y in points], fill=color)
        self._glows.append((layer, blur))

    def finish(self) -> Image.Image:
        for layer, blur in self._glows:
            blurred = layer.filter(ImageFilter.GaussianBlur(self._s(blur)))
            # Voile additif doux posé par-dessus : les halos restent visibles
            # sur la carapace (yeux, évents, veines).
            self.image = Image.alpha_composite(self.image, blurred)
        return self.image.resize(SIZE, Image.Resampling.LANCZOS)


def _shade(color: tuple[int, int, int], factor: float) -> tuple[int, int, int, int]:
    return (
        int(max(0, min(255, round(color[0] * factor)))),
        int(max(0, min(255, round(color[1] * factor)))),
        int(max(0, min(255, round(color[2] * factor)))),
        255,
    )


# ---------------------------------------------------------------------------
# Dessin d'un niveau
# ---------------------------------------------------------------------------

def draw_aliengun(level: int) -> Image.Image:
    """Dessine l'ALIENGUN du niveau demandé (6 à 20)."""
    if level < LEVEL_MIN or level > LEVEL_MAX:
        raise ValueError(f"niveau hors plage : {level}")
    tier = (level - LEVEL_MIN) // 5
    step = (level - LEVEL_MIN) % 5
    pal = PALETTES[tier]

    canvas = Canvas()
    x0, x1 = X0, X1
    bw = x1 - x0 + 1.0
    cy = CX_CY
    # La hauteur augmente dans chaque palier et d'un palier à l'autre.
    bh = 424.0 + tier * 10.0 + step * 8.0
    ow = bh * 0.0205
    body_half = bh * (0.325 + 0.007 * step + 0.012 * tier)

    shell = pal["shell"]
    shell_light = pal["shell_light"]
    shell_dark = pal["shell_dark"]
    plate = pal["plate"]
    plate_light = pal["plate_light"]
    plate_dark = pal["plate_dark"]

    # --- Pince arrière -----------------------------------------------------
    canvas.rrect((x0, cy - bh * 0.145, x0 + bw * 0.075, cy + bh * 0.145),
                 bh * 0.05, _shade(shell_dark, 0.92), OUTLINE, ow * 0.8)
    canvas.rrect((x0 + bw * 0.012, cy - bh * 0.075, x0 + bw * 0.062, cy + bh * 0.075),
                 bh * 0.035, _shade(shell, 0.86), None, 0)
    # Noyau arrière lumineux (visible dès le palier cramoisi).
    canvas.rrect((x0 + bw * 0.004, cy - bh * 0.028, x0 + bw * 0.026, cy + bh * 0.028),
                 bh * 0.03, pal["glow"], OUTLINE, ow * 0.35)
    canvas.glow_rrect((x0 + bw * 0.004, cy - bh * 0.034, x0 + bw * 0.028, cy + bh * 0.034),
                      bh * 0.03, pal["glow_soft"], blur=7.0)

    # --- Carapace en fuseau ------------------------------------------------
    carapace = [
        (x0 + bw * 0.040, cy - bh * 0.105),
        (x0 + bw * 0.125, cy - body_half * 0.80),
        (x0 + bw * 0.235, cy - body_half),
        (x0 + bw * 0.385, cy - body_half * 0.80),
        (x0 + bw * 0.525, cy - bh * 0.225),
        (x0 + bw * 0.525, cy + bh * 0.225),
        (x0 + bw * 0.385, cy + body_half * 0.80),
        (x0 + bw * 0.235, cy + body_half),
        (x0 + bw * 0.125, cy + body_half * 0.80),
        (x0 + bw * 0.040, cy + bh * 0.105),
    ]
    canvas.poly(carapace, shell, OUTLINE, ow)

    # Plaque supérieure (éclairée) et plaque inférieure (ombre).
    canvas.poly([
        (x0 + bw * 0.150, cy - body_half * 0.70),
        (x0 + bw * 0.245, cy - body_half * 0.86),
        (x0 + bw * 0.372, cy - body_half * 0.66),
        (x0 + bw * 0.468, cy - bh * 0.205),
        (x0 + bw * 0.468, cy - bh * 0.025),
        (x0 + bw * 0.145, cy - bh * 0.040),
    ], plate, _shade(plate_dark, 0.85), ow * 0.55)
    canvas.poly([
        (x0 + bw * 0.145, cy + bh * 0.040),
        (x0 + bw * 0.468, cy + bh * 0.025),
        (x0 + bw * 0.468, cy + bh * 0.205),
        (x0 + bw * 0.372, cy + body_half * 0.66),
        (x0 + bw * 0.245, cy + body_half * 0.86),
        (x0 + bw * 0.150, cy + body_half * 0.70),
    ], plate_dark, _shade(plate_dark, 0.65), ow * 0.55)
    # Reflet clair sur la plaque haute (volume).
    canvas.poly([
        (x0 + bw * 0.180, cy - body_half * 0.62),
        (x0 + bw * 0.250, cy - body_half * 0.76),
        (x0 + bw * 0.352, cy - body_half * 0.58),
        (x0 + bw * 0.352, cy - body_half * 0.50),
        (x0 + bw * 0.178, cy - body_half * 0.52),
    ], plate_light, None, 0)

    # Segmentations (nervures) : plus nombreuses avec le niveau.
    seams = [0.195, 0.285, 0.375]
    if step >= 2 or tier >= 1:
        seams.append(0.445)
    if tier >= 2:
        seams.append(0.110)
    for seam in seams:
        half = body_half * (0.88 if seam < 0.44 else 0.62)
        canvas.rrect((x0 + bw * seam, cy - half, x0 + bw * seam + bw * 0.008,
                      cy + half), bh * 0.01, _shade(shell_dark, 0.72))

    # --- Épines dorsales ---------------------------------------------------
    spike_fracs = [0.115, 0.195, 0.280, 0.365, 0.445]
    if step >= 1:
        spike_fracs.insert(0, 0.070) if tier == 0 else None
    if step >= 3:
        spike_fracs.append(0.495)
    if tier >= 1:
        spike_fracs = [0.075, 0.145, 0.220, 0.300, 0.380, 0.455]
        if step >= 2:
            spike_fracs.append(0.505)
    if tier >= 2:
        spike_fracs = [0.070, 0.135, 0.205, 0.280, 0.355, 0.430, 0.500]
        if step >= 2:
            spike_fracs.insert(3, 0.243)
    tip_ratio = 0.458 + 0.005 * step + 0.003 * tier
    for index, frac in enumerate(spike_fracs):
        frac = min(frac, 0.51)
        near = frac < 0.30
        base = body_half * (0.76 if near else 0.62)
        tip = bh * (tip_ratio - 0.012 * (index % 2))
        lean = 0.055 + 0.004 * (index % 3)
        for sign in (-1.0, 1.0):
            # Épines courbes au palier violet, droites ailleurs.
            if tier == 1:
                points = [
                    (x0 + bw * (frac - 0.026), cy + sign * base),
                    (x0 + bw * (frac + 0.038), cy + sign * base),
                    (x0 + bw * (frac + lean * 0.80), cy + sign * (base + (tip - base) * 0.62)),
                    (x0 + bw * (frac + lean), cy + sign * tip),
                ]
            else:
                points = [
                    (x0 + bw * (frac - 0.028), cy + sign * base),
                    (x0 + bw * (frac + 0.032), cy + sign * base),
                    (x0 + bw * (frac + lean), cy + sign * tip),
                ]
            fill = shell_light if near else shell
            if tier == 0 and near and index % 2 == 1:
                fill = _shade(plate, 0.95)
            if tier >= 2:
                fill = pal["gold"] if not near else pal["gold_light"]
            canvas.poly(points, fill, OUTLINE, ow * 0.62)
            if tier >= 2 and not near:
                # Liseré doré plus clair sur les grandes épines.
                inner = [
                    (x0 + bw * (frac - 0.010), cy + sign * (base + bh * 0.02)),
                    (x0 + bw * (frac + 0.018), cy + sign * (base + bh * 0.02)),
                    (x0 + bw * (frac + lean * 0.86), cy + sign * tip * 0.985),
                ]
                canvas.poly(inner, pal["gold_light"], None, 0)
            if tier == 1:
                # Pointe lumineuse violette sur les grandes épines.
                canvas.poly([
                    (x0 + bw * (frac + lean * 0.62), cy + sign * (tip - bh * 0.055)),
                    (x0 + bw * (frac + lean * 0.78), cy + sign * (tip - bh * 0.055)),
                    (x0 + bw * (frac + lean), cy + sign * (tip - ow * 0.3)),
                ], pal["trim"], None, 0)

    # --- Cornes arrière (paliers 11+ et 16+) --------------------------------
    if tier >= 1:
        for sign in (-1.0, 1.0):
            canvas.poly([
                (x0 + bw * 0.090, cy + sign * bh * 0.150),
                (x0 + bw * 0.055, cy + sign * bh * 0.250),
                (x0 + bw * 0.012, cy + sign * bh * (0.330 + 0.012 * step)),
                (x0 + bw * 0.066, cy + sign * bh * 0.270),
            ], pal["plate"] if tier == 1 else pal["gold"],
                OUTLINE, ow * 0.6)
    if tier >= 2:
        # Double corne dorée au-dessus de la première.
        for sign in (-1.0, 1.0):
            canvas.poly([
                (x0 + bw * 0.120, cy + sign * bh * 0.240),
                (x0 + bw * 0.090, cy + sign * bh * 0.330),
                (x0 + bw * 0.060, cy + sign * bh * 0.395),
                (x0 + bw * 0.118, cy + sign * bh * 0.340),
            ], pal["gold_light"], OUTLINE, ow * 0.55)

    # --- Ailettes latérales (palier violet et doré) ------------------------
    if tier >= 1:
        for sign in (-1.0, 1.0):
            canvas.poly([
                (x0 + bw * 0.150, cy + sign * body_half * 0.92),
                (x0 + bw * 0.300, cy + sign * body_half * 0.98),
                (x0 + bw * 0.255, cy + sign * body_half * 1.20),
                (x0 + bw * 0.170, cy + sign * body_half * 1.05),
            ], plate if tier == 1 else pal["gold_dark"], OUTLINE, ow * 0.58)
            if tier >= 2:
                canvas.poly([
                    (x0 + bw * 0.176, cy + sign * body_half * 1.00),
                    (x0 + bw * 0.282, cy + sign * body_half * 0.99),
                    (x0 + bw * 0.250, cy + sign * body_half * 1.14),
                ], pal["gold"], None, 0)

    # --- Évents doubles du palier cramoisi (et au-delà) ---------------------
    vent_count = 2 if tier == 0 else 3
    for index in range(vent_count):
        vx = x0 + bw * (0.115 + index * 0.032)
        for sign in (-1.0, 1.0):
            vy = cy + sign * body_half * 0.40
            canvas.rrect((vx, vy - bh * 0.022, vx + bw * 0.020, vy + bh * 0.022),
                         bh * 0.02, _shade(shell_dark, 0.65))
            canvas.rrect((vx + bw * 0.003, vy - bh * 0.010, vx + bw * 0.017, vy + bh * 0.010),
                         bh * 0.014, pal["glow"])
            if index == 0:
                canvas.glow_rrect((vx, vy - bh * 0.020, vx + bw * 0.020, vy + bh * 0.020),
                                  bh * 0.02, pal["glow_soft"], blur=5.0)
    if tier >= 2:
        # Évent central lumineux sur la plaque supérieure.
        canvas.glow_rrect((x0 + bw * 0.255, cy - body_half * 0.60,
                           x0 + bw * 0.335, cy - body_half * 0.48),
                          bh * 0.02, pal["glow_soft"], blur=6.0)
        canvas.rrect((x0 + bw * 0.258, cy - body_half * 0.585,
                      x0 + bw * 0.332, cy - body_half * 0.50),
                     bh * 0.02, pal["glow"], OUTLINE, ow * 0.3)

    # --- Cristaux de la carapace (palier violet) ----------------------------
    if tier == 1:
        for frac in (0.205, 0.300, 0.392):
            cx = x0 + bw * frac
            r = bh * (0.048 if frac != 0.300 else 0.058)
            pts = [(cx, cy - r), (cx + r * 0.62, cy), (cx, cy + r), (cx - r * 0.62, cy)]
            canvas.glow_poly(pts, pal["glow_soft"], blur=6.0)
            canvas.poly(pts, pal["trim"], OUTLINE, ow * 0.35)
            canvas.poly([(cx, cy - r * 0.55), (cx + r * 0.28, cy), (cx, cy + r * 0.2),
                         (cx - r * 0.28, cy)], pal["eye_core"], None, 0)
    elif tier >= 2:
        # Triple joyau doré serti sur la plaque haute.
        for index, frac in enumerate((0.205, 0.265, 0.325)):
            cx = x0 + bw * frac
            r = bh * (0.036 + 0.006 * (index == 1))
            pts = [(cx, cy - body_half * 0.66 - r), (cx + r * 0.66, cy - body_half * 0.66),
                   (cx, cy - body_half * 0.66 + r), (cx - r * 0.66, cy - body_half * 0.66)]
            canvas.poly(pts, pal["glow"], pal["gold_dark"], ow * 0.35)
            canvas.ellipse((cx - r * 0.26, cy - body_half * 0.66 - r * 0.26,
                            cx + r * 0.26, cy - body_half * 0.66 + r * 0.26),
                           pal["eye_core"])

    # --- Yeux lumineux ------------------------------------------------------
    if tier == 0:
        eye_pairs = [(0.250, 0.125), (0.345, 0.155)]
        if step >= 1:
            eye_pairs.append((0.395, 0.110))
        if step >= 3:
            eye_pairs.append((0.300, 0.170))
    elif tier == 1:
        eye_pairs = [(0.240, 0.120), (0.325, 0.150), (0.405, 0.115)]
        if step >= 2:
            eye_pairs.append((0.285, 0.180))
        if step >= 4:
            eye_pairs.append((0.450, 0.155))
    else:
        eye_pairs = [(0.230, 0.115), (0.305, 0.150), (0.380, 0.120), (0.445, 0.160)]
        if step >= 2:
            eye_pairs.append((0.265, 0.185))
        if step >= 4:
            eye_pairs.append((0.340, 0.185))
    eye_rx = bw * 0.020
    eye_ry = bh * 0.034
    for fx, fy in eye_pairs:
        ex = x0 + bw * fx
        for sign in (-1.0, 1.0):
            ey = cy + sign * fy * bh
            canvas.glow_ellipse((ex - eye_rx * 1.7, ey - eye_ry * 1.7,
                                 ex + eye_rx * 1.7, ey + eye_ry * 1.7),
                                pal["eye_halo"], blur=6.0)
            canvas.ellipse((ex - eye_rx, ey - eye_ry, ex + eye_rx, ey + eye_ry),
                           pal["eye"], _shade(shell_dark, 0.55), ow * 0.35)
            canvas.ellipse((ex - eye_rx * 0.46, ey - eye_ry * 0.50,
                            ex + eye_rx * 0.16, ey - eye_ry * 0.02),
                           pal["eye_core"])

    # --- Collier annelé -----------------------------------------------------
    rings = [0.550, 0.610, 0.670, 0.730]
    if tier >= 1:
        rings.append(0.785)
    if step >= 2:
        rings.insert(2, 0.692) if tier == 0 else None
    if tier >= 2 and step >= 1:
        rings = [0.550, 0.600, 0.650, 0.700, 0.750, 0.800]
    ring_half = bh * (0.225 + 0.006 * tier)
    for index, frac in enumerate(rings):
        canvas.rrect((x0 + bw * frac, cy - ring_half,
                      x0 + bw * (frac + 0.038), cy + ring_half),
                     bh * 0.055, pal["ring"], OUTLINE, ow * 0.72)
        canvas.rrect((x0 + bw * (frac + 0.007), cy - ring_half * 0.74,
                      x0 + bw * (frac + 0.031), cy - ring_half * 0.38),
                     bh * 0.02, pal["ring_light"])
        # Liseré énergétique du collier.
        if tier >= 1 or index % 2 == 0:
            canvas.rect((x0 + bw * (frac + 0.014), cy - bh * 0.035,
                         x0 + bw * (frac + 0.024), cy + bh * 0.035), pal["glow"])
        if tier >= 2 and index % 2 == 0:
            canvas.rrect((x0 + bw * (frac + 0.014), cy - ring_half * 0.92,
                          x0 + bw * (frac + 0.024), cy - ring_half * 0.82),
                         bh * 0.01, pal["gold_light"])

    # --- Canon --------------------------------------------------------------
    barrel_half = bh * (0.190 + 0.006 * tier)
    canvas.rrect((x0 + bw * 0.520, cy - barrel_half, x1, cy + barrel_half),
                 bh * 0.06, pal["barrel"], OUTLINE, ow)
    canvas.rrect((x0 + bw * 0.530, cy - barrel_half * 0.72,
                  x1 - bw * 0.045, cy - barrel_half * 0.24),
                 bh * 0.025, pal["barrel_light"])
    canvas.rrect((x0 + bw * 0.530, cy + barrel_half * 0.28,
                  x1 - bw * 0.045, cy + barrel_half * 0.72),
                 bh * 0.022, pal["barrel_dark"])

    # Veine lumineuse centrale du canon (identitaire dès le niveau 6).
    vein_half = bh * (0.022 + 0.004 * tier)
    canvas.glow_rrect((x0 + bw * 0.560, cy - vein_half,
                       x1 - bw * 0.070, cy + vein_half),
                      bh * 0.02, pal["glow_soft"], blur=6.0)
    canvas.rrect((x0 + bw * 0.560, cy - vein_half, x1 - bw * 0.070, cy + vein_half),
                 bh * 0.02, pal["glow"], _shade(pal["barrel_dark"], 0.8), ow * 0.35)
    if tier >= 1:
        # Segments sombres qui rythment la veine.
        slots = 5 + step
        for slot in range(slots):
            sx = x0 + bw * (0.575 + slot * (0.315 / max(1, slots)))
            canvas.rrect((sx, cy - vein_half * 1.15, sx + bw * 0.014, cy + vein_half * 1.15),
                         bh * 0.015, pal["barrel_dark"])

    # Fentes du canon (évents latéraux).
    slot_count = 4 + step // 2 + tier
    for slot in range(slot_count):
        sx = x0 + bw * (0.740 + slot * 0.034)
        canvas.rrect((sx, cy - barrel_half * 0.44, sx + bw * 0.013, cy + barrel_half * 0.44),
                     bh * 0.02, pal["barrel_dark"])
        if tier >= 1:
            canvas.rect((sx + bw * 0.004, cy - barrel_half * 0.30,
                         sx + bw * 0.009, cy + barrel_half * 0.30), pal["trim"])

    # --- Bouche évasée ------------------------------------------------------
    muzzle_half = bh * (0.235 + 0.012 * tier)
    canvas.rrect((x1 - bw * 0.068, cy - muzzle_half, x1, cy + muzzle_half),
                 bh * 0.07, pal["ring"], OUTLINE, ow)
    canvas.rrect((x1 - bw * 0.052, cy - muzzle_half * 0.72,
                  x1 - bw * 0.016, cy - muzzle_half * 0.30),
                 bh * 0.025, pal["ring_light"])
    canvas.rrect((x1 - bw * 0.048, cy - muzzle_half * 0.42,
                  x1 - bw * 0.020, cy + muzzle_half * 0.42),
                 bh * 0.045, pal["barrel_dark"])
    # Cœur de bouche lumineux.
    canvas.glow_rrect((x1 - bw * 0.042, cy - muzzle_half * 0.30,
                       x1 - bw * 0.022, cy + muzzle_half * 0.30),
                      bh * 0.03, pal["glow_soft"], blur=6.0)
    canvas.rrect((x1 - bw * 0.040, cy - muzzle_half * 0.26,
                  x1 - bw * 0.024, cy + muzzle_half * 0.26),
                 bh * 0.03, pal["glow"], None, 0)
    if tier >= 1:
        # Crocs de bouche symétriques, vers l'arrière de la bouche.
        for sign in (-1.0, 1.0):
            canvas.poly([
                (x1 - bw * 0.085, cy + sign * muzzle_half * 0.98),
                (x1 - bw * 0.080, cy + sign * muzzle_half * 1.36),
                (x1 - bw * 0.030, cy + sign * muzzle_half * 1.04),
            ], pal["plate_light"] if tier == 1 else pal["gold"], OUTLINE, ow * 0.55)

    # --- Bande dorée du palier 16-20 ---------------------------------------
    if tier >= 2:
        for frac in (0.560, 0.790):
            canvas.rrect((x0 + bw * frac, cy - barrel_half * 0.98,
                          x0 + bw * (frac + 0.022), cy + barrel_half * 0.98),
                         bh * 0.03, pal["gold_dark"], OUTLINE, ow * 0.5)
            canvas.rect((x0 + bw * (frac + 0.004), cy - barrel_half * 0.70,
                         x0 + bw * (frac + 0.012), cy + barrel_half * 0.70), pal["gold_light"])

    # --- Finitions : points de fixation ------------------------------------
    for frac in (0.165, 0.430):
        for sign in (-1.0, 1.0):
            px = x0 + bw * frac
            py = cy + sign * bh * (0.070 if frac < 0.3 else 0.050)
            r = bh * 0.022
            canvas.ellipse((px - r, py - r, px + r, py + r),
                           pal["trim"] if tier else pal["plate_light"],
                           OUTLINE, ow * 0.35)

    image = canvas.finish()
    return image


def build(levels: list[int] | None = None) -> None:
    targets = levels or list(range(LEVEL_MIN, LEVEL_MAX + 1))
    for level in targets:
        path = SPRITES / f"aliengun{level}.png"
        image = draw_aliengun(level)
        image.save(path, optimize=True)
        print(f"aliengun{level}.png {image.size}")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--levels", type=int, nargs="*",
                        help="niveaux à générer (6 à 20 par défaut)")
    args = parser.parse_args()
    build(args.levels)


if __name__ == "__main__":
    main()
