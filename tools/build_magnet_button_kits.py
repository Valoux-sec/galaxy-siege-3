#!/usr/bin/env python3
"""Génère les aimants HD 11-20 et les boutons originaux des modules 55/56/57.

Sorties (assets/sprites/) :
    magnet11.png ... magnet20.png   1024 x 1024, RGBA transparent
        Suite des aimants fournis magnet4..magnet10 : disques de champ
        magnétique concentriques. Le moteur rogne l'alpha puis les dessine à
        26 x 26 px logiques dans la cellule 52 x 50 du module GRABBER.
        Paliers : 11-15 acier/cyan, 16-20 obsidienne/or/violet.

    module_button_base.png          1040 x 1000 (ratio 52:50), opaque
        Panneau de porte de module (châssis) pour les modules à bouton
        55/56/57, dans le langage graphique de base.png / baseniveau10.png.
    module_button_nuke.png          1024 x 1024, RGBA transparent
    module_button_heal.png          1024 x 1024, RGBA transparent
    module_button_call.png          1024 x 1024, RGBA transparent
        Icônes des trois boutons, dessinées dans une cellule logique 41 x 41
        avec environ 10 % de marge transparente.

Tout est calculé : aucun pixel n'est repris d'un autre fichier.
Script déterministe, relançable à l'identique :
    python tools/build_magnet_button_kits.py
"""
from __future__ import annotations

import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
SPRITES = ROOT / "assets" / "sprites"
SS = 2  # supersampling commun


# ---------------------------------------------------------------------------
# Toile vectorielle supersample
# ---------------------------------------------------------------------------

class Canvas:
    """Toile RGBA supersample avec calque de halo séparé."""

    def __init__(self, width: int, height: int, ss: int = SS):
        self.width, self.height, self.ss = width, height, ss
        self.image = Image.new("RGBA", (width * ss, height * ss), (0, 0, 0, 0))
        self.draw = ImageDraw.Draw(self.image)
        self.glow = Image.new("RGBA", (width * ss, height * ss), (0, 0, 0, 0))
        self.glow_draw = ImageDraw.Draw(self.glow)

    def _s(self, value: float) -> float:
        return value * self.ss

    def _box(self, box):
        x0, y0, x1, y1 = box
        return [self._s(x0), self._s(y0), self._s(x1), self._s(y1)]

    def _w(self, width: float) -> int:
        return max(1, int(round(width * self.ss)))

    def rrect(self, box, radius, fill, outline=None, width=0):
        self.draw.rounded_rectangle(self._box(box), radius=self._s(radius), fill=fill,
                                    outline=outline, width=self._w(width) if outline else 0)

    def rect(self, box, fill, outline=None, width=0):
        self.draw.rectangle(self._box(box), fill=fill, outline=outline,
                            width=self._w(width) if outline else 0)

    def ellipse(self, box, fill=None, outline=None, width=0):
        self.draw.ellipse(self._box(box), fill=fill, outline=outline,
                          width=self._w(width) if outline else 0)

    def circle(self, cx, cy, r, fill=None, outline=None, width=0):
        self.ellipse((cx - r, cy - r, cx + r, cy + r), fill, outline, width)

    def ring(self, cx, cy, r_out, thickness, fill, outline=None, ow=0):
        """Bande annulaire : bord extérieur à r_out, épaisseur vers l'intérieur."""
        if outline and ow > 0:
            self.ellipse((cx - r_out - ow, cy - r_out - ow, cx + r_out + ow, cy + r_out + ow),
                         outline=outline, width=thickness + 2 * ow)
        self.ellipse((cx - r_out, cy - r_out, cx + r_out, cy + r_out),
                     outline=fill, width=thickness)

    def arc(self, cx, cy, r, start, end, width, fill, outline=None, ow=0):
        if outline and ow > 0:
            self.draw.arc(self._box((cx - r - ow, cy - r - ow, cx + r + ow, cy + r + ow)),
                          start, end, fill=outline, width=self._w(width + 2 * ow))
        self.draw.arc(self._box((cx - r, cy - r, cx + r, cy + r)),
                      start, end, fill=fill, width=self._w(width))

    def poly(self, points, fill, outline=None, width=0):
        scaled = [(self._s(x), self._s(y)) for x, y in points]
        self.draw.polygon(scaled, fill=fill, outline=outline,
                          width=self._w(width) if outline else 0)

    def line(self, points, fill, width):
        scaled = [(self._s(x), self._s(y)) for x, y in points]
        self.draw.line(scaled, fill=fill, width=self._w(width), joint="curve")

    # Halo (calque flouté, composé au-dessus de l'art)
    def glow_ring(self, cx, cy, r_out, thickness, fill):
        self.glow_draw.ellipse(self._box((cx - r_out, cy - r_out, cx + r_out, cy + r_out)),
                               outline=fill, width=self._w(thickness))

    def glow_arc(self, cx, cy, r, start, end, width, fill):
        self.glow_draw.arc(self._box((cx - r, cy - r, cx + r, cy + r)),
                           start, end, fill=fill, width=self._w(width))

    def glow_ellipse(self, box, fill):
        self.glow_draw.ellipse(self._box(box), fill=fill)

    def glow_poly(self, points, fill):
        self.glow_draw.polygon([(self._s(x), self._s(y)) for x, y in points], fill=fill)

    def _down(self, image: Image.Image) -> Image.Image:
        return image.resize((self.width, self.height), Image.Resampling.LANCZOS)

    def finish(self, glow_blur: float = 12.0, glow_alpha: float = 0.85,
               mask_radius: float | None = None) -> Image.Image:
        art = self._down(self.image)
        if self.glow.getbbox() is None:
            return art
        halo = self.glow.filter(ImageFilter.GaussianBlur(glow_blur * self.ss))
        halo = self._down(halo)
        if glow_alpha != 1.0:
            bands = list(halo.split())
            bands[3] = bands[3].point(lambda v: int(round(v * glow_alpha)))
            halo = Image.merge("RGBA", bands)
        if mask_radius is not None:
            halo = _mask_to_circle(halo, self.width / 2.0, self.height / 2.0, mask_radius)
        return Image.alpha_composite(art, halo)


