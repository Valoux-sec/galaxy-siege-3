#!/usr/bin/env python3
"""Tourelles LASER (type 15) niveaux 11 à 20 : art vectoriel original HD.

Prolonge la famille des PNG `laser6.png` à `laser10.png` (1344 x 756) :
tourelle acier blindée, cœur incandescent et anneaux d'énergie autour du
canon. Chaque niveau ajoute des éléments visibles (anneaux, ailettes,
refroidisseurs, blindage, collier d'accélération) et les paliers changent
de palette : rouge 11-14, ambre 15-17, or 18-20.

Géométrie commune : toile 1344 x 756, fond transparent, empreinte opaque
1237 x 585 px (ratio 0,473), bouche à droite. Le moteur déduit le pivot :
largeur visible 60 px, bouche 46 px, arrière -14 px.

Sorties : assets/sprites/laser11.png ... laser20.png
Usage : python tools/build_laser_kit.py [--levels 11 12 ...]
"""
from __future__ import annotations

import argparse
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
SPRITES = ROOT / "assets" / "sprites"
sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_original_sprites import OUTLINE, TurretCanvas, _fit_bbox, _shade  # noqa: E402

SIZE = (1344, 756)
BBOX = (54, 86, 1290, 670)

STEEL = (111, 117, 127)
STEEL_LIGHT = (156, 162, 173)
STEEL_DARK = (70, 75, 84)
STEEL_MID = (86, 91, 101)
STEEL_BODY = (79, 84, 94)
STEEL_HI = (120, 126, 137)
STEEL_LO = (56, 60, 69)
MUZZLE = (66, 71, 80)
SLOT = (52, 56, 64)

PALETTES = {
    "red": {
        "glow": (255, 58, 26, 255),
        "soft": (255, 120, 60, 220),
        "ring_soft": (255, 90, 40, 200),
        "core": (255, 196, 150, 255),
        "white": (255, 226, 196, 255),
        "edge": (120, 20, 8, 255),
        "glow_dark": (150, 26, 12, 255),
        "trim": STEEL_LIGHT,
        "trim_dark": STEEL_DARK,
        "trim_edge": (70, 75, 84, 255),
    },
    "amber": {
        "glow": (255, 132, 30, 255),
        "soft": (255, 172, 74, 220),
        "ring_soft": (255, 160, 64, 200),
        "core": (255, 226, 170, 255),
        "white": (255, 246, 216, 255),
        "edge": (132, 50, 10, 255),
        "glow_dark": (176, 74, 12, 255),
        "trim": (226, 174, 68, 255),
        "trim_dark": (148, 104, 38, 255),
        "trim_edge": (92, 62, 22, 255),
    },
    "gold": {
        "glow": (255, 92, 36, 255),
        "soft": (255, 160, 64, 220),
        "ring_soft": (255, 130, 54, 210),
        "core": (255, 242, 206, 255),
        "white": (255, 252, 238, 255),
        "edge": (122, 24, 10, 255),
        "glow_dark": (164, 40, 14, 255),
        "trim": (244, 192, 84, 255),
        "trim_dark": (160, 112, 40, 255),
        "trim_edge": (98, 66, 24, 255),
    },
}

# Anneaux d'énergie par niveau : positions en fraction de la largeur, de
# l'arrière du boîtier vers la bouche. Le nombre augmente de 5 à 9.
RINGS = {
    11: (0.535, 0.625, 0.715, 0.805, 0.892),
    12: (0.522, 0.612, 0.702, 0.792, 0.884),
    13: (0.505, 0.580, 0.655, 0.730, 0.805, 0.880),
    14: (0.500, 0.575, 0.650, 0.725, 0.800, 0.888),
    15: (0.492, 0.567, 0.642, 0.717, 0.792, 0.878),
    16: (0.480, 0.550, 0.620, 0.695, 0.765, 0.835, 0.895),
    17: (0.472, 0.542, 0.612, 0.682, 0.752, 0.822, 0.892),
    18: (0.462, 0.527, 0.592, 0.657, 0.722, 0.787, 0.852, 0.902),
    19: (0.463, 0.528, 0.593, 0.658, 0.723, 0.788, 0.853, 0.903),
    20: (0.445, 0.501, 0.557, 0.613, 0.669, 0.725, 0.781, 0.837, 0.888),
}


