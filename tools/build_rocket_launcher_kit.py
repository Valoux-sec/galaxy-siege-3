#!/usr/bin/env python3
"""Génère le kit graphique HD du lance-roquettes (module 30, niveaux 1 à 20).

Le script est déterministe et sans dépendance réseau : il redessine en vectoriel
les 20 roquettes (`roquette_niveau1.png` à `roquette_niveau20.png`), leurs
20 boîtiers de lancement (`roquette_base.png` pour le niveau 1 puis
`roquette_base2.png` à `roquette_base20.png`) et la flamme plasma commune
(`roquette_flamme.png`). Il écrit aussi les planches de contrôle dans
`docs/renders/rockets/`.

Style : boîtier acier bleu nuit à coins biseautés, contours navy épais,
coque rouge sombre et énergie cyan, accents orange (paliers 1 à 7), acier/cyan
(paliers 8 à 14) puis or/cyan (paliers 15 à 20) — le même langage visuel que
les tourelles 60/61/62 et les châssis de modules.

Usage :
    python tools/build_rocket_launcher_kit.py
    python tools/build_rocket_launcher_kit.py --no-previews
    python tools/build_rocket_launcher_kit.py --out <dossier>
"""
from __future__ import annotations

import argparse
import hashlib
import json
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parent.parent
SPRITES = ROOT / "assets" / "sprites"
PREVIEWS = ROOT / "docs" / "renders" / "rockets"
FONT_PATH = ROOT / "assets" / "fonts" / "DaysOne-Regular.ttf"

SS = 2
SIZE = 1024
W = SIZE * SS
MAX_LEVEL = 20
TIER_START = {1: 1, 2: 8, 3: 15}


def rgba(color, alpha=255):
    return (color[0], color[1], color[2], int(alpha))


OUTLINE = rgba((8, 13, 24))
NAVY_RECESS = rgba((7, 13, 25))
NAVY_DEEP = rgba((4, 8, 16))
STEEL_DEEP = rgba((13, 23, 40))
STEEL_DARK = rgba((23, 40, 65))
STEEL = rgba((40, 66, 99))
STEEL_MID = rgba((56, 88, 124))
STEEL_LIGHT = rgba((88, 126, 162))
STEEL_HI = rgba((142, 183, 216))
STEEL_PALE = rgba((212, 234, 250))
CRIMSON_DEEP = rgba((56, 10, 16))
CRIMSON_DARK = rgba((108, 19, 25))
CRIMSON = rgba((168, 32, 32))
CRIMSON_MID = rgba((210, 55, 42))
CRIMSON_HI = rgba((248, 105, 68))
CRIMSON_PALE = rgba((255, 176, 128))
ORANGE_LO = rgba((138, 52, 12))
ORANGE = rgba((232, 113, 28))
ORANGE_HI = rgba((255, 183, 84))
ORANGE_PALE = rgba((255, 226, 166))
GOLD_LO = rgba((118, 76, 16))
GOLD = rgba((202, 148, 40))
GOLD_HI = rgba((252, 218, 130))
GOLD_PALE = rgba((255, 244, 196))
CYAN_LO = rgba((10, 92, 128))
CYAN = rgba((36, 184, 224))
CYAN_HI = rgba((142, 234, 255))
CYAN_PALE = rgba((218, 250, 255))
AMBER = rgba((255, 188, 72))
AMBER_HI = rgba((255, 238, 186))
WHITE = rgba((246, 252, 255))


PALETTES = {
    1: {
        "accent": ORANGE, "accent_hi": ORANGE_HI, "accent_lo": ORANGE_LO,
        "accent_pale": ORANGE_PALE, "energy": AMBER, "energy_hi": AMBER_HI,
        "energy_lo": rgba((156, 76, 18)), "energy_glow": AMBER,
        "cap": STEEL_MID, "cap_hi": STEEL_HI, "cap_lo": STEEL_DARK,
        "bezel": STEEL_LIGHT,
    },
    2: {
        "accent": CYAN, "accent_hi": CYAN_HI, "accent_lo": CYAN_LO,
        "accent_pale": CYAN_PALE, "energy": CYAN, "energy_hi": CYAN_HI,
        "energy_lo": CYAN_LO, "energy_glow": CYAN,
        "cap": STEEL_MID, "cap_hi": STEEL_HI, "cap_lo": STEEL_DARK,
        "bezel": CYAN,
    },
    3: {
        "accent": GOLD, "accent_hi": GOLD_HI, "accent_lo": GOLD_LO,
        "accent_pale": GOLD_PALE, "energy": CYAN, "energy_hi": CYAN_HI,
        "energy_lo": CYAN_LO, "energy_glow": CYAN,
        "cap": GOLD, "cap_hi": GOLD_HI, "cap_lo": GOLD_LO,
        "bezel": GOLD,
    },
}


def tier_for(level):
    if level <= 7:
        return 1
    if level <= 14:
        return 2
    return 3


def palette_for(level):
    return PALETTES[tier_for(level)]


def lerp_color(a, b, t):
    return tuple(int(round(a[i] + (b[i] - a[i]) * t)) for i in range(4))


def lerp(a, b, t):
    return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)


def scale_pts(pts, center, factor):
    return [(center[0] + (x - center[0]) * factor,
             center[1] + (y - center[1]) * factor) for x, y in pts]


def centroid(pts):
    return (sum(p[0] for p in pts) / len(pts), sum(p[1] for p in pts) / len(pts))


def octagon(cx, cy, r):
    k = r * 0.41421356
    return [(cx - k, cy - r), (cx + k, cy - r), (cx + r, cy - k),
            (cx + r, cy + k), (cx + k, cy + r), (cx - k, cy + r),
            (cx - r, cy + k), (cx - r, cy - k)]


def diamond(cx, cy, rx, ry):
    return [(cx - rx, cy), (cx, cy - ry), (cx + rx, cy), (cx, cy + ry)]