def _mask_to_circle(image: Image.Image, cx: float, cy: float, radius: float) -> Image.Image:
    """Garde l'alpha du halo à l'intérieur d'un disque (bord adouci sur 6 px)."""
    w, h = image.size
    mask = Image.new("L", (w, h), 0)
    mdraw = ImageDraw.Draw(mask)
    mdraw.ellipse((cx - radius, cy - radius, cx + radius, cy + radius), fill=255)
    mask = mask.filter(ImageFilter.GaussianBlur(3.0))
    r, g, b, a = image.split()
    a = Image.composite(a, Image.new("L", (w, h), 0), mask)
    return Image.merge("RGBA", (r, g, b, a))


def _directional_light(image: Image.Image, strength: float = 0.12) -> Image.Image:
    """Éclairage doux haut-gauche sur les pixels opaques (donne du volume)."""
    import numpy as np
    arr = np.asarray(image).astype("float32")
    h, w = arr.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w].astype("float32")
    gx = (w * 0.5 - xx) / (w * 0.5)
    gy = (h * 0.44 - yy) / (h * 0.5)
    factor = 1.0 + strength * np.clip((gx + gy) * 0.55, -1.2, 1.2)
    rgb = np.clip(arr[..., :3] * factor[..., None], 0, 255).astype("uint8")
    out = np.dstack([rgb, arr[..., 3].astype("uint8")])
    return Image.fromarray(out, "RGBA")


def _pt(cx: float, cy: float, r: float, deg: float) -> tuple[float, float]:
    a = math.radians(deg)
    return (cx + r * math.cos(a), cy + r * math.sin(a))


def _sector(cx, cy, r0, r1, a0, a1, steps: int = 7):
    pts = [_pt(cx, cy, r1, a0 + (a1 - a0) * i / steps) for i in range(steps + 1)]
    pts += [_pt(cx, cy, r0, a1 - (a1 - a0) * i / steps) for i in range(steps + 1)]
    return pts


def _mix(c0, c1, t):
    return tuple(int(round(c0[i] + (c1[i] - c0[i]) * t)) for i in range(3)) + (255,)


# ---------------------------------------------------------------------------
# Aimants 11-20
# ---------------------------------------------------------------------------

PALETTES = {
    "cyan": {
        "armor_light": (226, 236, 250, 255),
        "armor": (158, 176, 200, 255),
        "armor_dark": (98, 114, 140, 255),
        "armor_deep": (54, 68, 94, 255),
        "groove": (22, 32, 50, 255),
        "navy": (12, 20, 34, 255),
        "energy": (62, 214, 255, 255),
        "energy_hot": (208, 248, 255, 255),
        "glow": (58, 166, 255, 190),
        "trim": (216, 228, 244, 255),
        "trim_dark": (96, 112, 136, 255),
        "core": (7, 11, 22, 255),
        "core_inner": (4, 6, 13, 255),
    },
    "gold": {
        "armor_light": (158, 146, 202, 255),
        "armor": (102, 90, 148, 255),
        "armor_dark": (62, 52, 102, 255),
        "armor_deep": (36, 30, 66, 255),
        "groove": (16, 13, 32, 255),
        "navy": (10, 8, 22, 255),
        "energy": (198, 128, 255, 255),
        "energy_hot": (246, 228, 255, 255),
        "glow": (146, 78, 255, 195),
        "trim": (255, 198, 76, 255),
        "trim_dark": (138, 92, 34, 255),
        "core": (6, 5, 15, 255),
        "core_inner": (3, 2, 8, 255),
    },
}

