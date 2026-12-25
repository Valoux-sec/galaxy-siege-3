#!/usr/bin/env python3
"""Génère l'art HD original de la tourelle PLASMA (module 36, niveaux 1 à 20).

Le script est déterministe et sans dépendance réseau : il dessine en vectoriel
supersample les 20 canons à plasma (`assets/sprites/plasma1.png` à
`plasma20.png`), tournés vers la droite, sur fond transparent.

Famille graphique : canon à bobines supraconductrices autour d'un rail
d'énergie, chambre à plasma lumineuse dans un boîtier blindé, pinces de bouche
et orbe plasma. Quatre paliers de cinq niveaux :
    1–5   émeraude (boîtier acier-sarcelle, énergie verte)
    6–10  turquoise (boîtier bleu-canard, énergie cyan)
    11–15 violet froid (boîtier indigo, énergie lavande glacée)
    16–20 or/blanc (boîtier graphite, énergie or blanc)
Chaque niveau ajoute des pièces (bobines, ailettes, pods, capteur, embouts)
et des repères de rang, pour vingt signatures visuelles distinctes.

Géométrie : image 1024 x 1024, art calé dans une boîte opaque de 960 à 975 px
de large et de rapport hauteur/largeur 0,385 à 0,47. Le moteur en déduit le
pivot : largeur visible 60 px, bouche à 46 px, arrière à -14 px.

Usage :
    python tools/build_plasma_kit.py
    python tools/build_plasma_kit.py --only 1 5 20
"""
from __future__ import annotations

import argparse
import hashlib
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
SPRITES = ROOT / "assets" / "sprites"

SIZE = 1024
SS = 2
CY = 512.0
MAX_LEVEL = 20

OUTLINE = (8, 13, 22, 255)
WHITE = (250, 255, 253, 255)


def _c(r, g, b):
    return (r, g, b, 255)


# Palettes par palier : le corps reste un acier sombre, les plaques et
# l'énergie portent la couleur du palier.
PALETTES = {
    1: {
        "name": "emeraude",
        "body_deep": _c(8, 30, 36), "body_dark": _c(14, 52, 60),
        "body": _c(22, 78, 86), "body_light": _c(38, 116, 118),
        "body_hi": _c(104, 190, 184),
        "plate": _c(18, 74, 68), "plate_hi": _c(70, 168, 138),
        "accent": _c(30, 194, 124), "accent_hi": _c(132, 255, 192),
        "accent_lo": _c(10, 102, 68),
        "rail": _c(58, 92, 98), "rail_hi": _c(148, 196, 196),
        "energy_lo": _c(10, 118, 74), "energy": _c(56, 250, 146),
        "energy_core": _c(226, 255, 236),
        "glow": (48, 255, 148), "swirl": _c(190, 255, 214),
    },
    2: {
        "name": "turquoise",
        "body_deep": _c(7, 27, 40), "body_dark": _c(14, 48, 68),
        "body": _c(22, 72, 100), "body_light": _c(38, 108, 138),
        "body_hi": _c(112, 188, 214),
        "plate": _c(16, 72, 92), "plate_hi": _c(84, 178, 200),
        "accent": _c(34, 204, 214), "accent_hi": _c(166, 250, 255),
        "accent_lo": _c(12, 104, 132),
        "rail": _c(56, 94, 112), "rail_hi": _c(154, 208, 224),
        "energy_lo": _c(10, 108, 108), "energy": _c(74, 246, 224),
        "energy_core": _c(232, 255, 252),
        "glow": (64, 244, 226), "swirl": _c(196, 255, 250),
    },
    3: {
        "name": "violet_froid",
        "body_deep": _c(16, 12, 40), "body_dark": _c(30, 24, 70),
        "body": _c(48, 40, 104), "body_light": _c(74, 64, 146),
        "body_hi": _c(158, 148, 228),
        "plate": _c(42, 34, 96), "plate_hi": _c(136, 116, 226),
        "accent": _c(140, 108, 255), "accent_hi": _c(214, 196, 255),
        "accent_lo": _c(72, 48, 170),
        "rail": _c(70, 66, 112), "rail_hi": _c(178, 170, 236),
        "energy_lo": _c(70, 46, 176), "energy": _c(166, 138, 255),
        "energy_core": _c(244, 238, 255),
        "glow": (156, 126, 255), "swirl": _c(224, 212, 255),
    },
    4: {
        "name": "or_blanc",
        "body_deep": _c(9, 16, 26), "body_dark": _c(20, 34, 52),
        "body": _c(34, 54, 80), "body_light": _c(58, 86, 116),
        "body_hi": _c(156, 190, 220),
        "plate": _c(30, 46, 66), "plate_hi": _c(146, 174, 200),
        "accent": _c(214, 160, 46), "accent_hi": _c(255, 232, 150),
        "accent_lo": _c(118, 80, 20),
        "rail": _c(66, 76, 92), "rail_hi": _c(176, 196, 214),
        "energy_lo": _c(148, 98, 22), "energy": _c(255, 214, 116),
        "energy_core": _c(255, 250, 226),
        "glow": (255, 214, 120), "swirl": _c(255, 242, 190),
    },
}