def tier_for(level: int) -> str:
    if level <= 14:
        return "red"
    if level <= 17:
        return "amber"
    return "gold"


def draw_laser_hd(level: int) -> Image.Image:
    """Dessine un niveau 11-20 dans le repère de BBOX, puis le cale dessus."""
    if level not in RINGS:
        raise SystemExit(f"niveau hors plage : {level}")
    tier = tier_for(level)
    pal = PALETTES[tier]
    canvas = TurretCanvas(SIZE)
    x0, y0, x1, y1 = BBOX
    bw = x1 - x0 + 1
    bh = y1 - y0 + 1
    cy = (y0 + y1) / 2.0
    ow = bh * 0.013

    glow = pal["glow"]
    soft = pal["soft"]
    core = pal["core"]
    white = pal["white"]
    edge = pal["edge"]
    glow_dark = pal["glow_dark"]
    trim = pal["trim"]
    trim_dark = pal["trim_dark"]
    trim_edge = pal["trim_edge"]

    recoil = level >= 12
    core_rails = level >= 13
    fins = level >= 13
    wings = level >= 14
    pods = level >= 14
    use_trim = level >= 15
    lens = level >= 15
    sensor = level >= 16
    conduits = level >= 16
    vents = level >= 17
    tri_slits = level >= 17
    heavy_muzzle = level >= 18
    crest = level >= 18
    heatsink = level >= 19
    top_rail = level >= 19
    crown = level >= 20
    gold = tier == "gold"

    # ---- Bloc arrière / refroidisseurs -----------------------------------
    if recoil:
        canvas.rrect((x0, cy - bh * 0.175, x0 + bw * 0.085, cy + bh * 0.175),
                     bh * 0.03, STEEL_DARK, OUTLINE, ow)
        for index in range(2):
            vx = x0 + bw * (0.016 + index * 0.026)
            canvas.rect((vx, cy - bh * 0.11, vx + bw * 0.010, cy + bh * 0.11),
                        (38, 42, 49, 255))
    else:
        canvas.rrect((x0, cy - bh * 0.125, x0 + bw * 0.062, cy + bh * 0.125),
                     bh * 0.03, STEEL_DARK, OUTLINE, ow)
        canvas.rect((x0 + bw * 0.018, cy - bh * 0.085, x0 + bw * 0.030, cy + bh * 0.085),
                    (38, 42, 49, 255))
    if heatsink:
        for index in range(3):
            fx = x0 + bw * (0.006 + index * 0.018)
            canvas.rrect((fx, cy - bh * 0.27, fx + bw * 0.011, cy + bh * 0.27),
                         bh * 0.02, STEEL_LIGHT, OUTLINE, ow * 0.55)

    # ---- Ailettes latérales du boîtier (niveaux 14+) ----------------------
    if wings:
        wing_fill = trim if use_trim else STEEL_LIGHT
        for sign in (-1.0, 1.0):
            canvas.poly([
                (x0 + bw * 0.115, cy + sign * bh * 0.455),
                (x0 + bw * 0.345, cy + sign * bh * 0.455),
                (x0 + bw * 0.365, cy + sign * bh * 0.500),
                (x0 + bw * 0.100, cy + sign * bh * 0.500),
            ], wing_fill, OUTLINE, ow * 0.65)

    # ---- Boîtier blindé (octogone) ---------------------------------------
    body = [
        (x0 + bw * 0.045, cy - bh * 0.300),
        (x0 + bw * 0.100, cy - bh * 0.480),
        (x0 + bw * 0.340, cy - bh * 0.480),
        (x0 + bw * 0.420, cy - bh * 0.340),
        (x0 + bw * 0.420, cy + bh * 0.340),
        (x0 + bw * 0.340, cy + bh * 0.480),
        (x0 + bw * 0.100, cy + bh * 0.480),
        (x0 + bw * 0.045, cy + bh * 0.300),
    ]
    canvas.poly(body, STEEL_MID, OUTLINE, ow)
    # Panneau supérieur : acier, ou plaque or aux niveaux 18-20.
    upper_fill = _shade(trim, 0.92) if gold else STEEL
    upper_edge = trim_edge if gold else OUTLINE
    canvas.poly([
        (x0 + bw * 0.065, cy - bh * 0.270),
        (x0 + bw * 0.110, cy - bh * 0.430),
        (x0 + bw * 0.330, cy - bh * 0.430),
        (x0 + bw * 0.400, cy - bh * 0.310),
        (x0 + bw * 0.400, cy - bh * 0.020),
        (x0 + bw * 0.065, cy - bh * 0.020),
    ], upper_fill, upper_edge, ow * 0.5)
    # Panneau inférieur.
    lower_fill = _shade(trim_dark, 0.9) if gold else STEEL_DARK
    lower_edge = trim_edge if gold else OUTLINE
    canvas.poly([
        (x0 + bw * 0.065, cy + bh * 0.020),
        (x0 + bw * 0.400, cy + bh * 0.020),
        (x0 + bw * 0.400, cy + bh * 0.310),
        (x0 + bw * 0.330, cy + bh * 0.430),
        (x0 + bw * 0.110, cy + bh * 0.430),
        (x0 + bw * 0.065, cy + bh * 0.270),
    ], lower_fill, lower_edge, ow * 0.5)
    # Plaques de blindage hautes et basses.
    plate_fill = trim if use_trim else STEEL_LIGHT
    plate_edge = trim_edge if use_trim else OUTLINE
    for sign in (-1.0, 1.0):
        canvas.poly([
            (x0 + bw * 0.120, cy + sign * bh * 0.300),
            (x0 + bw * 0.340, cy + sign * bh * 0.300),
            (x0 + bw * 0.380, cy + sign * bh * 0.420),
            (x0 + bw * 0.100, cy + sign * bh * 0.420),
        ], plate_fill, plate_edge, ow * 0.7)
        for bx in (0.155, 0.300):
            canvas.ellipse((x0 + bw * bx - bh * 0.018, cy + sign * bh * 0.360 - bh * 0.018,
                            x0 + bw * bx + bh * 0.018, cy + sign * bh * 0.360 + bh * 0.018),
                           SLOT, OUTLINE, ow * 0.3)
    # Fines lignes de trim sur les panneaux (niveaux 15+).
    if use_trim:
        for sign in (-1.0, 1.0):
            canvas.rrect((x0 + bw * 0.090, cy + sign * bh * 0.262 - bh * 0.012,
                          x0 + bw * 0.200, cy + sign * bh * 0.262 + bh * 0.012),
                         bh * 0.012, trim_dark if not gold else trim, plate_edge, ow * 0.35)
    # Crête de blindage (niveaux 18+).
    if crest:
        canvas.poly([
            (x0 + bw * 0.105, cy - bh * 0.475),
            (x0 + bw * 0.235, cy - bh * 0.475),
            (x0 + bw * 0.305, cy - bh * 0.500),
            (x0 + bw * 0.335, cy - bh * 0.475),
            (x0 + bw * 0.345, cy - bh * 0.440),
            (x0 + bw * 0.105, cy - bh * 0.440),
        ], trim, trim_edge, ow * 0.6)
        for bx in (0.14, 0.20, 0.26, 0.31):
            canvas.ellipse((x0 + bw * bx - bh * 0.011, cy - bh * 0.458 - bh * 0.011,
                            x0 + bw * bx + bh * 0.011, cy - bh * 0.458 + bh * 0.011),
                           trim_dark, trim_edge, ow * 0.3)
    # Capteur dorsal (niveaux 16+).
    if sensor:
        canvas.poly([
            (x0 + bw * 0.245, cy - bh * 0.455),
            (x0 + bw * 0.330, cy - bh * 0.455),
            (x0 + bw * 0.315, cy - bh * 0.500),
            (x0 + bw * 0.260, cy - bh * 0.500),
        ], STEEL_DARK, OUTLINE, ow * 0.55)
        sx = x0 + bw * 0.290
        sy = cy - bh * 0.476
        canvas.glow_ellipse((sx - bh * 0.022, sy - bh * 0.022,
                             sx + bh * 0.022, sy + bh * 0.022), soft, blur=9.0)
        canvas.ellipse((sx - bh * 0.016, sy - bh * 0.016,
                        sx + bh * 0.016, sy + bh * 0.016), core, edge, ow * 0.35)
    # Ouïes du panneau inférieur (niveaux 17+).
    if vents:
        for index in range(3):
            vx = x0 + bw * (0.120 + index * 0.030)
            canvas.rrect((vx, cy + bh * 0.245, vx + bw * 0.017, cy + bh * 0.285),
                         bh * 0.014, (38, 42, 49, 255), OUTLINE, ow * 0.3)

    # ---- Faisceaux lumineux du boîtier ------------------------------------
    canvas.glow_rrect((x0 + bw * 0.105, cy - bh * 0.056, x0 + bw * 0.385, cy + bh * 0.056),
                      bh * 0.05, soft, blur=9.0)
    canvas.rrect((x0 + bw * 0.105, cy - bh * 0.060, x0 + bw * 0.385, cy + bh * 0.060),
                 bh * 0.05, glow, edge, ow * 0.4)
    canvas.rrect((x0 + bw * 0.130, cy - bh * 0.022, x0 + bw * 0.360, cy + bh * 0.022),
                 bh * 0.02, core)
    if gold or level >= 17:
        canvas.rrect((x0 + bw * 0.150, cy - bh * 0.009, x0 + bw * 0.340, cy + bh * 0.009),
                     bh * 0.008, white)
    # Rails secondaires (niveaux 13+).
    if core_rails:
        for sign in (-1.0, 1.0):
            rail_y = cy + sign * bh * 0.158
            canvas.glow_rrect((x0 + bw * 0.110, rail_y - bh * 0.022,
                               x0 + bw * 0.370, rail_y + bh * 0.022),
                              bh * 0.02, soft, blur=9.0)
            canvas.rrect((x0 + bw * 0.110, rail_y - bh * 0.024,
                          x0 + bw * 0.370, rail_y + bh * 0.024),
                         bh * 0.02, glow, edge, ow * 0.3)
            canvas.rect((x0 + bw * 0.135, rail_y - bh * 0.008,
                         x0 + bw * 0.345, rail_y + bh * 0.008), core)
    # Éclats rouges / ambrés sur les coins.
    for sign in (-1.0, 1.0):
        canvas.rrect((x0 + bw * 0.095, cy + sign * bh * 0.245 - bh * 0.018,
                      x0 + bw * 0.230, cy + sign * bh * 0.245 + bh * 0.018),
                     bh * 0.018, glow, edge, ow * 0.3)
    # Tubes capacitifs latéraux (niveaux 14+).
    if pods:
        for sign in (-1.0, 1.0):
            py = cy + sign * bh * 0.375
            canvas.rrect((x0 + bw * 0.340, py - bh * 0.058, x0 + bw * 0.412, py + bh * 0.058),
                         bh * 0.04, STEEL_DARK, OUTLINE, ow * 0.7)
            canvas.rrect((x0 + bw * 0.352, py - bh * 0.026, x0 + bw * 0.400, py + bh * 0.026),
                         bh * 0.02, glow, edge, ow * 0.3)
            canvas.rect((x0 + bw * 0.362, py - bh * 0.009, x0 + bw * 0.390, py + bh * 0.009), core)

    # ---- Canon -------------------------------------------------------------
    barrel_top = cy - bh * 0.24
    barrel_bot = cy + bh * 0.24
    canvas.rrect((x0 + bw * 0.385, barrel_top, x1, barrel_bot), bh * 0.06,
                 STEEL_BODY, OUTLINE, ow)
    canvas.rrect((x0 + bw * 0.400, barrel_top + bh * 0.04, x1 - bw * 0.05, cy - bh * 0.02),
                 bh * 0.025, STEEL_HI)
    canvas.rrect((x0 + bw * 0.400, cy + bh * 0.06, x1 - bw * 0.05, barrel_bot - bh * 0.04),
                 bh * 0.02, STEEL_LO)
    # Col de jonction.
    canvas.rrect((x0 + bw * 0.398, cy - bh * 0.300, x0 + bw * 0.438, cy + bh * 0.300),
                 bh * 0.04, STEEL_DARK, OUTLINE, ow * 0.8)
    if use_trim:
        canvas.rrect((x0 + bw * 0.408, cy - bh * 0.200, x0 + bw * 0.428, cy + bh * 0.200),
                     bh * 0.02, trim, trim_edge, ow * 0.35)
    # Rails de trim le long du canon (niveaux 15+).
    if use_trim:
        rail_fill = trim
        for sign in (-1.0, 1.0):
            ry = cy + sign * bh * 0.222
            canvas.rrect((x0 + bw * 0.438, ry - bh * 0.020, x0 + bw * 0.900, ry + bh * 0.020),
                         bh * 0.016, rail_fill, trim_edge, ow * 0.4)
    # Conduits lumineux du canon (niveaux 16+).
    if conduits:
        for sign in (-1.0, 1.0):
            gy = cy + sign * bh * 0.150
            canvas.rrect((x0 + bw * 0.438, gy - bh * 0.016, x0 + bw * 0.900, gy + bh * 0.016),
                         bh * 0.014, glow_dark, edge, ow * 0.3)
            canvas.rect((x0 + bw * 0.455, gy - bh * 0.006, x0 + bw * 0.890, gy + bh * 0.006),
                        core)
    # Ailettes de refroidissement (niveaux 13+), avant les anneaux.
    if fins:
        rib_positions = [0.432, 0.458]
        if vents:
            rib_positions.append(0.484)
        for position in rib_positions:
            fx = x0 + bw * position
            canvas.rrect((fx, cy - bh * 0.300, fx + bw * 0.016, cy + bh * 0.300),
                         bh * 0.025, STEEL_LIGHT, OUTLINE, ow * 0.6)
            canvas.rect((fx + bw * 0.004, cy - bh * 0.235, fx + bw * 0.009, cy + bh * 0.235),
                        STEEL_HI)
    # Rail dorsal du canon (niveaux 19+).
    if top_rail:
        canvas.rrect((x0 + bw * 0.440, cy - bh * 0.296, x0 + bw * 0.870, cy - bh * 0.262),
                     bh * 0.018, STEEL_LIGHT, OUTLINE, ow * 0.55)
        for bx in (0.475, 0.610, 0.745, 0.850):
            canvas.ellipse((x0 + bw * bx - bh * 0.010, cy - bh * 0.279 - bh * 0.010,
                            x0 + bw * bx + bh * 0.010, cy - bh * 0.279 + bh * 0.010),
                           SLOT, OUTLINE, ow * 0.25)
    # Collier d'accélération (niveau 20).
    if crown:
        canvas.rrect((x0 + bw * 0.452, cy - bh * 0.335, x0 + bw * 0.488, cy + bh * 0.335),
                     bh * 0.04, trim_dark, trim_edge, ow * 0.8)
        canvas.rrect((x0 + bw * 0.460, cy - bh * 0.270, x0 + bw * 0.480, cy + bh * 0.270),
                     bh * 0.03, trim, trim_edge, ow * 0.4)
        canvas.glow_rrect((x0 + bw * 0.465, cy - bh * 0.210, x0 + bw * 0.475, cy + bh * 0.210),
                          bh * 0.01, soft, blur=9.0)
        canvas.rect((x0 + bw * 0.466, cy - bh * 0.180, x0 + bw * 0.474, cy + bh * 0.180), white)

    # ---- Anneaux d'énergie --------------------------------------------------
    ring_w = bw * 0.026
    ring_half = bh * (0.272 if heavy_muzzle else 0.265)
    for position in RINGS[level]:
        rx = x0 + bw * position
        canvas.glow_rrect((rx - ring_w * 0.5, cy - ring_half - bh * 0.02,
                           rx + ring_w * 0.5, cy + ring_half + bh * 0.02),
                          bh * 0.03, pal["ring_soft"], blur=9.0)
        canvas.rrect((rx - ring_w * 0.5, cy - ring_half,
                      rx + ring_w * 0.5, cy + ring_half),
                     bh * 0.03, glow, edge, ow * 0.6)
        canvas.rrect((rx - ring_w * 0.22, cy - bh * 0.175,
                      rx + ring_w * 0.22, cy + bh * 0.175),
                     bh * 0.015, core)
        if gold or level >= 16:
            canvas.rect((rx - ring_w * 0.08, cy - bh * 0.125,
                         rx + ring_w * 0.08, cy + bh * 0.125), white)

    # ---- Bloc de bouche ------------------------------------------------------
    if heavy_muzzle:
        canvas.rrect((x1 - bw * 0.118, cy - bh * 0.345, x1, cy + bh * 0.345),
                     bh * 0.07, STEEL_DARK, OUTLINE, ow)
        canvas.rrect((x1 - bw * 0.092, cy - bh * 0.310, x1 - bw * 0.060, cy + bh * 0.310),
                     bh * 0.04, trim, trim_edge, ow * 0.5)
    canvas.rrect((x1 - bw * 0.086, cy - bh * 0.300, x1, cy + bh * 0.300),
                 bh * 0.06, MUZZLE, OUTLINE, ow)
    for sign in (-1.0, 1.0):
        canvas.rrect((x1 - bw * 0.076, cy + sign * bh * 0.215 - bh * 0.024,
                      x1 - bw * 0.020, cy + sign * bh * 0.215 + bh * 0.024),
                     bh * 0.015, SLOT)
    if lens:
        # Lentille de bouche : anneau de trim et cœur lumineux.
        lx = x1 - bw * 0.045
        rx = bw * 0.022
        ry = bh * 0.125
        canvas.ellipse((lx - rx, cy - ry, lx + rx, cy + ry), trim_dark, trim_edge, ow * 0.6)
        canvas.glow_ellipse((lx - rx * 0.62, cy - ry * 0.62, lx + rx * 0.62, cy + ry * 0.62),
                            soft, blur=9.0)
        canvas.ellipse((lx - rx * 0.62, cy - ry * 0.62, lx + rx * 0.62, cy + ry * 0.62),
                       glow, edge, ow * 0.35)
        canvas.ellipse((lx - rx * 0.28, cy - ry * 0.28, lx + rx * 0.28, cy + ry * 0.28),
                       core)
        if gold:
            canvas.ellipse((lx - rx * 0.12, cy - ry * 0.12, lx + rx * 0.12, cy + ry * 0.12),
                           white)
    else:
        canvas.glow_rrect((x1 - bw * 0.047, cy - bh * 0.105, x1 - bw * 0.029, cy + bh * 0.105),
                          bh * 0.01, soft, blur=9.0)
        canvas.rrect((x1 - bw * 0.047, cy - bh * 0.115, x1 - bw * 0.029, cy + bh * 0.115),
                     bh * 0.01, glow, edge, ow * 0.3)
        canvas.rect((x1 - bw * 0.041, cy - bh * 0.075, x1 - bw * 0.035, cy + bh * 0.075), core)
    if tri_slits:
        for sign in (-1.0, 1.0):
            sy = cy + sign * bh * 0.225
            canvas.glow_rrect((x1 - bw * 0.062, sy - bh * 0.018, x1 - bw * 0.046, sy + bh * 0.018),
                              bh * 0.01, soft, blur=9.0)
            canvas.rrect((x1 - bw * 0.062, sy - bh * 0.018, x1 - bw * 0.046, sy + bh * 0.018),
                         bh * 0.01, glow, edge, ow * 0.3)
    if crown:
        canvas.rrect((x1 - bw * 0.060, cy - bh * 0.325, x1 - bw * 0.020, cy - bh * 0.285),
                     bh * 0.014, trim, trim_edge, ow * 0.4)
        canvas.rrect((x1 - bw * 0.060, cy + bh * 0.285, x1 - bw * 0.020, cy + bh * 0.325),
                     bh * 0.014, trim, trim_edge, ow * 0.4)

    return _fit_bbox(canvas.finish(), SIZE, BBOX)


def build(levels: list[int]) -> None:
    for level in levels:
        image = draw_laser_hd(level)
        path = SPRITES / f"laser{level}.png"
        image.save(path, optimize=True)
        print(f"laser{level}.png {image.size} {path.stat().st_size // 1024} Ko")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--levels", nargs="+", type=int, default=list(range(11, 21)))
    args = parser.parse_args()
    build(args.levels)


if __name__ == "__main__":
    main()