# niveau : (palier, supports, bobines, ailettes, longueur ailette, anneaux, trou)
MAGNET_SPECS = {
    11: ("cyan", 8, 8, 0, 10, 1, 146),
    12: ("cyan", 8, 12, 0, 10, 1, 142),
    13: ("cyan", 8, 12, 4, 12, 2, 138),
    14: ("cyan", 12, 12, 4, 12, 2, 134),
    15: ("cyan", 12, 16, 8, 12, 3, 130),
    16: ("gold", 8, 8, 4, 12, 2, 138),
    17: ("gold", 12, 12, 4, 12, 2, 134),
    18: ("gold", 12, 16, 6, 14, 3, 128),
    19: ("gold", 16, 16, 8, 14, 3, 123),
    20: ("gold", 16, 16, 8, 14, 3, 118),
}


def _build_magnet(level: int) -> Image.Image:
    tier, n_brackets, n_coils, n_fins, fin_len, rings, hole_r = MAGNET_SPECS[level]
    pal = PALETTES[tier]
    navy, trim, trim_dark = pal["navy"], pal["trim"], pal["trim_dark"]
    energy, hot, glow = pal["energy"], pal["energy_hot"], pal["glow"]
    cx = cy = 512.0
    R = 480.0
    cv = Canvas(1024, 1024)

    # --- Ailettes / pylônes derrière le disque -----------------------------
    if n_fins:
        for k in range(n_fins):
            ang = 360.0 / n_fins * k
            half = 4.6
            pts = _sector(cx, cy, R - 52, R + fin_len, ang - half, ang + half, 4)
            cv.poly(pts, pal["armor_dark"], navy, 12)
            tip = _sector(cx, cy, R + 2, R + fin_len - 4, ang - half * 0.55, ang + half * 0.55, 3)
            cv.poly(tip, trim, navy, 6)
            slot = _sector(cx, cy, R - 34, R - 10, ang - 1.4, ang + 1.4, 2)
            cv.poly(slot, energy)
            cv.glow_poly(_sector(cx, cy, R - 38, R - 6, ang - 2.2, ang + 2.2, 2), glow)

    # --- Silhouette et roue extérieure -------------------------------------
    cv.circle(cx, cy, R, navy)
    cv.ring(cx, cy, R - 8, 14, trim)                      # liseré extérieur
    cv.ring(cx, cy, R - 24, 26, pal["armor"])             # bande extérieure
    cv.ring(cx, cy, R - 52, 8, pal["armor_dark"])
    cv.ring(cx, cy, R - 62, 22, pal["groove"])            # gorge sombre
    cv.ring(cx, cy, R - 86, 16, pal["armor"])
    cv.ring(cx, cy, R - 104, 8, pal["armor_dark"])

    # Reflets directionnels sur la roue extérieure (haut-gauche clair)
    cv.arc(cx, cy, R - 12, 188, 292, 6, pal["armor_light"])
    cv.arc(cx, cy, R - 30, 196, 276, 5, pal["armor_light"])
    cv.arc(cx, cy, R - 12, 14, 78, 6, pal["armor_deep"])

    # --- Canal des bobines (rayons 318..366) -------------------------------
    r_outer = R - 114
    r_inner = R - 162
    cv.ring(cx, cy, r_outer, r_outer - r_inner, pal["groove"])
    step = 360.0 / n_coils
    for k in range(n_coils):
        ang = step * k + step * 0.5
        pod = _sector(cx, cy, r_inner + 4, r_outer - 2, ang - step * 0.30, ang + step * 0.30, 5)
        cv.poly(pod, pal["armor_dark"], navy, 9)
        inner = _sector(cx, cy, r_inner + 10, r_outer - 8, ang - step * 0.20, ang + step * 0.20, 5)
        cv.poly(inner, pal["armor"], pal["armor_deep"], 4)
        slit = _sector(cx, cy, r_inner + 17, r_outer - 15, ang - step * 0.11, ang + step * 0.11, 4)
        cv.poly(slit, energy)
        hot_slit = _sector(cx, cy, r_inner + 21, r_outer - 19, ang - step * 0.055, ang + step * 0.055, 3)
        cv.poly(hot_slit, hot)
        cv.glow_poly(_sector(cx, cy, r_inner + 12, r_outer - 10, ang - step * 0.15, ang + step * 0.15, 4), glow)

    # --- Stator (rayons 276..316) ------------------------------------------
    cv.ring(cx, cy, R - 164, 10, pal["armor_light"])
    cv.ring(cx, cy, R - 176, 22, pal["armor"])
    cv.ring(cx, cy, R - 200, 8, pal["armor_dark"])
    cv.arc(cx, cy, R - 168, 190, 290, 4, (255, 255, 255, 130))
    n_bolts = max(8, n_coils)
    for k in range(n_bolts):
        ang = 360.0 / n_bolts * k + 360.0 / n_bolts * 0.5
        bx, by = _pt(cx, cy, R - 186, ang)
        cv.circle(bx, by, 11, trim, navy, 4)
        cv.circle(bx, by, 4, pal["armor_deep"])

    # --- Gorge intérieure et anneau d'énergie A (rayon 252) ----------------
    cv.ring(cx, cy, R - 210, 36, pal["groove"])
    cv.arc(cx, cy, R - 210, 0, 360, 4, pal["armor_deep"])
    ring_a = R - 228.0
    cv.ring(cx, cy, ring_a + 4.5, 7, navy)
    cv.ring(cx, cy, ring_a + 2, 4, energy)
    cv.arc(cx, cy, ring_a - 1.5, 0, 360, 2.2, hot)
    cv.glow_ring(cx, cy, ring_a + 8, 20, glow)
    # 4 nœuds cardinalx sur l'anneau A
    for k in range(4):
        nx, ny = _pt(cx, cy, ring_a, 45 + 90 * k)
        cv.circle(nx, ny, 12, pal["armor_deep"], navy, 5)
        cv.circle(nx, ny, 7, hot)
        cv.glow_ellipse((nx - 16, ny - 16, nx + 16, ny + 16), glow)

    # --- Logement du cœur (rayons 188..232) --------------------------------
    cv.ring(cx, cy, R - 248, 44, pal["armor_dark"])
    cv.ring(cx, cy, R - 248, 7, trim)
    cv.ring(cx, cy, R - 292, 8, pal["armor_deep"])
    # boulons du logement
    for k in range(8):
        ang = 45.0 * k + 22.5
        bx, by = _pt(cx, cy, R - 268, ang)
        cv.circle(bx, by, 9, pal["armor_light"], navy, 4)
        cv.circle(bx, by, 3, pal["armor_deep"])

    # --- Puits central et trou ---------------------------------------------
    well_r = R - 292.0  # 188
    cv.circle(cx, cy, well_r, pal["armor_deep"])
    steps = 9
    for i in range(1, steps + 1):
        t = i / steps
        r = well_r + (hole_r - well_r) * t
        cv.circle(cx, cy, r, _mix(pal["armor_deep"], pal["core"], t ** 1.25))
    # rebord du trou
    cv.ring(cx, cy, hole_r + 8, 8, pal["armor_dark"])
    cv.arc(cx, cy, hole_r + 8, 184, 292, 4, pal["armor_light"])
    cv.circle(cx, cy, hole_r, pal["core"])
    cv.circle(cx, cy, hole_r * 0.70, pal["core_inner"])
    cv.arc(cx, cy, hole_r - 7, 30, 120, 4, (36, 48, 78, 180))

    # Anneau d'orbite B (dans le puits) et liseré C (bord du trou)
    if rings >= 2:
        ring_b = max(hole_r + 34.0, 168.0)
        cv.ring(cx, cy, ring_b + 3.5, 5, navy)
        cv.ring(cx, cy, ring_b + 1.5, 3, energy)
        cv.glow_ring(cx, cy, ring_b + 5, 14, glow)
        # arcs segmentés plus clairs
        for k in range(3):
            start = 20 + 120 * k
            cv.arc(cx, cy, ring_b - 0.5, start, start + 72, 2.4, hot)
    if rings >= 3:
        cv.ring(cx, cy, hole_r + 14, 3.5, energy, navy, 2.5)
        cv.glow_ring(cx, cy, hole_r + 18, 12, glow)
        for k in range(6):
            px, py = _pt(cx, cy, hole_r + 26, 60 * k)
            cv.circle(px, py, 7, hot, navy, 3)
            cv.glow_ellipse((px - 12, py - 12, px + 12, py + 12), glow)

    # --- Supports / pinces sur la roue extérieure --------------------------
    bracket_step = 360.0 / n_brackets
    for k in range(n_brackets):
        ang = bracket_step * k + bracket_step * 0.5
        half = bracket_step * 0.28
        outer = _sector(cx, cy, R - 76, R + 2, ang - half, ang + half, 6)
        cv.poly(outer, trim, navy, 10)
        inner = _sector(cx, cy, R - 60, R - 12, ang - half * 0.62, ang + half * 0.62, 5)
        cv.poly(inner, trim_dark, navy, 5)
        slot = _sector(cx, cy, R - 48, R - 28, ang - half * 0.30, ang + half * 0.30, 3)
        cv.poly(slot, energy)
        cv.glow_poly(_sector(cx, cy, R - 52, R - 24, ang - half * 0.36, ang + half * 0.36, 3), glow)
        # reflet clair sur le bord supérieur du support
        highlight = _sector(cx, cy, R - 6, R - 2, ang - half * 0.7, ang + half * 0.7, 4)
        cv.poly(highlight, pal["armor_light"])

    # --- Finition : éclairage doux puis halo masqué au disque --------------
    return _finish_magnet(cv, R)