def palette_for(level: int) -> dict:
    return PALETTES[(level - 1) // 5 + 1]


def _mix(color_a, color_b, t):
    return tuple(int(round(color_a[i] + (color_b[i] - color_a[i]) * t)) for i in range(3)) + (255,)


class PlasmaCanvas:
    """Toile RGBA supersample : coordonnées en pixels de dessin (1024)."""

    def __init__(self):
        self.width = SIZE * SS
        self.image = Image.new("RGBA", (self.width, self.width), (0, 0, 0, 0))
        self.draw = ImageDraw.Draw(self.image)

    @staticmethod
    def _s(value: float) -> int:
        return int(round(value * SS))

    def _box(self, box):
        return [self._s(box[0]), self._s(box[1]), self._s(box[2]), self._s(box[3])]

    def _pts(self, points):
        return [(self._s(x), self._s(y)) for x, y in points]

    def rrect(self, box, radius, fill, outline=None, width=0.0):
        self.draw.rounded_rectangle(
            self._box(box), radius=max(0, self._s(radius)), fill=fill,
            outline=outline, width=max(1, self._s(width)) if outline is not None else 0)

    def poly(self, points, fill, outline=None, width=0.0):
        self.draw.polygon(self._pts(points), fill=fill)
        if outline is not None and width > 0.0:
            scaled = self._pts(points)
            self.draw.line(scaled + [scaled[0]], fill=outline, width=max(1, self._s(width)), joint="curve")

    def ellipse(self, box, fill, outline=None, width=0.0):
        self.draw.ellipse(
            self._box(box), fill=fill, outline=outline,
            width=max(1, self._s(width)) if outline is not None else 0)

    def circle(self, cx, cy, radius, fill, outline=None, width=0.0):
        self.ellipse((cx - radius, cy - radius, cx + radius, cy + radius), fill, outline, width)

    def line(self, points, fill, width, closed=False):
        scaled = self._pts(points)
        if closed:
            scaled = scaled + [scaled[0]]
        self.draw.line(scaled, fill=fill, width=max(1, self._s(width)), joint="curve")

    def arc(self, box, start, end, fill, width):
        self.draw.arc(self._box(box), start=start, end=end, fill=fill, width=max(1, self._s(width)))

    def _composite(self, piece: Image.Image, dx: int, dy: int):
        x0 = max(0, dx)
        y0 = max(0, dy)
        x1 = min(self.width, dx + piece.width)
        y1 = min(self.width, dy + piece.height)
        if x1 <= x0 or y1 <= y0:
            return
        if (x0, y0, x1, y1) != (dx, dy, dx + piece.width, dy + piece.height):
            piece = piece.crop((x0 - dx, y0 - dy, x1 - dx, y1 - dy))
        self.image.alpha_composite(piece, (x0, y0))

    def glow_ellipse(self, cx, cy, rx, ry, rgb, alpha=120, blur=14.0):
        pad = max(rx, ry) + blur * 3.0 + 6.0
        px = int(math.ceil(pad))
        local = Image.new("RGBA", (px * 2 * SS, px * 2 * SS), (0, 0, 0, 0))
        ImageDraw.Draw(local).ellipse(
            ((px - rx) * SS, (px - ry) * SS, (px + rx) * SS, (px + ry) * SS),
            fill=(rgb[0], rgb[1], rgb[2], int(alpha)))
        local = local.filter(ImageFilter.GaussianBlur(blur * SS))
        dx = int(round((cx - px) * SS))
        dy = int(round((cy - px) * SS))
        self._composite(local, dx, dy)

    def glow_rrect(self, box, radius, rgb, alpha=120, blur=12.0):
        x0, y0, x1, y1 = box
        pad = blur * 3.0 + 6.0
        w = (x1 - x0) + 2.0 * pad
        h = (y1 - y0) + 2.0 * pad
        local = Image.new("RGBA", (max(1, int(math.ceil(w * SS))), max(1, int(math.ceil(h * SS)))), (0, 0, 0, 0))
        ld = ImageDraw.Draw(local)
        left = pad * SS
        top = pad * SS
        right = left + (x1 - x0) * SS
        bottom = top + (y1 - y0) * SS
        ld.rounded_rectangle((left, top, right, bottom), radius=max(0, radius * SS),
                             fill=(rgb[0], rgb[1], rgb[2], int(alpha)))
        local = local.filter(ImageFilter.GaussianBlur(blur * SS))
        dx = int(round((x0 - pad) * SS))
        dy = int(round((y0 - pad) * SS))
        self._composite(local, dx, dy)


def spec_for(level: int) -> dict:
    """Paramètres de dessin d'un niveau ; chaque niveau ajoute des pièces."""
    level = max(1, min(MAX_LEVEL, int(level)))
    tier = (level - 1) // 5 + 1
    p = (level - 1) % 5
    coils = min(6, 2 + (level - 1) // 2)
    # Hauteur du boîtier et des ailettes : croissance régulière sur les 20
    # niveaux pour garder un dessin non étiré (rapport 0,39 à 0,47).
    hh = 142.0 + (level - 1) * 0.35                         # demi-hauteur du boîtier
    fin_h = 48.0 + (level - 1) * 1.9                        # hauteur des ailettes
    fin_count = min(4, 1 + (tier - 1) + (1 if p >= 2 else 0))
    orb_r = 80.0 + (tier - 1) * 3.0 + p * 2.0               # rayon de la chambre
    rail_half = 30.0 + tier * 2.0                           # demi-écartement des rails
    coil_hh = 58.0 + tier * 6.0 + (p % 2) * 4.0             # demi-hauteur des bobines
    coil_hw = 14.0 + tier * 2.0                             # demi-largeur des bobines
    muzzle_h = 48.0 + tier * 3.0 + p * 2.0
    orb_tip = 14.0 + tier * 2.0 + p                         # rayon de l'orbe de bouche
    pod_h = (18.0 + tier * 5.0 + p * 2.0) if level >= 4 else 0.0
    return {
        "level": level, "tier": tier, "p": p, "coils": coils, "hh": hh,
        "fin_h": fin_h, "fin_count": fin_count,
        "fin_bottom_count": 2 if level >= 7 else 1,
        "orb_r": orb_r, "bezel": orb_r + 14.0, "rail_half": rail_half,
        "coil_hh": coil_hh, "coil_hw": coil_hw, "muzzle_h": muzzle_h,
        "orb_tip": orb_tip, "pod_h": pod_h, "pips": p + 1,
        "injector": level >= 6, "sensor": tier >= 3,
        "ornate_prongs": tier >= 3, "gold_caps": tier >= 4,
        "outline": 7.5,
    }


def _bolt(c: PlasmaCanvas, x, y, r, pal):
    c.circle(x, y, r, pal["plate_hi"], OUTLINE, 3.0)
    c.circle(x - r * 0.28, y - r * 0.28, r * 0.34, pal["body_hi"])


def _draw_fins(c: PlasmaCanvas, spec, pal):
    """Ailettes dorsales et patins ventraux, dessinés derrière le boîtier."""
    cy = CY
    hh = spec["hh"]
    ow = spec["outline"]
    tier = spec["tier"]
    n = spec["fin_count"]
    centers_by_count = {
        1: [172.0],
        2: [152.0, 226.0],
        3: [142.0, 200.0, 258.0],
        4: [136.0, 184.0, 232.0, 280.0],
    }
    centers = centers_by_count[n]
    base_y = cy - hh + 10.0
    for index, bx in enumerate(centers):
        mid = (n - 1) / 2.0
        blade_h = spec["fin_h"] * (1.0 - 0.10 * abs(index - mid))
        top_y = cy - hh - 8.0 - blade_h
        skew = 8.0 + tier * 3.0 + (index % 2) * 5.0
        points = [(bx - 18.0, base_y), (bx + 18.0, base_y),
                  (bx + 6.0 - skew, top_y), (bx - 8.0 - skew, top_y)]
        c.poly(points, pal["body_light"], OUTLINE, ow * 0.8)
        # Reflet sur l'arête gauche et capuchon coloré.
        c.line([(bx - 12.0, base_y - 8.0), (bx - 4.0 - skew, top_y + 12.0)],
               pal["body_hi"], 4.0)
        cap_y = top_y
        cap_pts = [(bx + 6.0 - skew, cap_y), (bx - 8.0 - skew, cap_y),
                   (bx - 6.0 - skew * 0.74, cap_y + 16.0), (bx + 3.0 - skew * 0.74, cap_y + 16.0)]
        c.poly(cap_pts, pal["accent"] if tier >= 2 else pal["accent_lo"], OUTLINE, 3.0)
        if tier >= 4:
            c.line([(bx - 3.0 - skew, cap_y + 5.0), (bx - 4.0 - skew, top_y + 22.0)],
                   pal["accent_hi"], 3.0)
    # Patins ventraux : un au niveau 1-6, deux à partir du niveau 7.
    bottom_centers = [168.0] if spec["fin_bottom_count"] == 1 else [146.0, 286.0]
    for index, bx in enumerate(bottom_centers):
        blade_h = spec["fin_h"] * (0.60 - 0.06 * index)
        bottom_y = cy + hh + 8.0 + blade_h
        skew = 6.0 + tier * 2.0 + index * 4.0
        points = [(bx - 18.0, cy + hh - 10.0), (bx + 18.0, cy + hh - 10.0),
                  (bx - 2.0 + skew, bottom_y), (bx - 14.0 + skew, bottom_y)]
        c.poly(points, pal["body"], OUTLINE, ow * 0.8)
        c.line([(bx + 10.0, cy + hh + 10.0), (bx - 3.0 + skew, bottom_y - 10.0)],
               pal["body_hi"], 3.0)
        c.line([(bx - 10.0 + skew, bottom_y - 2.0), (bx + 2.0 + skew, bottom_y - 2.0)],
               pal["accent"], 4.0)


def _draw_pods(c: PlasmaCanvas, spec, pal):
    """Pods capacitifs arrière (niveaux 4+) et capteur dorsal (paliers 3-4)."""
    if spec["pod_h"] <= 0.0:
        return
    cy = CY
    hh = spec["hh"]
    rh = hh - 24.0
    pod_h = spec["pod_h"]
    ow = spec["outline"]
    for sign in (-1.0, 1.0):
        if sign < 0:
            top = cy - rh - pod_h + 10.0
            bottom = cy - rh + 10.0
        else:
            top = cy + rh - 10.0
            bottom = cy + rh + pod_h - 10.0
        c.rrect((44.0, top, 86.0, bottom), 14.0, pal["body"], OUTLINE, ow * 0.8)
        # Bande lumineuse et reflet.
        band_y = top + 9.0 if sign < 0 else bottom - 19.0
        c.rrect((49.0, band_y, 81.0, band_y + 9.0), 4.0, pal["accent"], OUTLINE, 2.5)
        line_x = 54.0
        c.line([(line_x, top + 14.0), (line_x, bottom - 14.0)], pal["body_hi"], 3.0)
    if spec["sensor"]:
        top = cy - hh - 28.0
        c.rrect((300.0, top, 350.0, cy - hh + 10.0), 9.0, pal["body_dark"], OUTLINE, ow * 0.8)
        c.circle(325.0, top + 13.0, 9.0, pal["body_light"], OUTLINE, 3.0)
        c.circle(325.0, top + 13.0, 5.5, pal["energy"])
        c.circle(323.0, top + 11.0, 2.0, pal["energy_core"])


def _draw_rear(c: PlasmaCanvas, spec, pal):
    cy = CY
    hh = spec["hh"]
    rh = hh - 24.0
    ow = spec["outline"]
    # Bloc arrière : radiateur à fentes et réserve d'énergie.
    c.rrect((38.0, cy - rh, 100.0, cy + rh), 16.0, pal["body_dark"], OUTLINE, ow)
    c.rrect((46.0, cy - rh + 9.0, 92.0, cy + rh - 9.0), 11.0, pal["body_deep"], OUTLINE, 3.5)
    # Fentes de ventilation verticales.
    for index in range(3):
        sx = 56.0 + index * 11.0
        c.rrect((sx - 3.0, cy - rh * 0.36, sx + 3.0, cy + rh * 0.36), 3.0, OUTLINE)
        c.line([(sx - 1.0, cy - rh * 0.30), (sx - 1.0, cy + rh * 0.30)],
               pal["body_light"], 1.5)
    # Repères de rang : p+1 pips de la couleur du palier.
    pip_count = spec["pips"]
    for index in range(pip_count):
        px = 51.0 + index * 10.5
        c.rrect((px, cy - rh + 15.0, px + 7.0, cy - rh + 22.0), 2.5,
                pal["accent_hi"], OUTLINE, 2.0)
    # Bande d'accent en bas du bloc arrière.
    c.rrect((50.0, cy + rh - 27.0, 88.0, cy + rh - 19.0), 4.0,
            pal["accent_lo"], OUTLINE, 2.5)
    c.line([(55.0, cy + rh - 23.0), (82.0, cy + rh - 23.0)], pal["accent"], 3.0)
    # Petit évent arrière.
    c.rrect((30.0, cy - 16.0, 42.0, cy + 16.0), 5.0, pal["body_light"], OUTLINE, ow * 0.7)
    c.rrect((31.0, cy - 9.0, 38.0, cy + 9.0), 3.0, pal["energy"])


def _draw_barrel(c: PlasmaCanvas, spec, pal):
    """Rail d'énergie central entre deux poutres acier."""
    cy = CY
    rh = spec["rail_half"]
    ow = spec["outline"]
    # Halo du canal.
    c.glow_rrect((352.0, cy - rh, 948.0, cy + rh), 16.0, pal["glow"], alpha=105, blur=14.0)
    # Creux sombre du canal.
    c.rrect((346.0, cy - rh + 6.0, 944.0, cy + rh - 6.0), 16.0, pal["body_deep"], OUTLINE, 5.0)
    # Colonne d'énergie à trois tons.
    c.rrect((360.0, cy - rh * 0.46, 950.0, cy + rh * 0.46), 12.0, pal["energy_lo"])
    c.rrect((368.0, cy - rh * 0.26, 946.0, cy + rh * 0.26), 8.0, pal["energy"])
    c.rrect((374.0, cy - rh * 0.10, 940.0, cy + rh * 0.10), 4.0, pal["energy_core"])
    # Pulsations lumineuses entre les bobines.
    pulse_positions = [408.0, 520.0, 664.0, 796.0]
    for index, px in enumerate(pulse_positions[:2 + spec["coils"] // 2]):
        rx = 15.0
        ry = rh * 0.34
        c.ellipse((px - rx, cy - ry, px + rx, cy + ry), pal["energy_core"])
        c.ellipse((px - rx * 0.52, cy - ry * 0.62, px + rx * 0.52, cy + ry * 0.62), WHITE)
    # Poutres supérieure et inférieure.
    for sign in (-1.0, 1.0):
        ya = cy + sign * rh - 11.0 if sign < 0 else cy + rh - 11.0
        if sign < 0:
            ya = cy - rh - 11.0
        yb = ya + 22.0
        c.rrect((350.0, ya, 934.0, yb), 7.0, pal["rail"], OUTLINE, 6.0)
    # Reflets et rigoles des poutres.
    c.rrect((360.0, cy - rh - 8.0, 924.0, cy - rh - 2.0), 3.0, pal["rail_hi"])
    c.rrect((360.0, cy + rh + 3.0, 924.0, cy + rh + 8.0), 2.5, pal["body_dark"])
    for sign in (-1.0, 1.0):
        c.rrect((362.0, cy + sign * rh - 1.5, 926.0, cy + sign * rh + 1.5), 1.5,
                pal["accent_lo"])
    for bx in (376.0, 884.0, 910.0):
        for sign in (-1.0, 1.0):
            _bolt(c, bx, cy + sign * rh, 5.0, pal)


def _draw_housing(c: PlasmaCanvas, spec, pal):
    cy = CY
    hh = spec["hh"]
    ow = spec["outline"]
    x0, x1, cut = 84.0, 368.0, 40.0
    top, bottom = cy - hh, cy + hh
    body = [(x0, top + cut), (x0 + cut, top), (x1 - cut, top), (x1, top + cut),
            (x1, bottom - cut), (x1 - cut, bottom), (x0 + cut, bottom),
            (x0, bottom - cut)]
    c.poly(body, pal["body"], OUTLINE, ow)
    # Plaque de blindage supérieure et inférieure.
    c.rrect((108.0, top + 9.0, 342.0, top + 25.0), 6.0, pal["body_light"], OUTLINE, 3.5)
    c.line([(118.0, top + 14.0), (330.0, top + 14.0)], pal["body_hi"], 3.0)
    c.rrect((108.0, bottom - 25.0, 342.0, bottom - 9.0), 6.0, pal["body_dark"], OUTLINE, 3.5)
    c.line([(122.0, bottom - 16.0), (328.0, bottom - 16.0)], pal["accent_lo"], 4.0)
    # Face avant gauche : chanfrein clair et ombre basse.
    c.poly([(x0 + 7.0, top + cut + 6.0), (x0 + 20.0, top + cut + 20.0),
            (x0 + 20.0, bottom - cut - 20.0), (x0 + 7.0, bottom - cut - 6.0)],
           pal["body_light"])
    c.poly([(x0 + cut + 14.0, bottom - 7.0), (x1 - cut - 14.0, bottom - 7.0),
            (x1 - cut - 26.0, bottom - 20.0), (x0 + cut + 26.0, bottom - 20.0)],
           pal["body_dark"])
    # Bandeau avant droit et fente d'énergie.
    c.rrect((330.0, cy - hh * 0.56, 360.0, cy + hh * 0.56), 8.0, pal["body_dark"], OUTLINE, 4.0)
    c.rrect((337.0, cy - hh * 0.34, 353.0, cy + hh * 0.34), 6.0, pal["accent_lo"], OUTLINE, 2.5)
    c.rrect((342.0, cy - hh * 0.22, 348.0, cy + hh * 0.22), 3.0, pal["accent_hi"])
    # Plaque d'accent en coin (grandit avec le palier).
    arm = 30.0 + spec["tier"] * 6.0 + spec["p"] * 2.0
    c.poly([(x0 + cut + 12.0, top + 28.0), (x0 + cut + 12.0 + arm, top + 28.0),
            (x0 + cut + 12.0 + arm - 12.0, top + 17.0 + 28.0),
            (x0 + cut + 12.0, top + 17.0 + 28.0)],
           pal["accent_lo"], OUTLINE, 2.5)
    # Boulons de coque.
    for bx, by in ((x0 + cut, top + 17.0), (x1 - cut, top + 17.0),
                   (x0 + cut, bottom - 17.0), (x1 - cut, bottom - 17.0),
                   (x0 + 20.0, cy - hh * 0.34), (x0 + 20.0, cy + hh * 0.34)):
        _bolt(c, bx, by, 6.0, pal)


def _draw_chamber(c: PlasmaCanvas, spec, pal):
    cx, cy = 210.0, CY
    bezel = spec["bezel"]
    orb_r = spec["orb_r"]
    ow = spec["outline"]
    # Halo du plasma sur le boîtier.
    c.glow_ellipse(cx, cy, bezel * 1.20, bezel * 1.20, pal["glow"], alpha=85, blur=18.0)
    # Lunette métallique.
    c.circle(cx, cy, bezel, pal["body_dark"], OUTLINE, ow)
    c.circle(cx, cy, bezel - 9.0, pal["body_light"], OUTLINE, 3.5)
    c.arc((cx - bezel + 5.0, cy - bezel + 5.0, cx + bezel - 5.0, cy + bezel - 5.0),
          196, 268, pal["body_hi"], 4.5)
    for index in range(8):
        angle = math.radians(index * 45.0 + 22.5)
        _bolt(c, cx + math.cos(angle) * (bezel - 11.0),
              cy + math.sin(angle) * (bezel - 11.0), 5.0, pal)
    # Creux intérieur.
    c.circle(cx, cy, orb_r + 6.0, pal["body_deep"], OUTLINE, 4.0)
    # Orbe de plasma : dégradé concentrique et éclat spéculaire.
    c.circle(cx, cy, orb_r, pal["energy_lo"])
    c.circle(cx, cy, orb_r * 0.89, _mix(pal["energy_lo"], pal["energy"], 0.55))
    c.circle(cx - orb_r * 0.03, cy - orb_r * 0.03, orb_r * 0.73, pal["energy"])
    c.circle(cx - orb_r * 0.05, cy - orb_r * 0.05, orb_r * 0.54,
             _mix(pal["energy"], pal["energy_core"], 0.38))
    c.circle(cx - orb_r * 0.07, cy - orb_r * 0.07, orb_r * 0.35,
             _mix(pal["energy"], pal["energy_core"], 0.78))
    c.circle(cx - orb_r * 0.08, cy - orb_r * 0.08, orb_r * 0.17, pal["energy_core"])
    # Tourbillons internes (arcs clairs).
    swirl_r = orb_r * 0.80
    c.arc((cx - swirl_r, cy - swirl_r, cx + swirl_r, cy + swirl_r),
          204, 268, pal["swirl"], 5.0)
    c.arc((cx - swirl_r * 0.92, cy - swirl_r * 0.92, cx + swirl_r * 0.92, cy + swirl_r * 0.92),
          16, 72, pal["swirl"], 4.0)
    c.arc((cx - swirl_r * 0.62, cy - swirl_r * 0.62, cx + swirl_r * 0.62, cy + swirl_r * 0.62),
          110, 156, pal["energy_core"], 4.0)
    # Reflet spéculaire.
    c.ellipse((cx - orb_r * 0.58, cy - orb_r * 0.62, cx - orb_r * 0.10, cy - orb_r * 0.34),
              pal["energy_core"])
    c.ellipse((cx - orb_r * 0.44, cy - orb_r * 0.56, cx - orb_r * 0.26, cy - orb_r * 0.46), WHITE)
    # Griffes de maintien de la chambre (haut, bas, gauche, droite).
    for sign in (-1.0, 1.0):
        y_edge = cy + sign * orb_r
        c.rrect((cx - 11.0, y_edge - 11.0, cx + 11.0, y_edge + 11.0), 4.5,
                pal["plate_hi"], OUTLINE, 3.5)
        c.line([(cx - 5.0, y_edge - sign * 6.0), (cx + 5.0, y_edge - sign * 6.0)],
               pal["body_hi"], 2.5)
    for sign in (-1.0, 1.0):
        x_edge = cx + sign * orb_r
        c.rrect((x_edge - 9.0, cy - 13.0, x_edge + 9.0, cy + 13.0), 4.5,
                pal["plate_hi"], OUTLINE, 3.5)


def _draw_injector(c: PlasmaCanvas, spec, pal):
    """Bloc injecteur entre le boîtier et le canon (niveau 6+)."""
    if not spec["injector"]:
        return
    cy = CY
    ow = spec["outline"]
    c.rrect((344.0, cy - 42.0, 384.0, cy + 42.0), 12.0, pal["body_dark"], OUTLINE, ow * 0.85)
    c.rrect((352.0, cy - 27.0, 369.0, cy + 27.0), 7.0, pal["energy_lo"], OUTLINE, 3.0)
    c.rrect((356.0, cy - 20.0, 365.0, cy + 20.0), 4.0, pal["energy"])
    c.line([(359.0, cy - 16.0), (359.0, cy + 16.0)], pal["energy_core"], 3.0)
    for sign in (-1.0, 1.0):
        _bolt(c, 376.0, cy + sign * 30.0, 4.5, pal)


def _draw_coils(c: PlasmaCanvas, spec, pal):
    cy = CY
    n = spec["coils"]
    ch = spec["coil_hh"]
    cw = spec["coil_hw"]
    ow = spec["outline"]
    spacing = {2: 112.0, 3: 96.0, 4: 86.0, 5: 80.0, 6: 74.0}[n]
    for index in range(n):
        x = 472.0 + index * spacing
        # Halo de la bobine.
        c.glow_rrect((x - cw, cy - 14.0, x + cw, cy + 14.0), 10.0, pal["glow"],
                     alpha=70, blur=12.0)
        # Corps de la bobine (capsule verticale).
        c.rrect((x - cw, cy - ch, x + cw, cy + ch), cw, pal["body_dark"], OUTLINE, ow * 0.9)
        c.rrect((x - cw + 5.0, cy - ch + 7.0, x + cw - 5.0, cy + ch - 7.0),
                cw - 5.0, pal["body_light"], OUTLINE, 3.0)
        # Enroulements : rainures horizontales.
        groove_y = cy - ch + 20.0
        while groove_y <= cy + ch - 19.0:
            if abs(groove_y - cy) > 15.0:
                c.line([(x - cw + 9.0, groove_y), (x + cw - 9.0, groove_y)],
                       pal["body_dark"], 2.8)
            groove_y += 15.0
        # Reflet vertical gauche.
        c.line([(x - cw + 9.0, cy - ch + 14.0), (x - cw + 9.0, cy + ch - 14.0)],
               pal["body_hi"], 3.0)
        # Bande d'énergie du palier.
        c.rrect((x - cw + 3.0, cy - 11.0, x + cw - 3.0, cy + 11.0), 6.0,
                pal["accent"], OUTLINE, 3.0)
        c.rrect((x - cw + 8.0, cy - 5.0, x + cw - 8.0, cy + 5.0), 4.0, pal["accent_hi"])
        c.line([(x - cw + 10.0, cy), (x + cw - 10.0, cy)], pal["energy_core"], 2.0)
        # Boulons haut et bas.
        for sign in (-1.0, 1.0):
            _bolt(c, x, cy + sign * (ch - 13.0), 4.5, pal)


def _prong(side, length, thickness, lift):
    """Pince de bouche (side=-1 haut, +1 bas), orientée vers la droite."""
    cy = CY
    return [
        (944.0, cy + side * (thickness * 0.55)),
        (980.0, cy + side * (thickness * 0.86)),
        (944.0 + length, cy + side * (thickness * 0.36 + lift)),
        (944.0 + length - 10.0, cy + side * (thickness * 0.08 + lift)),
        (960.0, cy + side * (thickness * 0.22)),
    ]


def _draw_muzzle(c: PlasmaCanvas, spec, pal):
    cy = CY
    ow = spec["outline"]
    mh = spec["muzzle_h"]
    orb_tip = spec["orb_tip"]
    tier = spec["tier"]
    p = spec["p"]
    # Collier de bouche.
    c.rrect((896.0, cy - (mh - 4.0), 948.0, cy + (mh - 4.0)), 15.0,
            pal["body"], OUTLINE, ow)
    c.rrect((904.0, cy - (mh - 16.0), 918.0, cy + (mh - 16.0)), 7.0,
            pal["accent_lo"], OUTLINE, 3.0)
    c.line([(911.0, cy - (mh - 24.0)), (911.0, cy + (mh - 24.0))], pal["accent_hi"], 3.5)
    for sign in (-1.0, 1.0):
        _bolt(c, 932.0, cy + sign * (mh - 22.0), 5.5, pal)
    # Bloc de bouche.
    c.rrect((934.0, cy - (mh - 15.0), 970.0, cy + (mh - 15.0)), 10.0,
            pal["body_dark"], OUTLINE, ow * 0.95)
    for sign in (-1.0, 1.0):
        c.rrect((944.0, cy + sign * (mh - 30.0) - 5.0, 960.0,
                 cy + sign * (mh - 30.0) + 5.0), 4.0, pal["body_deep"], OUTLINE, 2.5)
    # Canon émetteur et orbe.
    c.rrect((952.0, cy - 11.0, 978.0, cy + 11.0), 5.5, pal["body_light"], OUTLINE, 4.0)
    orb_cx = 974.0 + (1.0 if tier >= 3 else 0.0)
    c.glow_ellipse(orb_cx, cy, orb_tip * 1.85, orb_tip * 1.85, pal["glow"], alpha=155, blur=12.0)
    c.circle(orb_cx, cy, orb_tip, pal["energy_lo"])
    c.circle(orb_cx - 1.0, cy - 1.0, orb_tip * 0.80, pal["energy"])
    c.circle(orb_cx - 2.0, cy - 2.0, orb_tip * 0.52,
             _mix(pal["energy"], pal["energy_core"], 0.66))
    c.circle(orb_cx - 2.0, cy - 2.0, orb_tip * 0.26, pal["energy_core"])
    c.circle(orb_cx - orb_tip * 0.34, cy - orb_tip * 0.40, max(2.0, orb_tip * 0.18), WHITE)
    # Pinces principales (haut et bas).
    prong_h = 44.0 + tier * 4.0 + p * 2.0
    prong_w = 20.0 + tier * 1.5
    prong_lift = 4.0 + p * 1.5
    for side in (-1.0, 1.0):
        c.poly(_prong(side, 58.0, prong_h, prong_lift), pal["body_light"], OUTLINE, ow * 0.9)
        # Reflet sur l'arête extérieure.
        c.line([(956.0, cy + side * prong_h * 0.66),
                (992.0, cy + side * (prong_h * 0.36 + prong_lift))],
               pal["body_hi"], 3.5)
        # Griffe secondaire (paliers 3-4).
        if spec["ornate_prongs"]:
            extra = _prong(side, 46.0, prong_w + 8.0, prong_lift + 14.0)
            c.poly(extra, pal["body"], OUTLINE, ow * 0.8)
        # Pointe colorée.
        tip_color = pal["accent_hi"] if spec["gold_caps"] else pal["accent"]
        tip = [(982.0, cy + side * (prong_h * 0.80)),
               (1000.0, cy + side * (prong_h * 0.34 + prong_lift)),
               (986.0, cy + side * (prong_h * 0.16 + prong_lift)),
               (976.0, cy + side * (prong_h * 0.42))]
        c.poly(tip, tip_color, OUTLINE, 3.0)


def paint(level: int) -> PlasmaCanvas:
    spec = spec_for(level)
    pal = palette_for(level)
    c = PlasmaCanvas()
    _draw_fins(c, spec, pal)
    _draw_pods(c, spec, pal)
    _draw_rear(c, spec, pal)
    _draw_barrel(c, spec, pal)
    _draw_housing(c, spec, pal)
    _draw_chamber(c, spec, pal)
    _draw_injector(c, spec, pal)
    _draw_coils(c, spec, pal)
    _draw_muzzle(c, spec, pal)
    return c


def _fit_bbox(image_ss: Image.Image, level: int) -> tuple[Image.Image, dict]:
    """Recadre l'art sur son empreinte puis le cale dans la boîte cible.

    La boîte garde un rapport hauteur/largeur entre 0,385 et 0,47 : la bouche,
    l'arrière et la hauteur visible restent dans le gabarit commun des
    tourelles HD (60 px visibles, bouche 46 px, arrière -14 px).
    """
    arr = np.array(image_ss)
    alpha = arr[:, :, 3]
    ys, xs = np.where(alpha > 64)
    if len(xs) == 0:
        raise SystemExit("rendu vide")
    x0, y0 = int(xs.min()), int(ys.min())
    x1, y1 = int(xs.max()) + 1, int(ys.max()) + 1
    crop = image_ss.crop((x0, y0, x1, y1))
    painted_w = (x1 - x0) / float(SS)
    painted_h = (y1 - y0) / float(SS)
    painted_ratio = painted_h / max(1.0, painted_w)
    target_ratio = max(0.385, min(0.47, painted_ratio))
    width = int(round(960.0 + (level * 7) % 16))
    height = int(round(width * target_ratio))
    resized = crop.resize((width, height), Image.Resampling.LANCZOS)
    canvas = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    tx = int(round(30.0 + (level * 5) % 9))
    ty = int(round(CY - height / 2.0))
    canvas.alpha_composite(resized, (tx, ty))
    data = np.array(canvas)
    # Les traînées de halo très faibles (alpha < 32) sont coupées : elles
    # formaient de petits îlots détachés après le rééchantillonnage.
    data[data[:, :, 3] < 32] = 0
    final = Image.fromarray(data, "RGBA")
    metrics = {
        "painted_w": round(painted_w, 1),
        "painted_h": round(painted_h, 1),
        "painted_ratio": round(painted_ratio, 4),
        "target_ratio": round(target_ratio, 4),
        "width": width,
        "height": height,
        "x": tx,
        "y": ty,
    }
    return final, metrics


def build_level(level: int) -> tuple[Image.Image, dict]:
    canvas = paint(level)
    image, metrics = _fit_bbox(canvas.image, level)
    return image, metrics


def main(argv=None) -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--only", nargs="+", type=int, default=None,
                        help="ne générer que ces niveaux (1 à 20)")
    args = parser.parse_args(argv)
    levels = args.only or list(range(1, MAX_LEVEL + 1))
    for level in levels:
        if level < 1 or level > MAX_LEVEL:
            raise SystemExit("niveau hors plage : %d" % level)
        image, metrics = build_level(level)
        path = SPRITES / f"plasma{level}.png"
        image.save(path, optimize=True)
        digest = hashlib.sha256(path.read_bytes()).hexdigest()[:12]
        print(f"plasma{level}.png {image.size} bbox={metrics['width']}x{metrics['height']}"
              f" ratio={metrics['target_ratio']:.4f} (dessin {metrics['painted_ratio']:.4f})"
              f" pos=({metrics['x']},{metrics['y']}) sha={digest}")


if __name__ == "__main__":
    main()