class Painter:
    """Toile RGBA supersamplée ; les coordonnées sont dans l'espace logique."""

    def __init__(self, image=None, ox=0.0, oy=0.0, unit=1.0):
        self.img = image if image is not None else Image.new("RGBA", (W, W), (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.img)
        self.ox = ox
        self.oy = oy
        self.unit = unit

    def pt(self, p):
        return (int(round((self.ox + p[0] * self.unit) * SS)),
                int(round((self.oy + p[1] * self.unit) * SS)))

    def pts(self, pts):
        return [self.pt(p) for p in pts]

    def width(self, value):
        return max(1, int(round(value * self.unit * SS)))

    def poly(self, pts, fill):
        self.d.polygon(self.pts(pts), fill=fill)

    def line(self, pts, fill, width, closed=False):
        sp = self.pts(pts)
        if closed:
            sp = sp + [sp[0]]
        self.d.line(sp, fill=fill, width=self.width(width), joint="curve")

    def outline(self, pts, color=OUTLINE, width=1.0):
        if width > 0.0:
            self.line(pts, color, width, closed=True)

    def shape(self, pts, fill, outline=OUTLINE, width=1.0):
        self.poly(pts, fill)
        if outline is not None and width > 0.0:
            self.outline(pts, outline, width)

    def ellipse(self, cx, cy, rx, ry, fill, outline=None, width=0.0):
        box = [self.pt((cx - rx, cy - ry)), self.pt((cx + rx, cy + ry))]
        self.d.ellipse(box, fill=fill)
        if outline is not None and width > 0.0:
            self.d.ellipse(box, outline=outline, width=self.width(width))

    def circle(self, cx, cy, r, fill, outline=None, width=0.0):
        self.ellipse(cx, cy, r, r, fill, outline, width)

    def rrect(self, x0, y0, x1, y1, radius, fill, outline=None, width=0.0):
        box = [self.pt((x0, y0)), self.pt((x1, y1))]
        rad = max(0, int(round(radius * self.unit * SS)))
        self.d.rounded_rectangle(box, radius=rad, fill=fill)
        if outline is not None and width > 0.0:
            self.d.rounded_rectangle(box, radius=rad, outline=outline,
                                     width=self.width(width))

    def masked(self, pts, paint, outline=OUTLINE, width=1.0):
        """Remplit une silhouette via un peintre clippé, puis trace son contour."""
        mask = Image.new("L", (W, W), 0)
        ImageDraw.Draw(mask).polygon(self.pts(pts), fill=255)
        layer = Image.new("RGBA", (W, W), (0, 0, 0, 0))
        child = Painter(layer, self.ox, self.oy, self.unit)
        paint(child)
        alpha = ImageChops.multiply(layer.getchannel("A"), mask)
        layer.putalpha(alpha)
        self.img.alpha_composite(layer)
        if outline is not None and width > 0.0:
            self.outline(pts, outline, width)

    def glow(self, cx, cy, rx, ry, color, alpha=150, blur=8.0):
        """Halo doux local, sans déborder de la toile."""
        px = (self.ox + cx * self.unit) * SS
        py = (self.oy + cy * self.unit) * SS
        prx = rx * self.unit * SS
        pry = ry * self.unit * SS
        pb = max(0.5, blur * self.unit * SS)
        rad = int(max(prx, pry) + 3.0 * pb + 2)
        local = Image.new("RGBA", (rad * 2, rad * 2), (0, 0, 0, 0))
        ImageDraw.Draw(local).ellipse(
            (rad - prx, rad - pry, rad + prx, rad + pry),
            fill=rgba(color, alpha))
        local = local.filter(ImageFilter.GaussianBlur(pb))
        dest_x = int(round(px - rad))
        dest_y = int(round(py - rad))
        sx0 = max(0, -dest_x)
        sy0 = max(0, -dest_y)
        dx0 = max(0, dest_x)
        dy0 = max(0, dest_y)
        cw = min(local.width - sx0, self.img.width - dx0)
        ch = min(local.height - sy0, self.img.height - dy0)
        if cw > 0 and ch > 0:
            piece = local.crop((sx0, sy0, sx0 + cw, sy0 + ch))
            self.img.alpha_composite(piece, (dx0, dy0))

    def finish(self):
        return self.img.resize((SIZE, SIZE), Image.LANCZOS)


def rivet(p, x, y, r=4.0, light=STEEL_PALE, dark=STEEL_DARK, edge=OUTLINE):
    p.circle(x, y, r, dark, edge, 1.6)
    p.circle(x - r * 0.18, y - r * 0.18, r * 0.55, light, None, 0.0)
    p.circle(x + r * 0.2, y + r * 0.2, r * 0.28, rgba((255, 255, 255), 150), None, 0.0)


def specular(p, x0, y0, x1, y1, color, width=4.0):
    p.line([(x0, y0), (x1, y1)], color, width)
    r = width * 0.5
    p.circle(x0, y0, r, color)
    p.circle(x1, y1, r, color)


BAND_FRACTIONS = {
    1: [0.52],
    2: [0.34, 0.66],
    3: [0.26, 0.5, 0.72],
    4: [0.2, 0.39, 0.58, 0.76],
    5: [0.16, 0.31, 0.46, 0.61, 0.76],
    6: [0.12, 0.25, 0.38, 0.51, 0.64, 0.76],
}


def rocket_spec(level):
    """Paramètres de dessin d'une roquette ; chaque niveau ajoute des pièces."""
    level = max(1, min(MAX_LEVEL, int(level)))
    tier = tier_for(level)
    p = level - TIER_START[tier]
    tip = 900.5 + (level - 1) * 4.0
    if tier == 1:
        h = 45.0 + p * 2.4
        reach = 92.0 + p * 3.2
        nose_len = 175.0 + 20.0 + p * 6.0 + (level % 2) * 4.0
    elif tier == 2:
        h = 58.0 + p * 2.0
        reach = 112.0 + p * 3.2
        nose_len = 175.0 + 40.0 + p * 6.0 + (level % 2) * 4.0
    else:
        h = 68.0 + p * 2.6
        reach = 132.0 + p * 4.2
        nose_len = 175.0 + 60.0 + p * 6.0 + (level % 2) * 4.0
    rear = 126.0 + (tier - 1) * 4.0
    nb = tip - nose_len
    band_count = min(6, 1 + (level - 1) // 2)
    if tier == 1:
        band_kinds = [("orange" if i % 2 == 0 else "steel") for i in range(6)]
    elif tier == 2:
        band_kinds = ["cyan", "steel", "cyan", "gold", "cyan", "steel"]
    else:
        band_kinds = ["gold", "cyan", "gold", "steel", "gold", "cyan"]
    return {
        "level": level, "tier": tier, "p": p, "tip": tip, "nb": nb,
        "rear": rear, "h": h, "reach": reach, "nose_len": nose_len,
        "left": 34.0,
        "bands": BAND_FRACTIONS[band_count],
        "band_kinds": band_kinds[:band_count],
        "mid_core": level >= 10,
        "conduit": level >= 8,
        "canards": level >= 4,
        "twin_canard": level >= 13,
        "pods": level >= 11,
        "blades": level >= 16,
        "armor_plate": level >= 6,
        "spine": level >= 15,
        "hazard": level >= 5 and level % 2 == 1,
        "vents": min(5, 2 + (level - 1) // 4),
        "seams": 1 + p // 2 + tier,
        "nozzles": 1 if tier == 1 else (2 if tier == 2 else 3),
        "cap_frac": 0.66 if tier == 1 else (0.62 if tier == 2 else 0.58),
        "fin_layers": 1 + (1 if level >= 8 else 0) + (1 if level >= 15 else 0),
        "amber_lens": level <= 2,
        "lens_diamond": level >= 17,
    }


def accent_triplet(kind):
    if kind == "orange":
        return ORANGE, ORANGE_HI, ORANGE_LO
    if kind == "cyan":
        return CYAN, CYAN_HI, CYAN_LO
    if kind == "gold":
        return GOLD, GOLD_HI, GOLD_LO
    return STEEL_MID, STEEL_HI, STEEL_DEEP


def draw_band(p, x, bw, yc, h, kind, collar=False):
    base, hi, lo = accent_triplet(kind)
    if kind == "cyan":
        p.glow(x, yc, bw * 1.3, h * 0.85, CYAN, alpha=42, blur=14.0)
    y0 = yc - h - (7.0 if collar else 3.5)
    y1 = yc + h + (7.0 if collar else 3.5)
    ch = min(11.0, bw * 0.3)
    pts = [(x - bw * 0.5 + ch, y0), (x + bw * 0.5 - ch, y0),
           (x + bw * 0.5, y0 + ch), (x + bw * 0.5, y1 - ch),
           (x + bw * 0.5 - ch, y1), (x - bw * 0.5 + ch, y1),
           (x - bw * 0.5, y1 - ch), (x - bw * 0.5, y0 + ch)]
    pale = lerp_color(hi, WHITE, 0.45)

    def paint(lp):
        lp.poly(pts, base)
        lp.poly([(x - bw, y0 - 10), (x + bw, y0 - 10),
                 (x + bw, y0 + (y1 - y0) * 0.28), (x - bw, y0 + (y1 - y0) * 0.28)], hi)
        lp.poly([(x - bw, y1 - (y1 - y0) * 0.32), (x + bw, y1 - (y1 - y0) * 0.32),
                 (x + bw, y1 + 10), (x - bw, y1 + 10)], lo)
        lp.line([(x - bw * 0.16, y0 + 12), (x - bw * 0.16, y1 - 12)], pale, bw * 0.22)
        lp.line([(x + bw * 0.24, y0 + 14), (x + bw * 0.24, y1 - 14)], lo, bw * 0.18)
        if collar or kind == "steel":
            lp.line([(x, y0 + ch + 3), (x, y1 - ch - 3)], OUTLINE, 5)
            lp.line([(x + 6, y0 + ch + 9), (x + 6, y1 - ch - 9)], hi, 3)

    p.masked(pts, paint, OUTLINE, 7.5)
    if bw >= 24 and not collar:
        for ry in (y0 + ch + 12, y1 - ch - 12):
            rivet(p, x, ry, min(4.6, bw * 0.16), STEEL_PALE, lo)


def draw_lens(p, cx, cy, r, pal, amber=False, diamond_shape=False, bezel=None):
    energy = AMBER if amber else pal["energy"]
    energy_hi = AMBER_HI if amber else pal["energy_hi"]
    energy_lo = rgba((156, 76, 18)) if amber else pal["energy_lo"]
    ring = bezel if bezel is not None else (STEEL_LIGHT if amber else pal["bezel"])
    p.glow(cx, cy, r * 2.15, r * 2.15, energy, alpha=132, blur=max(4.0, r * 0.48))
    if diamond_shape:
        pts = diamond(cx, cy, r * 1.12, r)
    else:
        pts = octagon(cx, cy, r)
    p.shape(pts, rgba((104, 72, 24)) if amber else STEEL_DARK, OUTLINE, max(4.0, r * 0.2))
    inner = scale_pts(pts, (cx, cy), 0.84)
    p.poly(inner, ring)
    p.outline(inner, OUTLINE, max(3.0, r * 0.12))
    core = scale_pts(pts, (cx, cy), 0.66)
    p.poly(core, energy_lo)
    mid = scale_pts(pts, (cx, cy), 0.52)
    p.poly(mid, energy)
    hot = scale_pts(pts, (cx, cy), 0.34)
    p.poly(hot, energy_hi)
    p.circle(cx - r * 0.15, cy - r * 0.17, max(2.0, r * 0.16), WHITE, None, 0.0)
    p.line([(cx - r * 0.42, cy + r * 0.34), (cx + r * 0.05, cy + r * 0.52)], energy_hi, max(2.0, r * 0.1))
    if diamond_shape:
        p.circle(cx, cy, max(2.0, r * 0.12), WHITE, None, 0.0)


def draw_fin(p, pts, pal, side, tier, accent_kind):
    """Aileron : pts = [racine arrière, racine avant, pointe avant, pointe arrière]."""
    center = centroid(pts)
    root_rear, root_front, outer_front, outer_rear = pts
    base, hi, lo = accent_triplet(accent_kind)
    steel_base = STEEL_MID if side < 0 else STEEL
    steel_panel = STEEL_LIGHT if side < 0 else STEEL_MID

    def paint(lp):
        lp.poly(pts, STEEL_DARK)
        lp.poly(scale_pts(pts, center, 0.91), steel_base)
        lp.poly(scale_pts(pts, center, 0.74), steel_panel)
        # Bande lumineuse le long du bord extérieur (pointe de l'aileron).
        tip = [outer_front, outer_rear,
               lerp(outer_rear, center, 0.17), lerp(outer_front, center, 0.17)]
        lp.poly(tip, base)
        lp.line([lerp(outer_front, center, 0.055), lerp(outer_rear, center, 0.055)],
                hi, 7.0)
        # Arête d'attaque claire.
        lp.line([root_front, lerp(root_front, outer_front, 0.94)], hi, 12.0)
        lp.line([lerp(root_front, center, 0.09), lerp(outer_front, center, 0.09)],
                STEEL_PALE, 3.6)
        # Ombre de racine et nerf central.
        lp.poly([root_rear, root_front,
                 lerp(root_front, center, 0.16), lerp(root_rear, center, 0.16)], STEEL_DEEP)
        lp.line([lerp(root_rear, outer_rear, 0.4), lerp(root_front, outer_front, 0.4)],
                STEEL_DEEP, 5.0)
        lp.line([lerp(root_rear, outer_rear, 0.43), lerp(root_front, outer_front, 0.43)],
                steel_panel, 3.0)
        if tier >= 2:
            marker = lerp(lerp(root_rear, outer_rear, 0.68),
                          lerp(root_front, outer_front, 0.68), 0.42)
            lp.circle(marker[0], marker[1], 7.5, STEEL_DEEP, lo, 2.2)
            lp.circle(marker[0], marker[1], 3.2, hi, None, 0.0)

    p.masked(pts, paint, OUTLINE, 8.0)
    rivet_pos = lerp(lerp(root_rear, root_front, 0.38),
                     lerp(outer_rear, outer_front, 0.38), 0.3)
    rivet(p, rivet_pos[0], rivet_pos[1], 4.0, STEEL_PALE, STEEL_DEEP)


def draw_hazard(p, x0, y0, x1, y1, color_a, color_b, stripe=15.0, outline=OUTLINE, width=4.0):
    pts = [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]
    height = y1 - y0

    def paint(lp):
        lp.poly(pts, color_b)
        x = x0 - height
        while x < x1 + height:
            lp.poly([(x, y1), (x + stripe, y1),
                     (x + stripe + height, y0), (x + height, y0)], color_a)
            x += stripe * 2.0

    p.masked(pts, paint, outline, width)


def draw_nozzle(p, cy, half_r, rear_x, left_x, pal, core_color):
    x0 = left_x
    x1 = rear_x + 38.0
    pts = [(x0, cy - half_r * 0.80), (x0 + 20.0, cy - half_r),
           (x1 - 6.0, cy - half_r * 0.60), (x1, cy - half_r * 0.48),
           (x1, cy + half_r * 0.48), (x1 - 6.0, cy + half_r * 0.60),
           (x0 + 20.0, cy + half_r), (x0, cy + half_r * 0.80)]

    def paint(lp):
        lp.poly(pts, STEEL_DARK)
        lp.poly([(x0, cy - half_r), (x0 + 20, cy - half_r),
                 (x1, cy - half_r * 0.62), (x1, cy - half_r * 0.28),
                 (x0 + 22, cy - half_r * 0.62), (x0, cy - half_r * 0.46)], STEEL_MID)
        lp.poly([(x0 + 6, cy - half_r * 0.86), (x0 + 24, cy - half_r * 0.82),
                 (x1 - 8, cy - half_r * 0.55), (x1 - 8, cy - half_r * 0.40),
                 (x0 + 22, cy - half_r * 0.68), (x0 + 6, cy - half_r * 0.60)], STEEL_HI)
        lp.poly([(x0, cy + half_r * 0.24), (x1, cy + half_r * 0.18),
                 (x1, cy + half_r * 0.58), (x0 + 20, cy + half_r),
                 (x0, cy + half_r * 0.80)], STEEL_DEEP)
        for frac in (0.28, 0.48, 0.68):
            xs = x0 + 22.0 + (x1 - x0 - 28.0) * frac
            hs = half_r * (1.0 - frac * 0.44)
            lp.line([(xs, cy - hs * 0.84), (xs, cy + hs * 0.84)], STEEL_DEEP, 9.0)
            lp.line([(xs - 9, cy - hs * 0.72), (xs - 9, cy + hs * 0.72)], STEEL_LIGHT, 5.0)

    p.masked(pts, paint, OUTLINE, 8.0)
    recess = [(x0 + 5, cy - half_r * 0.52), (x0 + 19, cy - half_r * 0.63),
              (x0 + 43, cy - half_r * 0.45), (x0 + 43, cy + half_r * 0.45),
              (x0 + 19, cy + half_r * 0.63), (x0 + 5, cy + half_r * 0.52)]
    p.glow(x0 + 24, cy, min(18.0, half_r * 0.25), half_r * 0.42, core_color,
           alpha=105, blur=2.5)
    p.shape(recess, NAVY_DEEP, OUTLINE, 5.5)
    p.rrect(x0 + 11, cy - half_r * 0.30, x0 + 29, cy + half_r * 0.30,
            max(2.0, half_r * 0.16), core_color, None, 0.0)
    p.rrect(x0 + 15, cy - half_r * 0.14, x0 + 26, cy + half_r * 0.14,
            max(1.0, half_r * 0.08), WHITE, None, 0.0)


def draw_pod(p, x_rear, x_tip, cy, r, pal, accent_kind):
    """Petit booster latéral : corps acier, ogive rouge, bague d'accent."""
    base, hi, lo = accent_triplet(accent_kind)
    y = cy
    tail = [(x_rear - 10, y - r * 0.48), (x_rear + 20, y - r * 0.40),
            (x_rear + 20, y + r * 0.40), (x_rear - 10, y + r * 0.48)]
    p.shape(tail, STEEL_DARK, OUTLINE, 6.0)
    p.line([(x_rear - 4, y - r * 0.2), (x_rear + 2, y - r * 0.2)], pal["energy"], 4.0)
    nose_x = x_tip - r * 3.0
    body = [(x_rear + r * 0.55, y - r), (nose_x, y - r), (x_tip - r * 0.8, y - r * 0.62),
            (x_tip, y), (x_tip - r * 0.8, y + r * 0.62), (nose_x, y + r),
            (x_rear + r * 0.55, y + r), (x_rear, y + r * 0.62), (x_rear, y - r * 0.62)]

    def paint(lp):
        lp.poly(body, STEEL_MID)
        lp.poly([(x_rear, y - r - 6), (x_tip, y - r - 6), (x_tip, y - r * 0.2),
                 (x_rear, y - r * 0.2)], STEEL_LIGHT)
        lp.poly([(x_rear, y + r * 0.18), (x_tip, y + r * 0.18), (x_tip, y + r + 6),
                 (x_rear, y + r + 6)], STEEL_DEEP)
        lp.line([(x_rear + r * 0.9, y - r * 0.62), (nose_x - 8, y - r * 0.62)],
                STEEL_PALE, 4.0)
        # Ogive rouge et bague.
        lp.poly([(nose_x, y - r - 2), (x_tip + 4, y), (nose_x, y + r + 2)], CRIMSON_MID)
        lp.poly([(nose_x, y - r - 2), (x_tip + 4, y), (nose_x, y + 2)], CRIMSON_HI)
        lp.line([(nose_x, y - r), (nose_x, y + r)], base, 14.0)
        lp.line([(nose_x + 4, y - r), (nose_x + 4, y + r)], hi, 4.0)

    p.masked(body, paint, OUTLINE, 6.0)
    p.circle(lerp((x_rear, y), (x_tip, y), 0.3)[0], y - r * 0.25, 3.6, STEEL_PALE, OUTLINE, 1.4)
    # Petit aileron de stabilisation.
    fin = [(x_rear + 36, y - r * 0.75), (x_rear + 88, y - r * 0.75),
           (x_rear + 66, y - r * 1.62), (x_rear + 30, y - r * 1.62)]
    draw_fin(p, fin, pal, -1, 2, accent_kind)


def nose_profile(nb, tip, half_h, yc, steps=28):
    length = tip - nb
    top = []
    bottom = []
    for i in range(steps + 1):
        s = i / float(steps)
        half = half_h * (1.0 - s ** 1.85) ** 0.68 if s < 1.0 else 0.0
        x = nb + length * s
        top.append((x, yc - half + 0.0))
        bottom.append((x, yc + half))
    return top, bottom, length


def draw_rocket(level):
    spec = rocket_spec(level)
    pal = palette_for(level)
    tier = spec["tier"]
    canvas = Painter()
    yc = 512.0
    left = spec["left"]
    rear = spec["rear"]
    nb = spec["nb"]
    tip = spec["tip"]
    h = spec["h"]
    reach = spec["reach"]
    accent_kind = "orange" if tier == 1 else ("cyan" if tier == 2 else "gold")
    accent, accent_hi, accent_lo = accent_triplet(accent_kind)
    energy = pal["energy_glow"]

    # 1. Lames arrière (niveaux 16 à 20), derrière la tuyère.
    if spec["blades"]:
        for side in (-1, 1):
            root_y = yc + side * h * 0.80
            outer_y = yc + side * reach * 0.90
            pts = [(rear + 62, root_y), (rear + 178, root_y),
                   (rear + 132, outer_y), (rear + 64, outer_y)]
            draw_fin(canvas, pts, pal, side, tier,
                     "gold" if tier == 3 else "cyan")

    # 2. Ailerons de queue : lames secondaires puis lame principale.
    def tail_pts(side, reach_k=1.0, x_shift=0.0, sweep=1.0):
        root_rear = rear + 12.0 + x_shift
        root_front = rear + 250.0 + tier * 20.0 + spec["p"] * 8.0 + x_shift
        outer_rear = max(72.0, root_rear - 36.0 + x_shift * 0.35)
        outer_front = root_rear + (root_front - root_rear) * (0.56 + 0.05 * tier) * sweep
        yroot = yc + side * h * 0.82
        youter = yc + side * reach * reach_k
        return [(root_rear, yroot), (root_front, yroot),
                (outer_front, youter), (outer_rear, youter)]

    layers = spec["fin_layers"]
    for index in range(layers - 1, 0, -1):
        for side in (-1, 1):
            pts = tail_pts(side, reach_k=1.0 - 0.16 * index,
                           x_shift=50.0 * index, sweep=1.12)
            draw_fin(canvas, pts, pal, side, tier,
                     "gold" if tier == 3 and index == 2 else accent_kind)
    for side in (-1, 1):
        draw_fin(canvas, tail_pts(side), pal, side, tier, accent_kind)

    # 3. Canards avant (dès le niveau 4, double à partir du niveau 13).
    if spec["canards"]:
        for index in range(2 if spec["twin_canard"] else 1):
            offset = index * 92.0
            for side in (-1, 1):
                root_rear = nb - 142.0 - offset
                root_front = nb - 66.0 - offset
                if root_rear < rear + 210.0:
                    continue
                outer_rear = root_rear - 22.0
                outer_front = root_rear + (root_front - root_rear) * 0.45
                factor = (0.48 if index == 0 else 0.32) * (0.90 + tier * 0.06)
                yroot = yc + side * h * 0.80
                youter = yc + side * (h + (reach - h) * factor)
                pts = [(root_rear, yroot), (root_front, yroot),
                       (outer_front, youter), (outer_rear, youter)]
                draw_fin(canvas, pts, pal, side, tier,
                         "gold" if tier == 3 and index == 1 else accent_kind)

    # 4. Boosters latéraux (dès le niveau 11).
    pod_r = 0.0
    pod_rear = 0.0
    pod_front = 0.0
    if spec["pods"]:
        pod_r = 13.0 + tier * 2.0 + spec["p"] * 0.8
        pod_rear = rear + 150.0 + spec["p"] * 18.0
        pod_front = min(nb - 50.0, pod_rear + 250.0 + spec["p"] * 10.0)
        for side in (-1, 1):
            draw_pod(canvas, pod_rear, pod_front,
                     yc + side * (h + pod_r * 0.72), pod_r, pal, accent_kind)

    # 5. Tuyères : une, deux puis trois lanternes.
    count = spec["nozzles"]
    if count == 1:
        draw_nozzle(canvas, yc, h * 0.72, rear, left, pal, energy)
    elif count == 2:
        draw_nozzle(canvas, yc - h * 0.32, h * 0.48, rear, left, pal, energy)
        draw_nozzle(canvas, yc + h * 0.32, h * 0.48, rear, left, pal, energy)
    else:
        draw_nozzle(canvas, yc - h * 0.52, h * 0.44, rear, left, pal, energy)
        draw_nozzle(canvas, yc + h * 0.52, h * 0.44, rear, left, pal, energy)
        draw_nozzle(canvas, yc, h * 0.68, rear, left, pal, energy)

    # 6. Coque principale, dégradés cel-shadés et lignes de panneaux.
    ch = min(26.0, h * 0.40)
    body = [(rear + ch, yc - h), (nb - 4, yc - h),
            (nb + 12, yc - h * 0.78), (nb + 12, yc + h * 0.78),
            (nb - 4, yc + h), (rear + ch, yc + h),
            (rear, yc + h * 0.78), (rear, yc - h * 0.78)]
    seams = spec["seams"]
    seam_fracs = [0.12 + 0.74 * i / (seams + 1) for i in range(1, seams + 1)]

    def paint_body(lp):
        lp.poly(body, CRIMSON)
        lp.poly([(rear - 20, yc + h * 0.12), (nb + 30, yc + h * 0.12),
                 (nb + 30, yc + h + 30), (rear - 20, yc + h + 30)], CRIMSON_DARK)
        lp.poly([(rear - 20, yc + h * 0.58), (nb + 30, yc + h * 0.58),
                 (nb + 30, yc + h + 30), (rear - 20, yc + h + 30)], CRIMSON_DEEP)
        lp.poly([(rear - 20, yc - h - 20), (nb + 30, yc - h - 20),
                 (nb + 30, yc - h * 0.18), (rear - 20, yc - h * 0.18)], CRIMSON_MID)
        lp.poly([(rear - 20, yc - h * 0.80), (nb + 30, yc - h * 0.80),
                 (nb + 30, yc - h * 0.42), (rear - 20, yc - h * 0.42)], CRIMSON_HI)
        lp.poly([(rear - 20, yc - h * 0.63), (nb + 30, yc - h * 0.63),
                 (nb + 30, yc - h * 0.52), (rear - 20, yc - h * 0.52)], CRIMSON_PALE)
        for frac in seam_fracs:
            sx = rear + ch + (nb - rear - ch) * frac
            lp.line([(sx, yc - h * 0.95), (sx, yc + h * 0.95)], CRIMSON_DEEP, 5.0)
            lp.line([(sx + 6, yc - h * 0.88), (sx + 6, yc + h * 0.88)], CRIMSON_HI, 2.5)
        lp.line([(rear + ch, yc + h * 0.30), (nb - 12, yc + h * 0.30)],
                CRIMSON_DEEP, 7.0)
        lp.line([(rear + ch + 8, yc + h * 0.36), (nb - 20, yc + h * 0.36)],
                CRIMSON, 3.0)
        for a, b in ((0.08, 0.22), (0.36, 0.48), (0.62, 0.71)):
            x0 = rear + ch + (nb - rear - ch) * a
            x1 = rear + ch + (nb - rear - ch) * b
            lp.line([(x0, yc - h * 0.57), (x1, yc - h * 0.57)],
                    rgba((255, 232, 214)), 5.0)

    canvas.masked(body, paint_body, OUTLINE, 8.0)

    # 7. Plaque de blindage (niveau 6+) ou colonne dorsale dorée (niveau 15+).
    if spec["spine"]:
        x0 = rear + 78.0
        x1 = nb - 72.0
        yt = yc - h * 0.70
        yb = yc - h * 0.32
        pts = [(x0 + 12, yt), (x1 - 16, yt), (x1, yb), (x0, yb)]

        def paint_spine(lp):
            lp.poly(pts, STEEL_DARK)
            lp.poly([(x0, yt - 15), (x1, yt - 15), (x1, yt + (yb - yt) * 0.42),
                     (x0, yt + (yb - yt) * 0.42)], STEEL_MID)
            lp.poly([(x0, yb - (yb - yt) * 0.18), (x1, yb - (yb - yt) * 0.18),
                     (x1, yb + 10), (x0, yb + 10)], STEEL_DEEP)
            lp.line([(x0 + 14, yt + 10), (x1 - 16, yt + 10)], GOLD_HI, 4.0)
            lp.line([(x0 + 10, yb - 9), (x1 - 10, yb - 9)], GOLD, 4.0)

        canvas.masked(pts, paint_spine, OUTLINE, 6.0)
        for i in range(5):
            rx = x0 + 34 + (x1 - x0 - 68) * i / 4.0
            rivet(canvas, rx, (yt + yb) * 0.5, 4.2, GOLD_PALE, STEEL_DEEP,
                  OUTLINE)
    elif spec["armor_plate"]:
        x0 = rear + 112.0
        x1 = rear + 232.0
        yt = yc - h * 0.68
        yb = yc - h * 0.24
        pts = [(x0 + 8, yt), (x1 - 8, yt), (x1, yb), (x0, yb)]

        def paint_plate(lp):
            lp.poly(pts, STEEL_MID)
            lp.poly([(x0, yt - 15), (x1, yt - 15), (x1, yt + (yb - yt) * 0.40),
                     (x0, yt + (yb - yt) * 0.40)], STEEL_LIGHT)
            lp.poly([(x0, yt - 15), (x1, yt - 15), (x1, yt + (yb - yt) * 0.16),
                     (x0, yt + (yb - yt) * 0.16)], STEEL_HI)
            lp.poly([(x0, yb - (yb - yt) * 0.20), (x1, yb - (yb - yt) * 0.20),
                     (x1, yb + 10), (x0, yb + 10)], STEEL_DEEP)
            lp.line([(x0 + 8, yt + 12), (x1 - 8, yt + 12)], STEEL_PALE, 3.0)

        canvas.masked(pts, paint_plate, OUTLINE, 5.5)
        for i in range(3):
            rx = x0 + 24 + (x1 - x0 - 48) * i / 2.0
            rivet(canvas, rx, (yt + yb) * 0.5, 3.8, STEEL_PALE, STEEL_DEEP)

    # 8. Conduite d'énergie cyan (niveau 8+).
    if spec["conduit"]:
        sides = (-1, 1) if tier == 3 else (-1,)
        for side in sides:
            y = yc + side * h * 0.26
            pts = [(rear + 58, y), (nb - 92, y), (nb - 66, yc + side * h * 0.10)]
            canvas.line(pts, OUTLINE, 11.0)
            canvas.line(pts, pal["energy"], 6.0)
            canvas.line([(pts[0][0] + 6, pts[0][1]), (pts[1][0] - 4, pts[1][1])],
                        pal["energy_hi"], 2.6)
            for nx in (rear + 120, nb - 140):
                canvas.circle(nx, y, 7.0, pal["energy_hi"], OUTLINE, 3.0)

    # 9. Panneau de danger (niveaux impairs 5 à 19).
    if spec["hazard"]:
        hx0 = rear + 58.0 + h * 0.3
        hx1 = hx0 + 72.0 + h * 0.25
        hy0 = yc + h * 0.16
        hy1 = yc + h * 0.60
        draw_hazard(canvas, hx0, hy0, hx1, hy1,
                    accent_hi if tier == 1 else GOLD_HI, NAVY_RECESS,
                    12.0, OUTLINE, 4.0)

    # 10. Ogive, coiffe blindée et pointe.
    nose_start = nb + 2.0
    top, bottom, length = nose_profile(nose_start, tip, h * 1.01, yc)
    nose_pts = top + list(reversed(bottom[:-1]))

    def paint_nose(lp):
        lp.poly(nose_pts, CRIMSON_MID)
        lp.poly([(nb - 20, yc), (tip + 20, yc), (tip + 20, yc + h + 40),
                 (nb - 20, yc + h + 40)], CRIMSON)
        lp.poly([(nb - 20, yc + h * 0.42), (tip + 20, yc + h * 0.42),
                 (tip + 20, yc + h + 40), (nb - 20, yc + h + 40)], CRIMSON_DARK)
        lp.poly([(nb - 20, yc - h - 40), (tip + 20, yc - h - 40),
                 (tip + 20, yc - h * 0.20), (nb - 20, yc - h * 0.20)], CRIMSON_HI)
        lp.poly([(nb - 20, yc - h - 40), (tip + 20, yc - h - 40),
                 (tip + 20, yc - h * 0.48), (nb - 20, yc - h * 0.48)], CRIMSON_PALE)
        lp.line([(nb + length * 0.10, yc - h * 0.55),
                 (nb + length * 0.44, yc - h * 0.40)], rgba((255, 238, 222)), 5.0)
        for frac in (0.20, 0.46):
            sx = nb + length * frac
            lp.line([(sx, yc - h * 1.05), (sx, yc + h * 1.05)], CRIMSON_DEEP, 4.5)
        if tier == 3:
            for frac in (0.10, 0.20, 0.30):
                sx = nb + length * frac
                for side in (-1, 1):
                    lp.line([(sx, yc + side * h * 0.72),
                             (sx + 18, yc + side * h * 0.36),
                             (sx, yc + side * h * 0.12)], GOLD_HI, 8.0)
        lp.line([(nb + length * 0.05, yc - h * 0.10),
                 (tip - 70, yc - h * 0.03)], CRIMSON_HI, 4.0)

    canvas.masked(nose_pts, paint_nose, OUTLINE, 8.0)
    j = max(0, min(len(top) - 2, int(round(spec["cap_frac"] * (len(top) - 1)))))
    cap_pts = top[j:] + list(reversed(bottom[j:-1]))

    def paint_cap(lp):
        lp.poly(cap_pts, pal["cap"])
        lp.poly([(nb - 20, yc - h - 40), (tip + 20, yc - h - 40),
                 (tip + 20, yc), (nb - 20, yc)], pal["cap_hi"])
        lp.poly([(nb - 20, yc + h * 0.24), (tip + 20, yc + h * 0.24),
                 (tip + 20, yc + h + 40), (nb - 20, yc + h + 40)], pal["cap_lo"])
        lp.poly([(nb - 20, yc - h - 40), (tip + 20, yc - h - 40),
                 (tip + 20, yc - h * 0.52), (nb - 20, yc - h * 0.52)],
                lerp_color(pal["cap_hi"], WHITE, 0.35))
        if tier >= 2:
            lp.line([(nb + length * spec["cap_frac"], yc - h * 0.64),
                     (tip - 30, yc - h * 0.16)], pal["accent_hi"], 4.0)

    canvas.masked(cap_pts, paint_cap, OUTLINE, 7.0)
    tip_pts = [(tip - 34, yc - h * 0.15), (tip + 3, yc),
               (tip - 34, yc + h * 0.15), (tip - 50, yc)]
    canvas.shape(tip_pts, pal["accent_hi"], OUTLINE, 5.0)
    canvas.line([(tip - 30, yc - h * 0.07), (tip - 3, yc)], pal["accent_pale"], 3.0)

    # 11. Cerclages de coque et collier d'ogive.
    span0 = rear + ch + 18.0
    span1 = nb - 36.0
    for frac, kind in zip(spec["bands"], spec["band_kinds"]):
        x = span0 + (span1 - span0) * frac
        bw = 30.0 + tier * 3.0 + (6.0 if kind == "gold" else 0.0)
        draw_band(canvas, x, bw, yc, h, kind)
    draw_band(canvas, nb + 4.0, 26.0 + tier * 2.0, yc, h, accent_kind, collar=True)

    # 12. Étriers de maintien des boosters.
    if spec["pods"]:
        for side in (-1, 1):
            for bx in (pod_rear + 64.0, pod_rear + 166.0):
                ya = yc + side * h * 0.78
                yb = yc + side * (h + pod_r * 0.90)
                y0, y1 = min(ya, yb), max(ya, yb)
                pts = [(bx, y0), (bx + 22, y0), (bx + 22, y1), (bx, y1)]
                canvas.shape(pts, STEEL_DARK, OUTLINE, 5.0)
                canvas.line([(bx + 4, y0 + 5), (bx + 4, y1 - 5)], STEEL_LIGHT, 3.5)
                canvas.line([(bx + 14, y0 + 6), (bx + 14, y1 - 6)], accent, 3.0)
                rivet(canvas, bx + 11, (y0 + y1) * 0.5, 3.6, STEEL_PALE, STEEL_DEEP)

    # 13. Noyau central (niveau 10+) et lentille d'ogive.
    if spec["mid_core"]:
        r = h * 0.27 + spec["p"] * 1.2
        cx = rear + (nb - rear) * 0.34
        canvas.circle(cx, yc, r + 9.0, STEEL_DARK, OUTLINE, 5.5)
        canvas.circle(cx, yc, r + 4.0, pal["bezel"] if tier >= 2 else STEEL_LIGHT,
                      OUTLINE, 3.0)
        draw_lens(canvas, cx, yc, r, pal, amber=False, diamond_shape=False,
                  bezel=pal["bezel"] if tier == 3 else STEEL_LIGHT)
    s_lens = 0.32
    lx = nose_start + length * s_lens
    s_profile = min(0.98, (lx - nose_start) / length)
    half_here = h * 1.01 * (1.0 - s_profile ** 1.85) ** 0.68
    lr = min(h * 0.34 + spec["p"] * 0.8, half_here * 0.62)
    if spec["lens_diamond"]:
        lr *= 1.08
    bezel = GOLD if tier == 3 else (STEEL_PALE if spec["amber_lens"] else STEEL_HI)
    draw_lens(canvas, lx, yc, lr, pal, amber=spec["amber_lens"],
              diamond_shape=spec["lens_diamond"], bezel=bezel)

    # 14. Ouïes arrière, supérieures et inférieures.
    slot_col = pal["energy"] if tier >= 2 else ORANGE_HI
    vent_x0 = rear + 54.0
    for row, side in ((0, -1), (1, 1)):
        n = spec["vents"] - row
        for i in range(n):
            vx = vent_x0 + i * 20.0
            vy0 = yc + side * h * 0.60
            vy1 = yc + side * h * 0.30
            y0, y1 = min(vy0, vy1), max(vy0, vy1)
            canvas.rrect(vx, y0, vx + 8.0, y1, 2.0, NAVY_DEEP, OUTLINE, 3.2)
            canvas.rrect(vx + 2.2, y0 + 3.0, vx + 5.8, y1 - 3.0, 1.0,
                         slot_col, None, 0.0)
            if tier >= 2:
                canvas.glow(vx + 4.0, (y0 + y1) * 0.5, 5.0, h * 0.16, CYAN,
                            alpha=34, blur=3.0)

    # 15. Rivets de coque et éclats de lumière.
    rivet_count = min(8, 2 + spec["p"] + tier)
    rivet_start = rear + ch + 24.0
    rivet_end = nb - 44.0
    for i in range(rivet_count):
        rx = rivet_start + (rivet_end - rivet_start) * (i + 0.5) / rivet_count
        rivet(canvas, rx, yc + h * 0.72, 3.4, STEEL_PALE, CRIMSON_DEEP,
              CRIMSON_DEEP)
    specular(canvas, rear + ch + 34.0, yc - h * 0.72,
             rear + ch + 110.0, yc - h * 0.72, CRIMSON_PALE, 5.0)
    if tier >= 2:
        specular(canvas, nb + 30.0, yc - h * 0.62, nb + 82.0, yc - h * 0.48,
                 rgba((255, 244, 232)), 4.0)
    return canvas.finish(), spec


def housing_spec(level):
    tier = tier_for(level)
    p = level - TIER_START[tier]
    return {
        "level": level, "tier": tier, "p": p,
        "pips": p + 1,
        "vents": 2 + p // 2,
        "seams": 2 + p // 2,
        "cells": 1 + p // 2 if tier >= 2 else 0,
        "hazard": level in (5, 7, 9, 11, 13, 15, 17, 19),
        "lugs": level >= 7,
        "skids": level >= 5,
        "jaw_p": p,
    }


class FlippedPainter:
    """Adaptateur logique pour dessiner le rail bas par symétrie y -> 30 - y."""

    def __init__(self, base, flipped):
        self.base = base
        self.flipped = flipped

    def p(self, point):
        return (point[0], 30.0 - point[1]) if self.flipped else point

    def pts(self, pts):
        return [self.p(pt) for pt in pts]

    def poly(self, pts, fill):
        self.base.poly(self.pts(pts), fill)

    def line(self, pts, fill, width, closed=False):
        self.base.line(self.pts(pts), fill, width, closed=closed)

    def outline(self, pts, color=OUTLINE, width=1.0):
        self.base.outline(self.pts(pts), color, width)

    def shape(self, pts, fill, outline=OUTLINE, width=1.0):
        self.base.shape(self.pts(pts), fill, outline, width)

    def circle(self, x, y, r, fill, outline=None, width=0.0):
        self.base.circle(x, 30.0 - y if self.flipped else y, r, fill, outline, width)

    def ellipse(self, x, y, rx, ry, fill, outline=None, width=0.0):
        self.base.ellipse(x, 30.0 - y if self.flipped else y, rx, ry, fill, outline, width)

    def rrect(self, x0, y0, x1, y1, radius, fill, outline=None, width=0.0):
        ya = 30.0 - y0 if self.flipped else y0
        yb = 30.0 - y1 if self.flipped else y1
        self.base.rrect(x0, min(ya, yb), x1, max(ya, yb), radius, fill, outline, width)

    def glow(self, x, y, rx, ry, color, alpha=150, blur=8.0):
        self.base.glow(x, 30.0 - y if self.flipped else y, rx, ry, color, alpha, blur)

    def masked(self, pts, paint, outline=OUTLINE, width=1.0):
        self.base.masked(self.pts(pts),
                         lambda child: paint(FlippedPainter(child, self.flipped)),
                         outline, width)


def draw_rail(rp, level, spec, pal, accent_kind):
    """Rail blindé supérieur (ou inférieur via FlippedPainter), en unités logiques."""
    tier = spec["tier"]
    p = spec["p"]
    accent, accent_hi, accent_lo = accent_triplet(accent_kind)
    energy = pal["energy"]
    rail = [(1.5, 0.45), (27.8, 0.45), (31.3, 2.7), (31.7, 5.1),
            (30.4, 7.9), (28.0, 9.05), (25.4, 8.80), (23.8, 8.15),
            (8.2, 8.15), (4.4, 7.55), (1.5, 5.4)]

    def paint_rail(lp):
        lp.poly(rail, STEEL_DARK)
        lp.poly([(1.0, 0.2), (29.0, 0.2), (32.2, 2.8), (32.2, 4.2),
                 (28.0, 1.7), (1.0, 1.7)], STEEL_MID)
        lp.poly([(1.4, 0.48), (27.9, 0.48), (30.9, 2.55), (28.2, 1.42),
                 (1.4, 1.42)], STEEL_LIGHT)
        lp.poly([(1.0, 4.4), (31.5, 4.4), (31.5, 8.6), (27.8, 9.4),
                 (24.0, 8.6), (8.2, 8.6), (4.4, 7.9), (1.0, 5.6)], STEEL_DEEP)
        for i in range(spec["seams"] + 1):
            sx = 5.0 + i * 4.2
            if sx < 24.2:
                lp.line([(sx, 2.0), (sx, 7.9)], STEEL_DEEP, 0.20)
                lp.line([(sx + 0.22, 2.1), (sx + 0.22, 7.8)], STEEL_LIGHT, 0.10)

    rp.masked(rail, paint_rail, OUTLINE, 0.50)

    # Bande d'accent extérieure et liseré clair.
    rp.line([(4.4, 1.42), (27.0, 1.42)], accent_lo, 0.72)
    rp.line([(4.4, 1.36), (26.6, 1.36)], accent, 0.45)
    rp.line([(5.2, 1.28), (25.6, 1.28)], accent_hi, 0.20)

    # Plaque centrale blindée.
    plate = [(4.2, 2.15), (23.8, 2.15), (24.9, 3.0), (24.9, 6.75),
             (23.8, 7.55), (4.6, 7.55), (3.6, 6.75), (3.6, 3.0)]
    rp.shape(plate, STEEL_MID, OUTLINE, 0.30)
    rp.line([(4.4, 2.55), (23.7, 2.55)], STEEL_LIGHT, 0.26)
    rp.line([(4.2, 7.18), (24.0, 7.18)], STEEL_DARK, 0.30)
    rp.line([(3.96, 3.25), (3.96, 6.7)], STEEL_LIGHT, 0.16)

    # Fentes d'aération.
    for i in range(spec["vents"]):
        vx = 5.4 + i * 1.55
        rp.rrect(vx, 3.55, vx + 0.72, 6.05, 0.16, NAVY_DEEP, OUTLINE, 0.18)
        rp.line([(vx + 0.36, 3.85), (vx + 0.36, 5.75)],
                energy if tier >= 2 else ORANGE_HI, 0.19)
    if tier >= 2:
        rp.glow(8.4, 4.8, 2.5, 1.5, CYAN, alpha=48, blur=0.45)

    # Panneau de danger sur le rail (niveaux impairs 5 à 19), placé juste
    # avant les cellules d'énergie pour ne jamais les chevaucher.
    cell_count = spec["cells"] if tier >= 2 else 0
    cell_x0 = 22.5
    cell_step = 1.65
    if spec["hazard"]:
        hx = 17.5 - max(0, cell_count - 1) * cell_step
        hy = 4.2
        draw_hazard(rp, hx, hy, hx + 3.4, hy + 1.3,
                    GOLD_HI if tier >= 2 else ORANGE_HI, NAVY_RECESS,
                    0.62, OUTLINE, 0.16)

    # Cellules d'énergie (palier 2 et 3), toutes dessinées sur chaque rail.
    if cell_count > 0:
        for i in range(cell_count):
            cx = cell_x0 - i * cell_step
            cy = 4.8
            rp.glow(cx, cy, 1.7, 1.7, CYAN, alpha=120, blur=0.45)
            rp.shape(diamond(cx, cy, 1.05, 0.92),
                    STEEL_DARK if tier == 2 else GOLD_LO, OUTLINE, 0.26)
            rp.shape(diamond(cx, cy, 0.69, 0.60),
                    GOLD_HI if tier == 3 else STEEL_HI, OUTLINE, 0.14)
            rp.shape(diamond(cx, cy, 0.45, 0.39), CYAN_HI, None, 0.0)
            rp.circle(cx - 0.10, cy - 0.10, 0.12, WHITE, None, 0.0)

    # Mâchoire avant blindée.
    jaw = [(25.4, 0.72), (27.85, 0.72), (31.15, 2.62), (31.52, 4.95),
           (30.25, 7.72), (28.0, 8.86), (25.3, 8.58), (23.9, 7.72),
           (23.9, 1.80)]
    rp.shape(jaw, STEEL_DARK, OUTLINE, 0.38)
    rp.line([(25.5, 1.18), (27.8, 1.18), (30.65, 2.85)], STEEL_LIGHT, 0.24)
    rp.line([(24.5, 7.95), (28.0, 8.48), (30.1, 7.52)], STEEL_DEEP, 0.28)
    # Bec d'accent de la mâchoire.
    rp.shape([(28.35, 6.25), (31.30, 5.05), (30.30, 7.55), (28.1, 8.5)], accent, OUTLINE, 0.26)
    rp.line([(28.65, 6.35), (30.85, 5.45)], accent_hi, 0.22)
    # Glyphe de palier : 1, 2 ou 3 barres verticales.
    for i in range(tier):
        bx = 25.1 + i * 0.82
        rp.rrect(bx, 4.35, bx + 0.46, 6.25, 0.12, accent_hi, OUTLINE, 0.14)
        rp.line([(bx + 0.12, 4.55), (bx + 0.12, 6.05)], WHITE, 0.10)
    # Petit ergot sur la mâchoire aux niveaux avancés.
    if spec["jaw_p"] >= 4:
        rp.shape([(26.0, 2.1), (28.4, 2.1), (28.9, 2.65), (26.0, 2.65)],
                 STEEL_MID, OUTLINE, 0.18)

    # Rivets de plaque.
    rivet_positions = [(4.6, 2.85), (23.6, 2.85), (4.8, 6.95), (23.4, 6.95)]
    if p >= 2:
        rivet_positions += [(9.4, 2.85), (14.1, 2.85), (18.8, 2.85)]
    for rx, ry in rivet_positions:
        rp.circle(rx, ry, 0.27, STEEL_DARK, OUTLINE, 0.12)
        rp.circle(rx - 0.04, ry - 0.04, 0.13, STEEL_PALE, None, 0.0)

    # Ergot extérieur (niveau 7+), dans la marge du rail.
    if spec["lugs"]:
        lx = 10.5 + (p % 3) * 2.6
        rp.shape([(lx, 0.28), (lx + 2.0, 0.28), (lx + 2.35, 0.68),
                  (lx + 2.35, 1.45), (lx, 1.45)],
                 STEEL_DARK if tier != 3 else GOLD_LO, OUTLINE, 0.28)
        rp.line([(lx + 0.3, 0.55), (lx + 1.9, 0.55)],
                accent_hi if tier < 3 else GOLD_HI, 0.20)

    # Liseré lumineux sur l'arête intérieure, face à la roquette.
    rp.line([(8.5, 8.05), (23.6, 8.05)], OUTLINE, 0.58)
    rp.line([(8.7, 8.02), (23.4, 8.02)], accent, 0.28)
    rp.line([(9.3, 7.96), (17.0, 7.96)], accent_hi if tier >= 2 else accent, 0.16)


def draw_housing(level):
    spec = housing_spec(level)
    pal = palette_for(level)
    tier = spec["tier"]
    p = spec["p"]
    accent_kind = "orange" if tier == 1 else ("cyan" if tier == 2 else "gold")
    accent, accent_hi, accent_lo = accent_triplet(accent_kind)
    canvas = Painter(ox=32.0, oy=62.0, unit=30.0)
    top = FlippedPainter(canvas, False)
    bot = FlippedPainter(canvas, True)

    # 1. Lit de lancement central (visible quand la roquette est partie).
    canvas.shape([(0.8, 8.6), (31.2, 8.6), (31.2, 21.4), (0.8, 21.4)],
                 NAVY_DEEP, OUTLINE, 0.36)
    canvas.poly([(1.7, 9.6), (30.7, 9.6), (30.7, 20.4), (1.7, 20.4)],
                rgba((11, 22, 40)))
    for i in range(9):
        rx = 2.8 + i * 3.1
        canvas.line([(rx, 9.9), (rx, 20.1)], rgba((16, 30, 52)), 0.55)
    # Rails de guidage et rigole centrale.
    for gy in (11.5, 18.5):
        canvas.line([(2.2, gy), (30.2, gy)], STEEL_DARK, 0.95)
        canvas.line([(2.2, gy - 0.28), (30.2, gy - 0.28)], STEEL_LIGHT, 0.22)
        canvas.line([(2.5, gy + 0.32), (29.8, gy + 0.32)], NAVY_DEEP, 0.26)
    canvas.rrect(2.2, 13.4, 30.3, 16.6, 0.35, NAVY_RECESS, OUTLINE, 0.28)
    canvas.line([(3.0, 15.0), (30.0, 15.0)],
                accent_lo if tier < 2 else CYAN_LO, 0.75)
    canvas.line([(3.4, 14.92), (29.6, 14.92)],
                accent if tier >= 2 else ORANGE, 0.25)
    for gx in (8.8, 15.7, 22.6):
        canvas.rrect(gx, 13.85, gx + 1.7, 16.15, 0.18, STEEL_DARK, OUTLINE, 0.18)
        canvas.line([(gx + 0.45, 14.25), (gx + 0.45, 15.75)], STEEL_LIGHT, 0.18)

    # 2. Bloc arrière (crosse du lanceur).
    rear = [(0.75, 2.1), (7.15, 2.1), (8.15, 3.05), (8.15, 26.95),
            (7.15, 27.9), (0.75, 27.9), (0.20, 27.35), (0.20, 2.65)]

    def paint_rear(lp):
        lp.poly(rear, STEEL_DARK)
        lp.poly([(0.0, 1.7), (8.5, 1.7), (8.5, 8.2), (0.0, 8.2)], STEEL_MID)
        lp.poly([(0.0, 2.05), (8.1, 2.05), (8.1, 3.25), (0.0, 3.25)], STEEL_LIGHT)
        lp.poly([(0.0, 22.0), (8.5, 22.0), (8.5, 28.3), (0.0, 28.3)], STEEL_DEEP)
        lp.line([(1.0, 8.9), (7.9, 8.9)], STEEL_HI, 0.30)
        lp.line([(1.0, 21.1), (7.9, 21.1)], STEEL_DEEP, 0.36)
        for gy in (7.2, 11.0, 19.0, 22.8):
            lp.line([(1.4, gy), (7.6, gy)], STEEL_DEEP, 0.28)

    canvas.masked(rear, paint_rear, OUTLINE, 0.46)
    # Bande de choc arrière avec liseré d'accent.
    bumper = [(0.22, 4.6), (1.55, 4.0), (1.55, 26.0), (0.22, 25.4)]
    canvas.shape(bumper, STEEL_DARK, OUTLINE, 0.30)
    canvas.line([(0.72, 5.4), (0.72, 24.6)], accent, 0.55)
    canvas.line([(0.90, 5.7), (0.90, 24.3)], accent_hi, 0.20)
    if spec["skids"]:
        for sy in (9.6, 20.4):
            canvas.shape([(0.15, sy - 1.35), (1.2, sy - 1.65),
                          (1.2, sy + 1.65), (0.15, sy + 1.35)],
                         STEEL_MID, OUTLINE, 0.28)
            canvas.circle(0.72, sy, 0.32, accent_hi, OUTLINE, 0.14)
    # Plaques de crosse et rivets.
    for sy in (5.9, 24.1):
        canvas.rrect(2.4, sy - 1.55, 5.9, sy + 1.55, 0.30, STEEL_MID, OUTLINE, 0.26)
        canvas.line([(2.65, sy - 1.12), (5.65, sy - 1.12)], STEEL_LIGHT, 0.20)
        canvas.circle(4.15, sy, 0.45, accent if tier < 2 else CYAN_HI,
                      OUTLINE, 0.16)
        if tier >= 2:
            canvas.glow(4.15, sy, 1.4, 1.4, CYAN, alpha=110, blur=0.45)
    for ry in (4.3, 7.3, 22.7, 25.7):
        canvas.line([(2.1, ry), (6.4, ry)], STEEL_DEEP, 0.22)
    # Cellule d'énergie arrière (palier 2/3), visible en haut et en bas.
    if tier >= 2:
        for sy in (7.85, 22.15):
            cx = 6.35
            canvas.glow(cx, sy, 1.5, 1.5, CYAN, alpha=115, blur=0.45)
            canvas.shape(diamond(cx, sy, 0.95, 0.88),
                        STEEL_DARK if tier == 2 else GOLD_LO, OUTLINE, 0.24)
            canvas.shape(diamond(cx, sy, 0.62, 0.56),
                        GOLD_HI if tier == 3 else STEEL_HI, OUTLINE, 0.12)
            canvas.shape(diamond(cx, sy, 0.39, 0.35), CYAN_HI, None, 0.0)

    # 3. Rails supérieur et inférieur.
    draw_rail(top, level, spec, pal, accent_kind)
    draw_rail(bot, level, spec, pal, accent_kind)

    # 4. Jauge de palier : pips lumineux sur le rail inférieur.
    n_pips = spec["pips"]
    step = 1.22
    total = n_pips * step - 0.36
    start = 16.0 - total * 0.5
    for i in range(n_pips):
        px = start + i * step
        canvas.rrect(px - 0.12, 25.42, px + 0.98, 26.50, 0.18,
                     OUTLINE, None, 0.0)
        canvas.rrect(px, 25.54, px + 0.86, 26.38, 0.14,
                     accent_hi, None, 0.0)
        canvas.line([(px + 0.14, 25.74), (px + 0.72, 25.74)],
                    lerp_color(accent_hi, WHITE, 0.55), 0.14)
    # Petit liseré de rappel en haut, à l'opposé de la jauge.
    for i in range(tier):
        tx = 14.2 + i * 1.35
        canvas.rrect(tx, 3.55, tx + 0.85, 4.10, 0.12,
                     accent if tier >= 2 else ORANGE, OUTLINE, 0.14)
        canvas.line([(tx + 0.18, 3.72), (tx + 0.67, 3.72)], accent_hi, 0.12)

    # 5. Vis de fixation des rails sur la crosse.
    for sy in (3.15, 26.85):
        canvas.circle(2.1, sy, 0.36, STEEL_HI, OUTLINE, 0.16)
        canvas.circle(2.02, sy - 0.08, 0.15, STEEL_PALE, None, 0.0)

    img = canvas.finish()
    return img, spec


def draw_flame():
    """Flamme plasma 512 x 256, buse à droite (bord x=512), panache vers la gauche."""
    p = Painter()
    yc = 128.0
    outer = [(504, yc - 44), (476, yc - 62), (408, yc - 84), (320, yc - 94),
             (230, yc - 84), (145, yc - 56), (76, yc - 28), (10, yc),
             (76, yc + 28), (145, yc + 56), (230, yc + 84), (320, yc + 94),
             (408, yc + 84), (476, yc + 62), (504, yc + 44)]
    mid = [(503, yc - 31), (474, yc - 45), (410, yc - 62), (326, yc - 68),
           (244, yc - 58), (162, yc - 37), (96, yc - 17), (34, yc),
           (96, yc + 17), (162, yc + 37), (244, yc + 58), (326, yc + 68),
           (410, yc + 62), (474, yc + 45), (503, yc + 31)]
    hot = [(501, yc - 20), (470, yc - 29), (414, yc - 41), (342, yc - 43),
           (272, yc - 34), (206, yc - 20), (150, yc - 8), (94, yc),
           (150, yc + 8), (206, yc + 20), (272, yc + 34), (342, yc + 43),
           (414, yc + 41), (470, yc + 29), (501, yc + 20)]
    core = [(499, yc - 11), (460, yc - 16), (412, yc - 23), (356, yc - 23),
            (304, yc - 16), (254, yc - 6), (214, yc),
            (254, yc + 6), (304, yc + 16), (356, yc + 23), (412, yc + 23),
            (460, yc + 16), (499, yc + 11)]

    def blurred(paint, blur):
        layer = Image.new("RGBA", (W, W), (0, 0, 0, 0))
        paint(Painter(layer))
        layer = layer.filter(ImageFilter.GaussianBlur(blur * SS))
        p.img.alpha_composite(layer)

    blurred(lambda lp: lp.poly(outer, rgba((26, 104, 255), 150)), 15.0)
    blurred(lambda lp: lp.poly(mid, rgba((40, 188, 238), 150)), 6.5)
    # Panache principal et liserés.
    p.poly(outer, rgba((36, 100, 228), 238))
    p.line(outer[:8], rgba((92, 196, 255), 220), 6.0)
    p.line(outer[7:], rgba((92, 196, 255), 220), 6.0)
    p.poly(mid, rgba((42, 160, 246), 246))
    p.poly(hot, rgba((118, 222, 255), 250))
    p.poly(core, rgba((240, 252, 255), 255))
    # Diamants de choc le long de l'axe.
    for dx, hh, ww in ((466, 13, 22), (424, 15, 26), (374, 12, 24), (326, 8, 20)):
        p.ellipse(dx, yc, ww * 0.5, hh, rgba((232, 250, 255), 235), None, 0.0)
        p.ellipse(dx - 3, yc, ww * 0.25, hh * 0.45, WHITE, None, 0.0)
    # Traînées périphériques et lueur de buse.
    for x0, y0, x1, y1, width in (
            (430, 60, 320, 44, 5.0), (420, 72, 250, 58, 4.0),
            (430, 196, 320, 212, 5.0), (420, 184, 250, 198, 4.0),
            (360, 42, 288, 36, 3.0), (360, 214, 288, 220, 3.0)):
        p.line([(x0, y0), (x1, y1)], rgba((150, 228, 255), 150), width)
        p.circle(x1, y1, width * 0.55, rgba((170, 234, 255), 170))
    p.glow(486, yc, 26, 42, (120, 220, 255), alpha=170, blur=4.5)
    p.rrect(494, yc - 17, 516, yc + 17, 9, rgba((204, 244, 255), 205), None, 0.0)
    return p.img.crop((0, 0, 1024, 512)).resize((512, 256), Image.LANCZOS)


def trim_image(img):
    bbox = img.getchannel("A").getbbox()
    return img.crop(bbox) if bbox is not None else img


def fit_image(img, box_w, box_h):
    w, hh = img.size
    if w <= 0 or hh <= 0:
        return img
    k = min(box_w / float(w), box_h / float(hh))
    return img.resize((max(1, int(round(w * k))), max(1, int(round(hh * k)))),
                      Image.LANCZOS)


def load_font(size):
    if FONT_PATH.exists():
        try:
            return ImageFont.truetype(str(FONT_PATH), size)
        except OSError:
            pass
    return ImageFont.load_default()


def measure_anchors(rockets):
    """Sortie de tuyère : bord gauche des pixels opaques près de l'axe."""
    anchors = []
    for level in range(1, MAX_LEVEL + 1):
        image = rockets[level]
        alpha = image.getchannel("A")
        bbox = alpha.getbbox()
        if bbox is None:
            anchors.append(0.0)
            continue
        left, top, right, bottom = bbox
        cy = (top + bottom) // 2
        band = max(1, int(round((bottom - top) * 0.06)))
        lo = max(top, cy - band)
        hi = min(bottom, cy + band + 1)
        data = alpha.load()
        min_x = right
        for y in range(lo, hi):
            for x in range(left, right):
                if data[x, y] >= 128:
                    if x < min_x:
                        min_x = x
                    break
        anchors.append(float(min_x - left))
    return anchors


def module_tile(housing, rocket, scale=4):
    cw, ch = 52 * scale, 50 * scale
    cell = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    htrim = trim_image(housing).resize((32 * scale, 30 * scale), Image.LANCZOS)
    cell.alpha_composite(htrim, ((cw - 32 * scale) // 2, (ch - 30 * scale) // 2))
    rtrim = trim_image(rocket)
    rw = 30 * scale
    rh = max(1, int(round(rw * rtrim.height / float(rtrim.width))))
    rimg = rtrim.resize((rw, rh), Image.LANCZOS)
    cell.alpha_composite(rimg, ((cw - rw) // 2, (ch - rh) // 2))
    return cell.resize((52, 50), Image.LANCZOS)


def render_previews(assets, anchors, out_dir):
    out_dir.mkdir(parents=True, exist_ok=True)
    font_title = load_font(30)
    font_label = load_font(22)
    font_small = load_font(16)

    # 1. Planche des roquettes (cartes 520 x 230, 4 colonnes).
    cols, rows = 4, 5
    cw, chh = 524, 232
    lh, gap, header = 38, 16, 66
    sheet_w = gap + cols * (cw + gap)
    sheet_h = header + gap + rows * (chh + lh + gap)
    sheet = Image.new("RGBA", (sheet_w, sheet_h), (12, 17, 29, 255))
    d = ImageDraw.Draw(sheet)
    d.text((gap + 4, 16), "LANCE-ROQUETTES 30 - ROQUETTES 1 A 20", font=font_title,
           fill=(226, 240, 255, 255))
    for index in range(MAX_LEVEL):
        level = index + 1
        col, row = index % cols, index // cols
        x = gap + col * (cw + gap)
        y = header + gap + row * (chh + lh + gap)
        pal = palette_for(level)
        d.rectangle((x, y, x + cw, y + chh), fill=(21, 31, 50, 255),
                    outline=(46, 66, 96, 255), width=2)
        d.rectangle((x + 1, y + 1, x + 7, y + chh - 1), fill=pal["accent"])
        d.text((x + 18, y + 8), "NIVEAU %d" % level, font=font_label,
               fill=(232, 242, 255, 255))
        d.text((x + cw - 92, y + 13), "PALIER %d" % tier_for(level), font=font_small,
               fill=pal["accent_hi"])
        trim = trim_image(assets["rockets"][level])
        pic = fit_image(trim, cw - 44, chh - 54)
        pxx = x + (cw - pic.width) // 2
        pyy = y + 38 + (chh - 46 - pic.height) // 2
        sheet.alpha_composite(pic, (pxx, pyy))
        spec = rocket_spec(level)
        d.text((x + 14, y + chh + 8),
               "tuyères %d  -  ailerons %d  -  %s" % (
                   spec["nozzles"], spec["fin_layers"],
                   "flamme" if level > 1 else "sans flamme"),
               font=font_small, fill=(150, 175, 205, 255))
    sheet.convert("RGB").save(out_dir / "rocket-rockets.png", optimize=True)

    # 2. Planche des boîtiers vides (cartes 372 x 340, 5 colonnes).
    cols, rows = 5, 4
    cw, chh = 372, 344
    lh, gap, header = 36, 14, 66
    sheet_w = gap + cols * (cw + gap)
    sheet_h = header + gap + rows * (chh + lh + gap)
    sheet = Image.new("RGBA", (sheet_w, sheet_h), (12, 17, 29, 255))
    d = ImageDraw.Draw(sheet)
    d.text((gap + 4, 16), "LANCE-ROQUETTES 30 - BOITIERS DE LANCEMENT 1 A 20",
           font=font_title, fill=(226, 240, 255, 255))
    for index in range(MAX_LEVEL):
        level = index + 1
        col, row = index % cols, index // cols
        x = gap + col * (cw + gap)
        y = header + gap + row * (chh + lh + gap)
        pal = palette_for(level)
        d.rectangle((x, y, x + cw, y + chh), fill=(20, 30, 48, 255),
                    outline=(46, 66, 96, 255), width=2)
        # Lit de contrôle en damier discret pour voir la transparence.
        tile = 18
        for ty in range(y + 34, y + chh, tile):
            for tx in range(x + 2, x + cw - 2, tile):
                if ((tx - x) // tile + (ty - y) // tile) % 2 == 0:
                    d.rectangle((tx, ty, min(tx + tile, x + cw - 2) - 1,
                                 min(ty + tile, y + chh - 1) - 1),
                                fill=(25, 37, 58, 255))
        d.rectangle((x + 1, y + 1, x + cw - 1, y + 33), fill=(16, 24, 40, 255))
        d.rectangle((x + 1, y + 1, x + 7, y + 33), fill=pal["accent"])
        d.text((x + 16, y + 5), "BOITIER %d" % level, font=font_label,
               fill=(232, 242, 255, 255))
        hspec = housing_spec(level)
        d.text((x + cw - 96, y + 9), "PALIER %d" % hspec["tier"],
               font=font_small, fill=pal["accent_hi"])
        trim = trim_image(assets["housings"][level])
        pic = fit_image(trim, cw - 48, chh - 70)
        sheet.alpha_composite(pic, (x + (cw - pic.width) // 2, y + 42 + (chh - 56 - pic.height) // 2))
        d.text((x + 14, y + chh + 6),
               "%d pips - %d evts - %d cellules - %s" % (
                   hspec["pips"], hspec["vents"], hspec["cells"],
                   "danger" if hspec["hazard"] else "rail nu"),
               font=font_small, fill=(150, 175, 205, 255))
    sheet.convert("RGB").save(out_dir / "rocket-housings.png", optimize=True)

    # 3. Tuiles module 52 x 50 (x2 nearest) sur fond sombre, 5 colonnes.
    cols, rows = 5, 4
    tile_w, tile_h = 52, 50
    card_w, card_h = 140, 152
    gap, header = 12, 58
    sheet_w = gap + cols * (card_w + gap)
    sheet_h = header + gap + rows * (card_h + gap)
    sheet = Image.new("RGBA", (sheet_w, sheet_h), (10, 15, 26, 255))
    d = ImageDraw.Draw(sheet)
    d.text((gap + 4, 16), "MODULES 30 - TUILES 52 x 50 (x2) - BOITIER + ROQUETTE",
           font=load_font(20), fill=(226, 240, 255, 255))
    for index in range(MAX_LEVEL):
        level = index + 1
        col, row = index % cols, index // cols
        x = gap + col * (card_w + gap)
        y = header + gap + row * (card_h + gap)
        d.rectangle((x, y, x + card_w, y + card_h), fill=(20, 30, 48, 255),
                    outline=(44, 62, 92, 255), width=2)
        tile = module_tile(assets["housings"][level], assets["rockets"][level])
        big = tile.resize((tile_w * 2, tile_h * 2), Image.NEAREST)
        sheet.alpha_composite(big, (x + (card_w - tile_w * 2) // 2, y + 8))
        d.text((x + 10, y + card_h - 30), "NIV. %d" % level,
               font=font_small, fill=palette_for(level)["accent_hi"])
    sheet.convert("RGB").save(out_dir / "rocket-modules.png", optimize=True)

    # 4. Planche de vol : flamme + roquette, échantillon de 6 niveaux.
    samples = [2, 5, 9, 12, 16, 20]
    cols, rows = 2, 3
    cw, chh = 540, 220
    gap, header = 14, 62
    sheet_w = gap + cols * (cw + gap)
    sheet_h = header + gap + rows * (chh + gap)
    sheet = Image.new("RGBA", (sheet_w, sheet_h), (10, 15, 26, 255))
    d = ImageDraw.Draw(sheet)
    d.text((gap + 4, 16), "ROQUETTES EN VOL - FLAMME PLASMA ANCRÉE SUR LA TUYÈRE",
           font=load_font(24), fill=(226, 240, 255, 255))
    flame_trim = trim_image(assets["flame"])
    for index, level in enumerate(samples):
        col, row = index % cols, index // cols
        x = gap + col * (cw + gap)
        y = header + gap + row * (chh + gap)
        d.rectangle((x, y, x + cw, y + chh), fill=(18, 27, 44, 255),
                    outline=(44, 62, 92, 255), width=2)
        d.text((x + 14, y + 8), "NIVEAU %d" % level, font=font_label,
               fill=(232, 242, 255, 255))
        trim = trim_image(assets["rockets"][level])
        rw = 360
        rh = max(1, int(round(rw * trim.height / float(trim.width))))
        rimg = trim.resize((rw, rh), Image.LANCZOS)
        scale = rw / float(trim.width)
        fl_w = max(8, int(round(rw * 0.375)))
        fl_h = max(4, int(round(fl_w * flame_trim.height / float(flame_trim.width))))
        fimg = flame_trim.resize((fl_w, fl_h), Image.LANCZOS)
        rocket_x = x + (cw - rw) // 2
        cy = y + 38 + (chh - 38) // 2
        tail_src = float(anchors[level - 1])
        tail_x = rocket_x + int(round(tail_src * scale))
        overlap = int(round(rw * 0.0625))
        flame_x = tail_x + overlap - fl_w
        sheet.alpha_composite(fimg, (flame_x, cy - fl_h // 2))
        sheet.alpha_composite(rimg, (rocket_x, cy - rh // 2))
    sheet.convert("RGB").save(out_dir / "rocket-flight.png", optimize=True)


def export_assets(out_dir):
    out_dir.mkdir(parents=True, exist_ok=True)
    assets = {"rockets": {}, "housings": {}, "specs": {}, "housings_specs": {}}
    for level in range(1, MAX_LEVEL + 1):
        rocket, spec = draw_rocket(level)
        name = "roquette_niveau%d.png" % level
        rocket.save(out_dir / name, optimize=True)
        housing, hspec = draw_housing(level)
        hname = "roquette_base.png" if level == 1 else "roquette_base%d.png" % level
        housing.save(out_dir / hname, optimize=True)
        assets["rockets"][level] = rocket
        assets["housings"][level] = housing
        assets["specs"][level] = spec
        assets["housings_specs"][level] = hspec
    flame = draw_flame()
    flame.save(out_dir / "roquette_flamme.png", optimize=True)
    assets["flame"] = flame
    assets["anchors"] = measure_anchors(assets["rockets"])
    return assets


def write_manifest(assets, out_dir):
    manifest = {"levels": {}, "flame": {}, "tailAnchors": assets["anchors"]}
    for level in range(1, MAX_LEVEL + 1):
        rocket = assets["rockets"][level]
        housing = assets["housings"][level]
        rbbox = rocket.getchannel("A").getbbox()
        hbbox = housing.getchannel("A").getbbox()
        rt = trim_image(rocket)
        ht = trim_image(housing)
        manifest["levels"][str(level)] = {
            "tier": tier_for(level),
            "rocket": {
                "sourceSize": list(rocket.size),
                "trimBox": list(rbbox),
                "trimSize": list(rt.size),
                "moduleWidth": 30,
                "moduleHeight": int(round(30.0 * rt.height / rt.width)),
                "tailAnchor": assets["anchors"][level - 1],
                "sha256": hashlib.sha256(rocket.tobytes()).hexdigest(),
            },
            "housing": {
                "sourceSize": list(housing.size),
                "trimBox": list(hbbox),
                "trimSize": list(ht.size),
                "logicalSize": [32, 30],
                "pips": assets["housings_specs"][level]["pips"],
                "ventsPerRail": assets["housings_specs"][level]["vents"],
                "cellsPerRail": assets["housings_specs"][level]["cells"],
                "hazard": assets["housings_specs"][level]["hazard"],
                "sha256": hashlib.sha256(housing.tobytes()).hexdigest(),
            },
        }
    flame = assets["flame"]
    manifest["flame"] = {"size": list(flame.size),
                          "sha256": hashlib.sha256(flame.tobytes()).hexdigest()}
    (out_dir / "rocket-kit.json").write_text(json.dumps(manifest, indent=2) + "\n",
                                             encoding="utf-8")
    return manifest


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--out", default=str(SPRITES),
                        help="dossier de sortie des PNG (defaut: assets/sprites)")
    parser.add_argument("--previews-dir", default=str(PREVIEWS),
                        help="dossier des planches de controle")
    parser.add_argument("--no-previews", action="store_true",
                        help="ne pas regenerer les planches ni le manifeste")
    args = parser.parse_args(argv)
    out_dir = Path(args.out)
    assets = export_assets(out_dir)
    preview_dir = Path(args.previews_dir)
    if not args.no_previews:
        render_previews(assets, assets["anchors"], preview_dir)
        write_manifest(assets, preview_dir)
    print("Kit lance-roquettes ecrit dans %s" % out_dir)
    print("Ancrages tuyere (source, depuis le bord gauche) : %s" %
          ", ".join("%.0f" % value for value in assets["anchors"]))
    for level in range(1, MAX_LEVEL + 1):
        spec = assets["specs"][level]
        rt = trim_image(assets["rockets"][level])
        ht = trim_image(assets["housings"][level])
        print("  niv %2d : roquette %dx%d -> module 30x%d px, boitier %dx%d" % (
            level, rt.width, rt.height,
            int(round(30.0 * rt.height / rt.width)), ht.width, ht.height))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