def _finish_magnet(cv: Canvas, radius: float) -> Image.Image:
    """Éclaire l'art puis compose le halo, masqué au rayon du disque."""
    base = cv._down(cv.image)
    base = _directional_light(base, 0.14)
    halo = cv.glow.filter(ImageFilter.GaussianBlur(11.0 * cv.ss))
    halo = cv._down(halo)
    bands = list(halo.split())
    bands[3] = bands[3].point(lambda v: int(round(v * 0.8)))
    halo = Image.merge("RGBA", bands)
    halo = _mask_to_circle(halo, 512.0, 512.0, radius + 1.0)
    return Image.alpha_composite(base, halo)


# ---------------------------------------------------------------------------
# Panneau de bouton (module_button_base.png)
# ---------------------------------------------------------------------------

def _bracket(cv: Canvas, x: float, y: float, sx: int, sy: int) -> None:
    """Pince en L dans un coin ; (x, y) = coin extérieur, sx/sy = ±1."""
    w, h, arm = 214.0, 198.0, 46.0
    pts = [(x, y), (x + sx * w, y), (x + sx * w, y + sy * arm),
           (x + sx * arm, y + sy * arm), (x + sx * arm, y + sy * h), (x, y + sy * h)]
    cv.poly(pts, (214, 178, 104, 255), NAVY, 9)
    # chanfrein clair
    cv.line([(x + sx * 12, y + sy * 12), (x + sx * (w - 22), y + sy * 12)], (250, 226, 166, 255), 7)
    cv.line([(x + sx * 12, y + sy * 12), (x + sx * 12, y + sy * (h - 22))], (250, 226, 166, 255), 7)
    # lumière cyan dans l'angle
    cv.rrect((x + sx * 62 - 26, y + sy * 62 - 26, x + sx * 62 + 26, y + sy * 62 + 26),
             10, (18, 28, 46, 255), NAVY, 6)
    cv.rrect((x + sx * 62 - 15, y + sy * 62 - 15, x + sx * 62 + 15, y + sy * 62 + 15),
             6, (72, 216, 255, 255))
    cv.glow_ellipse((x + sx * 62 - 34, y + sy * 62 - 34, x + sx * 62 + 34, y + sy * 62 + 34),
                    (60, 170, 255, 150))


NAVY = (14, 20, 34, 255)


def _build_button_base() -> Image.Image:
    w, h = 1040, 1000
    cv = Canvas(w, h)

    # Cadre extérieur bleu acier, opaque sur tout le canevas.
    cv.rect((0, 0, w, h), NAVY)
    cv.rrect((10, 10, w - 10, h - 10), 46, (46, 60, 86, 255), NAVY, 8)
    cv.rrect((28, 28, w - 28, h - 28), 38, (96, 114, 146, 255), (30, 42, 64, 255), 8)
    cv.rrect((34, 34, w - 34, h - 34), 34, (104, 122, 154, 255), (140, 160, 190, 255), 5)
    cv.rrect((62, 62, w - 62, h - 62), 30, (62, 80, 110, 255), (32, 44, 66, 255), 8)
    # Reflet supérieur du cadre
    cv.line([(104, 66), (w - 104, 66)], (164, 182, 210, 170), 4)
    cv.line([(80, 96), (80, h - 96)], (150, 168, 198, 110), 4)

    # Faisceaux lumineux latéraux (haut/bas/gauche/droite).
    for cy_bar in (58, h - 58):
        cv.rrect((w / 2 - 138, cy_bar - 25, w / 2 + 138, cy_bar + 25), 16,
                 (18, 28, 46, 255), NAVY, 6)
        cv.rrect((w / 2 - 114, cy_bar - 13, w / 2 + 114, cy_bar + 13), 9,
                 (66, 212, 255, 255), (18, 54, 86, 255), 4)
        cv.rrect((w / 2 - 90, cy_bar - 5, w / 2 + 90, cy_bar + 2), 3,
                 (196, 246, 255, 255))
        cv.glow_ellipse((w / 2 - 150, cy_bar - 34, w / 2 + 150, cy_bar + 34),
                        (58, 160, 255, 135))
    for side_x, bars_y in ((50, (335, 500, 665)), (w - 50, (335, 500, 665))):
        for by in bars_y:
            cv.rrect((side_x - 21, by - 52, side_x + 21, by + 52), 12,
                     (18, 28, 46, 255), NAVY, 6)
            cv.rrect((side_x - 10, by - 38, side_x + 10, by + 38), 7,
                     (66, 212, 255, 255), (18, 54, 86, 255), 3)
            cv.rrect((side_x - 3, by - 26, side_x + 3, by + 18), 2,
                     (196, 246, 255, 255))
            cv.glow_ellipse((side_x - 26, by - 48, side_x + 26, by + 48),
                            (58, 160, 255, 120))

    # Pinces dorées aux quatre coins.
    _bracket(cv, 46, 46, 1, 1)
    _bracket(cv, w - 46, 46, -1, 1)
    _bracket(cv, 46, h - 46, 1, -1)
    _bracket(cv, w - 46, h - 46, -1, -1)

    # Cadre du logement de l'icône (centre 520, 500).
    cv.rrect((128, 106, 912, 894), 66, (130, 150, 182, 255), NAVY, 9)
    cv.rrect((134, 112, 906, 888), 60, (156, 176, 206, 255), (48, 62, 88, 255), 5)
    cv.rrect((148, 126, 892, 874), 54, (20, 30, 50, 255), NAVY, 8)
    cv.rrect((160, 138, 880, 862), 46, (9, 14, 28, 255), (22, 32, 52, 255), 6)
    cv.rrect((172, 150, 868, 850), 40, (7, 11, 23, 255), (17, 26, 44, 255), 4)

    # Motif technique discret du logement (anneau + graduations).
    cv.ring(520, 500, 292, 5, (15, 24, 42, 255))
    cv.ring(520, 500, 250, 3, (13, 21, 37, 255))
    for k in range(8):
        a = 45.0 * k
        p0 = _pt(520, 500, 304, a)
        p1 = _pt(520, 500, 320, a)
        cv.line([p0, p1], (16, 26, 44, 255), 4)
    # Vis de coin du logement.
    for vx, vy in ((206, 184), (834, 184), (206, 816), (834, 816)):
        cv.circle(vx, vy, 20, (108, 126, 156, 255), NAVY, 6)
        cv.circle(vx, vy, 9, (24, 34, 54, 255))
        cv.line([(vx - 11, vy), (vx + 11, vy)], (44, 56, 80, 255), 4)

    # Rivets du cadre.
    for rx, ry in ((126, 128), (w - 126, 128), (126, h - 128), (w - 126, h - 128),
                   (w / 2, 104), (w / 2, h - 104)):
        cv.circle(rx, ry, 13, (150, 170, 200, 255), NAVY, 5)
        cv.circle(rx, ry - 3, 4, (214, 228, 246, 255))

    art = cv.finish(glow_blur=10.0, glow_alpha=0.75)
    art = _directional_light(art, 0.13)
    # `_directional_light` préserve l'alpha : le panneau reste opaque.
    alpha = art.split()[3].point(lambda v: 255)
    r, g, b, _a = art.split()
    return Image.merge("RGBA", (r, g, b, alpha))


# ---------------------------------------------------------------------------
# Icônes des boutons (1024 x 1024, transparent, cellule logique 41 x 41)
# ---------------------------------------------------------------------------

def _build_icon_nuke() -> Image.Image:
    cv = Canvas(1024, 1024)
    steel = (196, 208, 226, 255)
    steel_dark = (120, 136, 162, 255)
    orange = (255, 176, 72, 255)
    red = (232, 70, 38, 255)
    red_mid = (244, 100, 46, 255)
    red_light = (250, 126, 56, 255)
    yellow = (255, 224, 98, 255)
    cream = (255, 246, 196, 255)

    # Halo orange doux derrière l'engin.
    cv.glow_ellipse((150, 190, 874, 914), (255, 108, 38, 145))
    cv.glow_ellipse((300, 380, 724, 804), (255, 190, 90, 120))

    # Ailerons arrière (queue en haut, ogive vers le bas).
    cv.poly([(462, 118), (562, 118), (596, 334), (428, 334)], steel, NAVY, 26)
    cv.poly([(484, 152), (540, 152), (558, 302), (466, 302)], steel_dark)
    cv.poly([(484, 140), (522, 140), (532, 172), (478, 172)], orange)
    cv.poly([(250, 250), (376, 190), (462, 356), (336, 416)], steel, NAVY, 26)
    cv.poly([(282, 270), (356, 234), (416, 344), (342, 384)], steel_dark)
    cv.poly([(774, 250), (648, 190), (562, 356), (688, 416)], steel, NAVY, 26)
    cv.poly([(742, 270), (668, 234), (608, 344), (682, 384)], steel_dark)

    # Corps de la bombe.
    cv.circle(512, 574, 314, NAVY)
    cv.circle(512, 574, 296, red)
    cv.circle(512, 574, 264, red_mid)
    cv.circle(512, 574, 224, red_light)
    # Reflet spéculaire.
    cv.ellipse((318, 356, 514, 552), (255, 170, 88, 255))
    cv.ellipse((368, 398, 466, 496), (255, 224, 168, 255))
    cv.ellipse((392, 418, 440, 462), (255, 248, 226, 255))
    # Bande de danger en bas (liseré sombre).
    cv.arc(512, 574, 238, 36, 144, 16, (168, 34, 24, 190))

    # Médaillon du symbole atomique.
    cv.circle(512, 578, 200, NAVY)
    cv.circle(512, 578, 188, (16, 24, 40, 255))
    cv.ring(512, 578, 190, 7, (255, 206, 92, 255))
    cv.arc(512, 578, 190, 195, 285, 5, (255, 246, 196, 255))
    # Trèfle radioactif : 3 pales de 60°, centrées en haut, bas-gauche, bas-droite.
    for center in (-90.0, 30.0, 150.0):
        blade = _sector(512, 578, 86, 172, center - 30, center + 30, 8)
        cv.poly(blade, yellow, (120, 78, 20, 255), 6)
        shine = _sector(512, 578, 140, 164, center - 22, center - 6, 4)
        cv.poly(shine, cream)
    cv.circle(512, 578, 44, yellow, (120, 78, 20, 255), 6)
    cv.circle(496, 562, 14, cream)

    # Éclats lumineux.
    for sx, sy, size in ((742, 330, 34), (252, 470, 26), (786, 560, 22)):
        pts = [(sx, sy - size), (sx + size * 0.30, sy - size * 0.30),
               (sx + size, sy), (sx + size * 0.30, sy + size * 0.30),
               (sx, sy + size), (sx - size * 0.30, sy + size * 0.30),
               (sx - size, sy), (sx - size * 0.30, sy - size * 0.30)]
        cv.poly(pts, (255, 244, 204, 255))

    art = cv.finish(glow_blur=30.0, glow_alpha=0.8)
    return _directional_light(art, 0.10)


def _build_icon_heal() -> Image.Image:
    cv = Canvas(1024, 1024)
    cx = cy = 512.0
    green_dark = (16, 132, 92, 255)
    green = (32, 178, 122, 255)
    green_light = (74, 220, 160, 255)
    mint = (168, 250, 210, 255)
    white = (226, 255, 240, 255)

    cv.glow_ellipse((130, 130, 894, 894), (34, 214, 146, 140))
    cv.glow_ellipse((300, 300, 724, 724), (120, 255, 196, 120))

    def plus(w, length, chamfer):
        return [
            (cx - w + chamfer, cy - length), (cx + w - chamfer, cy - length),
            (cx + w, cy - length + chamfer), (cx + w, cy - w),
            (cx + length - chamfer, cy - w), (cx + length, cy - w + chamfer),
            (cx + length, cy + w - chamfer), (cx + length - chamfer, cy + w),
            (cx + w, cy + w), (cx + w, cy + length - chamfer),
            (cx + w - chamfer, cy + length), (cx - w + chamfer, cy + length),
            (cx - w, cy + length - chamfer), (cx - w, cy + w),
            (cx - length + chamfer, cy + w), (cx - length, cy + w - chamfer),
            (cx - length, cy - w + chamfer), (cx - length + chamfer, cy - w),
            (cx - w, cy - w), (cx - w, cy - length + chamfer),
        ]

    # Croix blindée : contour, corps, plaque interne.
    cv.poly(plus(200, 404, 52), NAVY, NAVY, 34)
    cv.poly(plus(196, 404, 48), green_dark, NAVY, 30)
    cv.poly(plus(160, 372, 40), green, (14, 96, 68, 255), 8)
    # Reflets biseautés (bords haut et gauche) sur la croix.
    cv.line([(cx - 150, cy - 318), (cx - 60, cy - 318)], mint, 14)
    cv.line([(cx - 142, cy - 350), (cx - 82, cy - 350)], mint, 10)
    cv.line([(cx - 340, cy - 140), (cx - 340, cy - 64)], mint, 14)
    cv.line([(cx - 372, cy - 134), (cx - 372, cy - 82)], mint, 10)
    cv.line([(cx - 140, cy + 344), (cx - 62, cy + 344)], (10, 108, 76, 255), 14)
    cv.line([(cx + 344, cy - 138), (cx + 344, cy - 64)], (10, 108, 76, 255), 14)

    # Boulons aux extrémités.
    for bx, by in ((cx, cy - 332), (cx + 332, cy), (cx, cy + 332), (cx - 332, cy)):
        cv.circle(bx, by, 23, (150, 244, 204, 255), NAVY, 8)
        cv.circle(bx, by, 8, (20, 120, 84, 255))

    # Médaillon central : croix médicale claire.
    cv.circle(cx, cy, 138, NAVY)
    cv.circle(cx, cy, 126, (14, 104, 74, 255))
    cv.ring(cx, cy, 126, 8, mint)
    cv.poly(plus(46, 98, 14), white, (20, 120, 86, 255), 6)
    cv.ellipse((cx - 76, cy - 96, cx - 22, cy - 42), (204, 255, 230, 200))

    # Éclats.
    for sx, sy, size in ((756, 258, 34), (262, 760, 28), (806, 698, 22)):
        pts = [(sx, sy - size), (sx + size * 0.30, sy - size * 0.30),
               (sx + size, sy), (sx + size * 0.30, sy + size * 0.30),
               (sx, sy + size), (sx - size * 0.30, sy + size * 0.30),
               (sx - size, sy), (sx - size * 0.30, sy - size * 0.30)]
        cv.poly(pts, (228, 255, 242, 255))

    art = cv.finish(glow_blur=30.0, glow_alpha=0.8)
    return _directional_light(art, 0.10)


def _build_icon_call() -> Image.Image:
    cv = Canvas(1024, 1024)
    cx = 512.0
    beacon_y = 352.0
    steel = (176, 194, 222, 255)
    steel_dark = (104, 124, 156, 255)
    steel_deep = (62, 80, 112, 255)
    cyan = (72, 214, 255, 255)
    blue = (44, 150, 238, 255)
    ice = (206, 248, 255, 255)
    white = (244, 254, 255, 255)

    cv.glow_ellipse((150, 130, 874, 760), (54, 170, 255, 150))
    cv.glow_ellipse((330, 760, 694, 930), (54, 150, 255, 100))

    # Ondes de renfort (arcs de part et d'autre de la balise).
    for radius, color in ((318.0, blue), (224.0, cyan)):
        for start, end in ((-46.0, 46.0), (134.0, 226.0)):
            cv.arc(cx, 322.0, radius + 10, start, end, 56, NAVY)
        for start, end in ((-46.0, 46.0), (134.0, 226.0)):
            cv.arc(cx, 322.0, radius - 4, start, end, 32, color)
        for start, end in ((-34.0, 34.0), (146.0, 214.0)):
            cv.arc(cx, 322.0, radius - 12, start, end, 9, ice)
        for start, end in ((-46.0, -22.0), (22.0, 46.0), (134.0, 158.0), (202.0, 226.0)):
            cv.glow_arc(cx, 322.0, radius + 6, start, end, 40, (58, 160, 255, 190))

    # Socle.
    cv.poly([(352, 848), (672, 848), (716, 916), (308, 916)], steel_deep, NAVY, 28)
    cv.poly([(384, 862), (640, 862), (668, 900), (356, 900)], steel_dark)
    cv.rrect((398, 874, 626, 894), 8, cyan, (18, 54, 86, 255), 4)
    cv.rrect((438, 878, 586, 884), 3, ice)

    # Mât.
    cv.rrect((cx - 64, 548, cx + 64, 862), 28, steel, NAVY, 30)
    cv.rrect((cx - 40, 574, cx - 12, 838), 12, ice)
    cv.rrect((cx - 2, 574, cx + 30, 838), 12, steel_dark)
    cv.rrect((cx + 12, 608, cx + 32, 808), 9, cyan, (18, 54, 86, 255), 4)
    # collier du mât
    cv.rrect((cx - 86, 762, cx + 86, 806), 16, steel_dark, NAVY, 16)
    cv.rrect((cx - 66, 774, cx + 66, 784), 5, ice)

    # Tête hexagonale de la balise.
    def hexagon(radius):
        return [_pt(cx, beacon_y, radius, -90 + 60 * k) for k in range(6)]

    cv.poly(hexagon(204), NAVY, NAVY, 34)
    cv.poly(hexagon(190), blue, NAVY, 30)
    cv.poly(hexagon(156), cyan, (20, 96, 156, 255), 10)
    cv.poly(hexagon(112), ice, (72, 180, 236, 255), 8)
    # Facettes claires / sombres.
    cv.poly([_pt(cx, beacon_y, 150, -150), _pt(cx, beacon_y, 150, -110),
             _pt(cx, beacon_y, 150, -70), _pt(cx, beacon_y, 100, -70),
             _pt(cx, beacon_y, 100, -150)], (170, 240, 255, 255))
    cv.poly([_pt(cx, beacon_y, 150, 30), _pt(cx, beacon_y, 150, 70),
             _pt(cx, beacon_y, 150, 110), _pt(cx, beacon_y, 100, 110),
             _pt(cx, beacon_y, 100, 30)], (30, 122, 208, 255))
    cv.circle(cx, beacon_y, 66, (226, 252, 255, 255), (74, 178, 230, 255), 8)
    cv.ellipse((cx - 44, beacon_y - 46, cx - 6, beacon_y - 8), white)
    cv.glow_ellipse((cx - 190, beacon_y - 190, cx + 190, beacon_y + 190),
                    (80, 190, 255, 130))

    # Antenne et lumière au sommet (marge haute conservée : pas de halo coupé).
    cv.poly([(cx - 24, beacon_y - 176), (cx + 24, beacon_y - 176),
             (cx + 14, beacon_y - 228), (cx - 14, beacon_y - 228)], steel, NAVY, 22)
    cv.circle(cx, beacon_y - 240, 34, NAVY)
    cv.circle(cx, beacon_y - 240, 25, cyan)
    cv.circle(cx - 8, beacon_y - 249, 10, white)

    # Éclats.
    for sx, sy, size in ((808, 360, 30), (206, 420, 26), (778, 590, 20)):
        pts = [(sx, sy - size), (sx + size * 0.30, sy - size * 0.30),
               (sx + size, sy), (sx + size * 0.30, sy + size * 0.30),
               (sx, sy + size), (sx - size * 0.30, sy + size * 0.30),
               (sx - size, sy), (sx - size * 0.30, sy - size * 0.30)]
        cv.poly(pts, (232, 252, 255, 255))

    art = cv.finish(glow_blur=28.0, glow_alpha=0.8)
    return _directional_light(art, 0.10)


# ---------------------------------------------------------------------------
# Point d'entrée
# ---------------------------------------------------------------------------

def main() -> None:
    SPRITES.mkdir(parents=True, exist_ok=True)
    for level in range(11, 21):
        image = _build_magnet(level)
        path = SPRITES / f"magnet{level}.png"
        image.save(path, optimize=True)
        print(f"aimant {path.name} {image.size} {path.stat().st_size // 1024} Ko")
    builders = {
        "module_button_base.png": _build_button_base,
        "module_button_nuke.png": _build_icon_nuke,
        "module_button_heal.png": _build_icon_heal,
        "module_button_call.png": _build_icon_call,
    }
    for name, builder in builders.items():
        image = builder()
        path = SPRITES / name
        image.save(path, optimize=True)
        print(f"bouton {name} {image.size} {path.stat().st_size // 1024} Ko")


if __name__ == "__main__":
    main()
